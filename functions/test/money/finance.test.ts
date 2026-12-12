/**
 * Spec #321 Req 2, 9, 10, 22, 46, 48, 49; Testing Strategy 2 (#327): the
 * money record. Finance records cash and checks, adjusts a fee, marks No
 * fee and applies new prices; each writes the append-only ledger, the
 * registration's money state, the event's money totals and only the
 * payment status onto the registration, group and people, once per
 * idempotency key. The registration page and summary open with
 * `registrations.manage` or money.read, with money only for money.read.
 */
import * as fs from 'fs';
import * as path from 'path';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {updateRegistration} = require('../../src/registration/updateRegistration');
const {recordPayment, adjustFee, setNoFee, applyNewPrices} = require('../../src/money/finance');
const {getGroupRegistration, getRegistrationSummary} = require('../../src/registration/committee');
const {priceGroupNow, addedRegistrationId} = require('../../src/money/groupFees');
const {onMoneyRegistrationStatus} = require('../../src/money/record');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const prices = {
  byCategory: {adult: 15000, child: 0}, uncategorised: null, perGroup: null, groupCap: null, tiers: [], addOns: {},
};

async function seed() {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'fin', 'reg', 'rec'], memberCount: 4, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      money: {prices},
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  const members: [string, string[]][] = [
    ['owner', computePermissions(['owner'], {})],
    ['fin', computePermissions(['finance'], {})],
    // The registration desk: registrations and the roster, no money.
    ['reg', ['registrations.manage', 'participants.read']],
    // Records payments but cannot apply new prices.
    ['rec', ['money.read', 'money.record']],
  ];
  for (const [uid, permissions] of members) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds: [], crewIds: [], permissions});
    await db().doc(`events/${E}/profiles/${uid}`).set({displayName: uid.toUpperCase()});
  }
}

const adult = (name: string) => ({name, birthDate: '1980-03-01', answers: {}});
const child = (name: string) => ({name, birthDate: '2016-05-09', answers: {}});

async function register(uid = 'asha', people = [adult('Asha'), adult('Amit'), child('Riya')]) {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid, token: {email: `${uid}@example.com`}},
    data: {slug: SLUG, submissionId: `${uid}-1`, groupName: uid, contact: {email: `${uid}@example.com`}, people,
      groupAnswers: {}},
  });
  return registrationId as string;
}

const as = (uid: string) => (fn: unknown, data: object) => ftest.wrap(fn)({auth: {uid}, data: {eventId: E, ...data}});
const fin = as('fin');
let keys = 0;
const key = () => `key-${++keys}-abcdef`;
const pay = (registrationId: string, amount: number, over: object = {}) =>
  fin(recordPayment, {registrationId, amount, method: 'cash', idempotencyKey: key(), ...over});
const moneyOf = async (registrationId: string) =>
  (await db().doc(`events/${E}/registrations/${registrationId}/money/current`).get()).data()!;
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data() ?? {};
const ledger = async () => (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
const reason = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {reason?: string}; code?: string}).details?.reason ?? (e as {code: string}).code;
  }
  throw new Error('expected a refusal');
};

const realNow = clock.now;
beforeEach(async () => {
  await clearFirestoreEmulator();
  clock.now = () => FEB;
  await seed();
});
afterAll(() => {
  clock.now = realNow;
  ftest.cleanup();
});

describe('registering starts the money record', () => {
  test('an unpaid fee with its state, the tally and the status copied without amounts', async () => {
    const id = await register();
    const m = await moneyOf(id);
    expect(m).toEqual(expect.objectContaining({
      balanceDue: 30000, amountToPay: 30000, outstanding: 30000, refundDue: 0, status: 'unpaid',
    }));
    expect(await tally()).toEqual(expect.objectContaining({billed: 30000, outstanding: 30000, statuses: {unpaid: 1}}));
    const reg = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
    expect(reg.paymentStatus).toBe('unpaid');
    const group = (await db().doc(`events/${E}/groups/${reg.groupId}`).get()).data()!;
    expect(group.paymentStatus).toBe('unpaid');
    const people = await db().collection(`events/${E}/participants`).where('groupId', '==', reg.groupId).get();
    expect(people.docs.map((p) => p.data().paymentStatus)).toEqual(['unpaid', 'unpaid', 'unpaid']);
    // Only the status: no amount sits on anything registrations.manage reads.
    expect(JSON.stringify([reg, group, people.docs.map((p) => p.data())])).not.toMatch(/\b30000\b|balance|amount/i);
  });
});

