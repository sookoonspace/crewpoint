/**
 * Spec #321 Req 20, 21, 45; L10, L32; Testing Strategy 2 (#328): Zelle and
 * check reports. A family's contact or linked adult reports a payment,
 * which stays Pending (shown apart, never paid); Finance confirms it with
 * the amount actually received, as a ledger payment, or rejects it with a
 * reason, which emails the family and returns the group to unpaid. My
 * registration returns the family's own money.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {reportPayment, confirmPaymentReport, rejectPaymentReport, latestToday, reportProblems} =
  require('../../src/money/reports');
const {recordPayment} = require('../../src/money/finance');
const {getGroupRegistration} = require('../../src/registration/committee');
const {getMyRegistration} = require('../../src/registration/myRegistration');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const TODAY = '2027-02-10';

async function seed() {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'fin', 'reg'], memberCount: 3, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      money: {
        prices: {
          byCategory: {adult: 15000, child: 0}, uncategorised: null, perGroup: null, groupCap: null, tiers: [],
          addOns: {},
        },
        methods: {
          zelle: {on: true, to: 'pay@example.org', name: 'Convention Committee'},
          check: {on: true, payee: 'Convention Committee', address: '1 Main St, Dallas TX'},
        },
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  const members: [string, string[]][] = [
    ['owner', computePermissions(['owner'], {})],
    ['fin', computePermissions(['finance'], {})],
    ['reg', ['registrations.manage', 'participants.read']],
  ];
  for (const [uid, permissions] of members) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds: [], crewIds: [], permissions});
    await db().doc(`events/${E}/profiles/${uid}`).set({displayName: uid.toUpperCase()});
  }
}

const adult = (name: string) => ({name, birthDate: '1980-03-01', answers: {}});
const child = (name: string) => ({name, birthDate: '2016-05-09', answers: {}});

async function register(uid = 'asha') {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid, token: {email: `${uid}@example.com`}},
    data: {slug: SLUG, submissionId: `${uid}-1`, groupName: uid, contact: {email: `${uid}@example.com`},
      people: [adult('Amit'), adult('Asha'), child('Riya')], groupAnswers: {}},
  });
  return registrationId as string;
}

let keys = 0;
const key = () => `key-${++keys}-abcdef`;
const report = (uid: string, data: object) =>
  ftest.wrap(reportPayment)({auth: {uid}, data: {slug: SLUG, idempotencyKey: key(), ...data}});
const zelle = (amount: number, over: object = {}) =>
  report('asha', {method: 'zelle', amount, sentOn: TODAY, senderName: 'A Patel', ...over});
const fin = (fn: unknown, data: object, uid = 'fin') => ftest.wrap(fn)({auth: {uid}, data: {eventId: E, ...data}});
const moneyOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const reportDoc = async (id: string) => (await db().doc(`events/${E}/paymentReports/${id}`).get()).data()!;
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data() ?? {};
const ledger = async () => (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
const changes = async (id: string) =>
  (await db().collection(`events/${E}/registrations/${id}/changes`).get()).docs.map((d) => d.data());
const mail = async (template: string) =>
  (await db().collection('mailOutbox').where('template', '==', template).get()).docs.map((d) => d.data());
const reason = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {reason?: string}; code?: string}).details?.reason ?? (e as {code: string}).code;
  }
  throw new Error('expected a refusal');
};
const problems = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {problems?: string[]}}).details?.problems;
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

describe('reportProblems (Req 16a)', () => {
  const ok = {method: 'zelle', amount: 30000, sentOn: TODAY};
  test('a good Zelle report has none', () => expect(reportProblems(ok, 30000, FEB)).toEqual([]));
  test('$0 or less, or more than 10 times the balance', () => {
    expect(reportProblems({...ok, amount: 0}, 30000, FEB)).toEqual(['amount']);
    expect(reportProblems({...ok, amount: -5}, 30000, FEB)).toEqual(['amount']);
    expect(reportProblems({...ok, amount: 300000}, 30000, FEB)).toEqual([]);
    expect(reportProblems({...ok, amount: 300001}, 30000, FEB)).toEqual(['amount']);
    expect(reportProblems({...ok, amount: 1.5}, 30000, FEB)).toEqual(['amount']);
  });
  test('a date in the future anywhere on Earth, or not a date', () => {
    expect(latestToday(FEB)).toBe('2027-02-11');
    expect(reportProblems({...ok, sentOn: '2027-02-11'}, 30000, FEB)).toEqual([]);
    expect(reportProblems({...ok, sentOn: '2027-02-12'}, 30000, FEB)).toEqual(['sentOn']);
    expect(reportProblems({...ok, sentOn: '2027-02-30'}, 30000, FEB)).toEqual(['sentOn']);
    expect(reportProblems({...ok, sentOn: undefined}, 30000, FEB)).toEqual(['sentOn']);
  });
  test('a check needs its number; the method must be Zelle or check', () => {
    expect(reportProblems({...ok, method: 'check'}, 30000, FEB)).toEqual(['checkNumber']);
    expect(reportProblems({...ok, method: 'check', checkNumber: '1043'}, 30000, FEB)).toEqual([]);
    expect(reportProblems({...ok, method: 'cash'}, 30000, FEB)).toEqual(['method']);
  });
});

describe('a family reports a payment', () => {
  test('C-03 a Zelle report is Pending, shown apart and never counted as paid', async () => {
    const id = await register();
    const {reportId, repeated} = await zelle(30000);
    expect(repeated).toBe(false);
    expect(await reportDoc(reportId)).toEqual(expect.objectContaining({
      registrationId: id, method: 'zelle', amount: 30000, sentOn: TODAY, senderName: 'A Patel', checkNumber: null,
      status: 'pending', reportedBy: 'asha', pendingPart: 30000,
    }));
    expect(await moneyOf(id)).toEqual(expect.objectContaining({
      pending: 30000, balanceDue: 30000, outstanding: 0, status: 'pending',
    }));
    expect(await tally()).toEqual(expect.objectContaining({billed: 30000, pending: 30000, outstanding: 0,
      statuses: {unpaid: 0, pending: 1}}));
    expect(await ledger()).toEqual([]);
    expect(await changes(id)).toEqual(expect.arrayContaining([
      expect.objectContaining({action: 'paymentReported', method: 'zelle', by: 'asha'}),
    ]));
  });

  test('a check report needs its number; a retry with the same key makes nothing new', async () => {
    const id = await register();
    expect(await problems(report('asha', {method: 'check', amount: 30000, sentOn: TODAY}))).toEqual(['checkNumber']);
    const data = {slug: SLUG, method: 'check', amount: 10000, sentOn: TODAY, checkNumber: '1043', idempotencyKey: 'same-key-123'};
    const first = await ftest.wrap(reportPayment)({auth: {uid: 'asha'}, data});
    const again = await ftest.wrap(reportPayment)({auth: {uid: 'asha'}, data});
    expect(again).toEqual({reportId: first.reportId, repeated: true});
    expect((await moneyOf(id)).pending).toBe(10000);
    expect((await reportDoc(first.reportId)).checkNumber).toBe('1043');
  });

  test('refuses $0, more than 10 times the balance, a future date, and anyone not in the group', async () => {
    await register();
    expect(await problems(zelle(0))).toEqual(['amount']);
    expect(await problems(zelle(300001))).toEqual(['amount']);
    expect(await problems(zelle(1000, {sentOn: '2027-03-01'}))).toEqual(['sentOn']);
    expect(await reason(report('stranger', {method: 'zelle', amount: 1000, sentOn: TODAY}))).toBe('notRegistered');
  });

  test('a waitlisted group owes nothing yet, so cannot report', async () => {
    const id = await register();
    await db().doc(`events/${E}/registrations/${id}`).update({status: 'waitlisted'});
    expect(await reason(zelle(1000))).toBe('wrongStatus');
  });
});

describe('Finance decides', () => {
  test('C-03 confirming records a ledger payment and the group is Paid', async () => {
    const id = await register();
    const {reportId} = await zelle(30000);
    expect(await fin(confirmPaymentReport, {reportId, amount: 30000})).toEqual({repeated: false, status: 'paid'});
    expect(await moneyOf(id)).toEqual(expect.objectContaining({
      paid: 30000, pending: 0, balanceDue: 0, outstanding: 0, status: 'paid',
    }));
    expect(await reportDoc(reportId)).toEqual(expect.objectContaining({
      status: 'confirmed', received: 30000, feePart: 30000, donationPart: 0, decidedBy: 'fin',
    }));
    expect(await ledger()).toEqual([expect.objectContaining({
      kind: 'payment', method: 'zelle', amount: 30000, feePart: 30000, reference: 'A Patel', by: 'fin', reportId,
      registrationId: id,
    })]);
    expect(await tally()).toEqual(expect.objectContaining({paid: 30000, pending: 0, outstanding: 0,
      statuses: {unpaid: 0, pending: 0, paid: 1}}));
    // Confirming again records nothing more.
    expect(await fin(confirmPaymentReport, {reportId, amount: 30000})).toEqual({repeated: true, status: 'paid'});
    expect(await ledger()).toHaveLength(1);
    expect(await reason(fin(rejectPaymentReport, {reportId, reason: 'Late'}))).toBe('wrongStatus');
  });

  test('C-15 the amount received differs from the fee: the balance shows the difference', async () => {
    const id = await register();
    const {reportId} = await zelle(30000);
    expect((await fin(confirmPaymentReport, {reportId, amount: 25000})).status).toBe('partlyPaid');
    expect(await moneyOf(id)).toEqual(expect.objectContaining({paid: 25000, pending: 0, balanceDue: 5000,
      outstanding: 5000}));
    // A check confirmed with Finance's split between fee and donation.
    const check = await report('asha', {method: 'check', amount: 10000, sentOn: TODAY, checkNumber: '2001'});
    await fin(confirmPaymentReport, {reportId: check.reportId, amount: 10000, donationPart: 5000});
    const m = await moneyOf(id);
    expect([m.paid, m.donation?.received, m.status]).toEqual([30000, 5000, 'paid']);
    expect((await ledger()).find((e) => e.reference === '2001')).toEqual(expect.objectContaining({
      method: 'check', feePart: 5000, donationPart: 5000,
    }));
  });

  test('C-14 rejecting with a reason returns the group to unpaid and emails the family', async () => {
    const id = await register();
    const {reportId} = await zelle(30000);
    expect(await fin(rejectPaymentReport, {reportId, reason: 'Nothing arrived in our account'}))
      .toEqual({repeated: false, status: 'unpaid'});
    expect(await moneyOf(id)).toEqual(expect.objectContaining({pending: 0, outstanding: 30000,
      status: 'unpaid'}));
    expect(await reportDoc(reportId)).toEqual(expect.objectContaining({
      status: 'rejected', rejectReason: 'Nothing arrived in our account', decidedBy: 'fin',
    }));
    expect(await ledger()).toEqual([]);
    const [sent] = await mail('paymentReportRejected');
    expect(sent).toEqual(expect.objectContaining({
      to: 'asha@example.com', uid: 'asha', eventId: E, push: true,
      data: expect.objectContaining({eventTitle: 'Convention 2027', reason: 'Nothing arrived in our account'}),
    }));
    expect(JSON.stringify(sent.data)).not.toMatch(/\b(300|30000)\b/);
    expect(await changes(id)).toEqual(expect.arrayContaining([
      expect.objectContaining({action: 'paymentReportRejected', method: 'zelle', by: 'fin'}),
    ]));
    // Rejecting again emails nothing more.
    expect((await fin(rejectPaymentReport, {reportId, reason: 'again'})).repeated).toBe(true);
    expect(await mail('paymentReportRejected')).toHaveLength(1);
  });

  test('after a part payment, a rejected report leaves the group Partly paid', async () => {
    const id = await register();
    await fin(recordPayment, {registrationId: id, amount: 10000, method: 'cash', idempotencyKey: key()});
    const {reportId} = await zelle(20000);
    expect((await moneyOf(id)).outstanding).toBe(0);
    await fin(rejectPaymentReport, {reportId, reason: 'Not received'});
    expect(await moneyOf(id)).toEqual(expect.objectContaining({pending: 0, outstanding: 20000, status: 'partlyPaid'}));
  });

  test('only money.record decides; a reason is required', async () => {
    await register();
    const {reportId} = await zelle(30000);
    expect(await reason(fin(confirmPaymentReport, {reportId, amount: 30000}, 'reg'))).toBe('permission-denied');
    expect(await reason(fin(rejectPaymentReport, {reportId, reason: 'x'}, 'reg'))).toBe('permission-denied');
    expect(await problems(fin(rejectPaymentReport, {reportId, reason: ' '}))).toEqual(['reason']);
    expect(await problems(fin(confirmPaymentReport, {reportId, amount: 0}))).toEqual(['amount']);
    expect(await problems(fin(confirmPaymentReport, {reportId, amount: 100, donationPart: 101})))
      .toEqual(['donationPart']);
  });
});

describe('what each side sees', () => {
  test('the group page lists pending reports for Finance', async () => {
    const id = await register();
    const reg = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
    const {reportId} = await zelle(30000);
    const view = await fin(getGroupRegistration, {groupId: reg.groupId});
    expect(view.money.reports).toEqual([expect.objectContaining({
      id: reportId, method: 'zelle', amount: 30000, sentOn: TODAY, senderName: 'A Patel', status: 'pending',
    })]);
    await fin(confirmPaymentReport, {reportId, amount: 30000});
    expect((await fin(getGroupRegistration, {groupId: reg.groupId})).money.reports).toEqual([]);
  });

  test('My registration gives the family their own money: fee by person, payments, reports and ways to pay', async () => {
    const id = await register();
    await fin(recordPayment, {registrationId: id, amount: 10000, method: 'cash', idempotencyKey: key()});
    const {reportId} = await zelle(20000);
    const check = await report('asha', {method: 'check', amount: 5000, sentOn: TODAY, checkNumber: '7'});
    await fin(rejectPaymentReport, {reportId: check.reportId, reason: 'Bounced'});
    const view = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    const money = view.money;
    expect(money.fee.lines.map((l: {name: string; category: string; amount: number}) =>
      [l.name, l.category, l.amount])).toEqual([['Amit', 'Adult', 15000], ['Asha', 'Adult', 15000], ['Riya', 'Child', 0]]);
    expect(money.fee.total).toBe(30000);
    expect([money.paid, money.pending, money.balanceDue, money.amountToPay, money.status])
      .toEqual([10000, 20000, 20000, 20000, 'partlyPaid']);
    expect(money.payments).toEqual([expect.objectContaining({kind: 'payment', method: 'cash', amount: 10000})]);
    expect(money.reports.map((r: {id: string; status: string; reason: string | null}) => [r.id, r.status, r.reason]))
      .toEqual(expect.arrayContaining([[reportId, 'pending', null], [check.reportId, 'rejected', 'Bounced']]));
    expect(money.ways.zelle).toEqual({to: 'pay@example.org', name: 'Convention Committee'});
    expect(money.ways.check).toEqual({payee: 'Convention Committee', address: '1 Main St, Dallas TX'});
    // Never the money of Finance's tools: no adjustments' authors or history.
    expect(money.history).toBeUndefined();
  });

  test('someone with no fee sees no money', async () => {
    await db().doc(`events/${E}`).update({'settings.money': {}});
    await register();
    const view = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(view.money).toBeNull();
  });
});