describe('recordPayment (Req 22)', () => {
  test('cash, then a check for the rest: Partly paid, then Paid, with the ledger and change log', async () => {
    const id = await register();
    expect(await pay(id, 10000, {reference: 'Desk receipt 7'})).toEqual({repeated: false, changed: true, status: 'partlyPaid'});
    expect(await pay(id, 20000, {method: 'check', reference: '#1043'})).toEqual(expect.objectContaining({status: 'paid'}));
    const m = await moneyOf(id);
    expect(m).toEqual(expect.objectContaining({paid: 30000, balanceDue: 0, status: 'paid'}));
    const entries = await ledger();
    expect(entries.map((e) => [e.kind, e.method, e.amount, e.feePart, e.reference, e.by]).sort()).toEqual([
      ['payment', 'cash', 10000, 10000, 'Desk receipt 7', 'fin'],
      ['payment', 'check', 20000, 20000, '#1043', 'fin'],
    ]);
    expect(await tally()).toEqual(expect.objectContaining({
      billed: 30000, paid: 30000, outstanding: 0, statuses: {unpaid: 0, partlyPaid: 0, paid: 1},
    }));
    const log = await db().collection(`events/${E}/registrations/${id}/changes`).where('action', '==', 'paymentRecorded').get();
    expect(log.docs.map((d) => d.data().method).sort()).toEqual(['cash', 'check']);
    expect(log.docs.map((d) => Object.keys(d.data()).sort())).toEqual([['action', 'at', 'by', 'method'], ['action', 'at', 'by', 'method']]);
  });

  test('a repeated idempotency key records nothing new', async () => {
    const id = await register();
    const data = {registrationId: id, amount: 10000, method: 'cash', idempotencyKey: 'tap-once-123'};
    await fin(recordPayment, data);
    expect(await fin(recordPayment, data)).toEqual(expect.objectContaining({repeated: true, changed: false}));
    expect(await ledger()).toHaveLength(1);
    expect((await moneyOf(id)).paid).toBe(10000);
    expect((await tally()).paid).toBe(10000);
  });

  test('paying more than the fee shows Refund due; nothing is refunded', async () => {
    const id = await register();
    await pay(id, 35000);
    expect(await moneyOf(id)).toEqual(expect.objectContaining({status: 'paid', balanceDue: -5000, refundDue: 5000}));
    expect((await tally()).refundDue).toBe(5000);
    expect((await ledger()).filter((e) => e.kind === 'refund')).toEqual([]);
  });

  test('refusals: bad details, no permission, a waitlisted group, no fee', async () => {
    const id = await register();
    expect(await reason(pay(id, 0))).toBe('invalid');
    expect(await reason(pay(id, 100, {method: 'card'}))).toBe('invalid');
    expect(await reason(pay(id, 100, {method: 'check'}))).toBe('invalid');
    expect(await reason(pay(id, 100, {idempotencyKey: 'short'}))).toBe('invalid');
    expect(await reason(as('reg')(recordPayment, {registrationId: id, amount: 100, method: 'cash', idempotencyKey: key()})))
      .toBe('permission-denied');
    await db().doc(`events/${E}/registrations/${id}`).update({status: 'waitlisted'});
    expect(await reason(pay(id, 100))).toBe('wrongStatus');
    await db().doc(`events/${E}/registrations/plain`).set({groupId: 'none', status: 'submitted'});
    expect(await reason(pay('plain', 100))).toBe('notPriced');
  });
});

describe('adjustFee and setNoFee (Req 10)', () => {
  test('a discount with a reason lowers the fee and is logged without its amount', async () => {
    const id = await register();
    await fin(adjustFee, {registrationId: id, amount: -5000, reason: 'Volunteer discount', idempotencyKey: key()});
    const m = await moneyOf(id);
    expect(m.fee.total).toBe(25000);
    expect(m.fee.adjustments).toBe(-5000);
    expect(m.adjustments).toEqual([expect.objectContaining({amount: -5000, reason: 'Volunteer discount', by: 'fin'})]);
    expect((await ledger())[0]).toEqual(expect.objectContaining({kind: 'adjustment', amount: -5000, reason: 'Volunteer discount'}));
    expect((await tally()).billed).toBe(25000);
    const log = (await db().collection(`events/${E}/registrations/${id}/changes`).where('action', '==', 'feeAdjusted').get()).docs;
    expect(log).toHaveLength(1);
    expect(Object.keys(log[0].data()).sort()).toEqual(['action', 'at', 'by']);
    expect(await reason(fin(adjustFee, {registrationId: id, amount: 100, reason: '', idempotencyKey: key()}))).toBe('invalid');
  });

  test('a later repricing keeps the adjustment', async () => {
    const id = await register();
    await fin(adjustFee, {registrationId: id, amount: 2000, reason: 'Late form', idempotencyKey: key()});
    await ftest.wrap(updateRegistration)({
      auth: {uid: 'asha', token: {email: 'asha@example.com'}},
      data: {slug: SLUG, groupName: 'asha', contact: {email: 'asha@example.com'}, groupAnswers: {},
        people: [...(await peopleOf(id)).slice(0, 3), adult('Kiran')]},
    });
    expect((await moneyOf(id)).fee.total).toBe(15000 * 3 + 2000);
  });

  test('No fee owes nothing, is never reminded, and can be undone', async () => {
    const id = await register();
    await pay(id, 10000);
    await fin(setNoFee, {registrationId: id, on: true, reason: 'Sponsor family', idempotencyKey: key()});
    expect(await moneyOf(id)).toEqual(expect.objectContaining({noFee: true, status: 'noFee', refundDue: 10000}));
    expect((await moneyOf(id)).fee.total).toBe(0);
    expect((await tally()).statuses).toEqual(expect.objectContaining({noFee: 1, partlyPaid: 0}));
    // Already No fee: nothing recorded.
    expect(await fin(setNoFee, {registrationId: id, on: true, idempotencyKey: key()})).toEqual(expect.objectContaining({changed: false}));
    await fin(setNoFee, {registrationId: id, on: false, idempotencyKey: key()});
    expect(await moneyOf(id)).toEqual(expect.objectContaining({noFee: false, status: 'partlyPaid', balanceDue: 20000}));
    const actions = (await db().collection(`events/${E}/registrations/${id}/changes`).get()).docs.map((d) => d.data().action);
    expect(actions).toEqual(expect.arrayContaining(['noFeeSet', 'noFeeCleared']));
  });
});

describe('applyNewPrices (Req 9)', () => {
  test('a price change leaves stored fees until Finance applies it to chosen groups', async () => {
    const a = await register('asha');
    const b = await register('bina', [adult('Bina')]);
    await pay(a, 30000);
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 17500, child: 0}});
    expect((await moneyOf(a)).fee.total).toBe(30000);
    expect(await reason(as('rec')(applyNewPrices, {registrationIds: [a], idempotencyKey: key()}))).toBe('permission-denied');
    expect(await fin(applyNewPrices, {registrationIds: [a], idempotencyKey: key()})).toEqual({changed: 1, refused: {}});
    expect(await moneyOf(a)).toEqual(expect.objectContaining({status: 'partlyPaid', balanceDue: 5000}));
    expect((await moneyOf(a)).fee.lines.map((l: {pricedOn: number}) => l.pricedOn)).toEqual([FEB, FEB, FEB]);
    expect((await moneyOf(b)).fee.total).toBe(15000);
    expect((await tally()).billed).toBe(35000 + 15000);
    // Applying again changes nothing.
    expect(await fin(applyNewPrices, {registrationIds: [a], idempotencyKey: key()})).toEqual({changed: 0, refused: {}});
  });
});

async function peopleOf(registrationId: string) {
  const snap = await db().collection(`events/${E}/participants`).where('registrationId', '==', registrationId).get();
  return snap.docs
    .sort((x, y) => x.data().createdAt?.toMillis?.() - y.data().createdAt?.toMillis?.() || x.id.localeCompare(y.id))
    .map((d) => ({id: d.id, name: d.data().name, birthDate: d.data().isChild ? '2016-05-09' : '1980-03-01', answers: {}}));
}

describe('who sees money (Req 46, 48)', () => {
  test('Finance opens the registration page with its Money section; the registration desk sees no amounts', async () => {
    const id = await register();
    await pay(id, 10000, {reference: 'R1'});
    const groupId = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!.groupId;
    const asFinance = await fin(getGroupRegistration, {groupId});
    expect(asFinance.registration.registrationId).toBe(id);
    expect(asFinance.money).toEqual(expect.objectContaining({
      registrationId: id, currency: 'USD', paid: 10000, balanceDue: 20000, status: 'partlyPaid', atNewPrices: null,
    }));
    expect(asFinance.money.fee.lines.map((l: {name: string; amount: number}) => [l.name, l.amount]).sort())
      .toEqual([['Amit', 15000], ['Asha', 15000], ['Riya', 0]]);
    expect(asFinance.money.history).toEqual([expect.objectContaining({kind: 'payment', method: 'cash', amount: 10000, by: 'FIN'})]);
    const asDesk = await as('reg')(getGroupRegistration, {groupId});
    expect(asDesk.registration.registrationId).toBe(id);
    expect(asDesk.money).toBeNull();
    await db().doc(`events/${E}/members/nobody`).set({uid: 'nobody', roleIds: [], crewIds: [], permissions: ['participants.read']});
    expect(await reason(as('nobody')(getGroupRegistration, {groupId}))).toBe('permission-denied');
  });

  test('the summary has the money line only with money.read', async () => {
    const a = await register('asha');
    await register('bina', [adult('Bina')]);
    await pay(a, 30000);
    const summary = await fin(getRegistrationSummary, {});
    expect(summary.byStatus.submitted.groups).toBe(2);
    expect(summary.money).toEqual({currency: 'USD', billed: 45000, paid: 30000, pending: 0, outstanding: 15000, refundDue: 0});
    expect((await as('reg')(getRegistrationSummary, {})).money).toBeNull();
  });

  test('a group added by hand shows its money with no registration', async () => {
    await db().doc(`events/${E}/groups/g1`).set({name: 'Shah', sortName: 'shah', adultUids: []});
    await db().doc(`events/${E}/participants/nita`).set({
      name: 'Nita Shah', sortName: 'nita shah', groupId: 'g1', isChild: false, status: 'active', categoryId: 'adult',
    });
    await priceGroupNow(db(), E, 'g1');
    await pay(addedRegistrationId('g1'), 15000);
    const view = await fin(getGroupRegistration, {groupId: 'g1'});
    expect(view.registration).toBeNull();
    expect(view.money).toEqual(expect.objectContaining({registrationId: addedRegistrationId('g1'), status: 'paid'}));
    expect((await db().doc(`events/${E}/groups/g1`).get()).data()!.paymentStatus).toBe('paid');
    expect((await db().doc(`events/${E}/participants/nita`).get()).data()!.paymentStatus).toBe('paid');
  });
});

describe('a registration whose status changes', () => {
  test('waitlisted owes nothing; given a place, it is billed', async () => {
    const id = await register();
    const ref = db().doc(`events/${E}/registrations/${id}`);
    const fire = async (status: string) => {
      const before = await ref.get();
      await ref.update({status});
      await ftest.wrap(onMoneyRegistrationStatus)({
        data: ftest.makeChange(before, await ref.get()), params: {eventId: E, registrationId: id},
      });
    };
    await fire('waitlisted');
    expect(await tally()).toEqual(expect.objectContaining({billed: 0, outstanding: 0, statuses: {unpaid: 0}}));
    expect((await ref.get()).data()!.paymentStatus).toBeUndefined();
    await fire('submitted');
    expect(await tally()).toEqual(expect.objectContaining({billed: 30000, statuses: {unpaid: 1}}));
    expect((await ref.get()).data()!.paymentStatus).toBe('unpaid');
  });
});

describe('the ledger is append only (Req 49)', () => {
  test('no server code updates, sets or deletes a ledger entry', () => {
    const src = path.join(__dirname, '..', '..', 'src');
    const files = (dir: string): string[] => fs.readdirSync(dir, {withFileTypes: true})
      .flatMap((d) => d.isDirectory() ? files(path.join(dir, d.name)) : [path.join(dir, d.name)])
      .filter((f) => f.endsWith('.ts'));
    const writers = files(src).filter((f) => /ledgerRef\(|collection\("ledger"\)/.test(fs.readFileSync(f, 'utf8')));
    expect(writers.map((f) => path.relative(src, f)).sort()).toEqual(
      ['money/checkout.ts', 'money/finance.ts', 'money/record.ts', 'money/refunds.ts', 'money/reports.ts',
        'registration/committee.ts']);
    for (const f of writers) {
      const text = fs.readFileSync(f, 'utf8');
      // The ledger collection is only named to make a reference or to query it.
      for (const m of text.matchAll(/collection\("ledger"\)\.(\w+)\(/g)) expect(['doc', 'where']).toContain(m[1]);
      // A ledger reference is only read or created.
      for (const m of text.matchAll(/(\S*)ledgerRef\(/g)) expect(['tx.get(', 'tx.create(', 'function ']).toContain(m[1] || 'function ');
    }
    const record = fs.readFileSync(path.join(src, 'money', 'record.ts'), 'utf8');
    expect(record).toMatch(/tx\.create\(ledgerRef\(/);
  });
});
