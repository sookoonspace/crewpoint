/**
 * Spec #321 Req 31-33, 33c, 35, 36; Testing Strategy 2 (#333): refunds.
 * A cancellation stores a refund request (the policy's amount for a
 * family, everything paid for the committee or a cancelled event) and
 * refunds nothing; Finance refunds by card through the gateway or records
 * other methods, or dismisses the request with a reason; the Refund due
 * list finds every group owing a refund; merging moves money with
 * transfer entries; the Owner cancels an event and every paying group
 * shows on the list.
 */
import {getAuth} from 'firebase-admin/auth';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';
import {FakeGateway, WEBHOOK_SECRET} from './fakeGateway';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {cancelRegistration} = require('../../src/registration/cancelRegistration');
const {mergeRegistrations} = require('../../src/registration/duplicateFlags');
const {cancelEvent} = require('../../src/registration/cancelEvent');
const {deleteEvent} = require('../../src/events/deleteEvent');
const {recordPayment} = require('../../src/money/finance');
const {issueRefund, dismissRefundRequest, getRefundsDue} = require('../../src/money/refunds');
const {getMyRegistration} = require('../../src/registration/myRegistration');
const {getGroupRegistration} = require('../../src/registration/committee');
const {priceGroupNow} = require('../../src/money/groupFees');
const gateway = require('../../src/money/gateway');
const {startCheckout} = require('../../src/money/checkout');
const {handleStripeWebhook} = require('../../src/money/stripeWebhook');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const JUN_1 = Date.UTC(2027, 5, 1);
const JUL_1 = Date.UTC(2027, 6, 1);

async function seed() {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'fin', 'reg', 'rec'], memberCount: 4, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 10), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      money: {
        prices: {byCategory: {adult: 15000, child: 0}},
        // 100% until Jun 1, 50% until Jul 1, nothing after (C-13).
        refundPolicy: {steps: [{until: JUN_1, percent: 100}, {until: JUL_1, percent: 50}], afterPercent: 0,
          keepCardFee: false},
        donation: {on: true, heading: {en: 'Donate'}},
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  const members: [string, string[]][] = [
    ['owner', computePermissions(['owner'], {})],
    ['fin', computePermissions(['finance'], {})],
    ['reg', ['registrations.manage', 'participants.read']],
    // Records payments but cannot refund.
    ['rec', ['money.read', 'money.record']],
  ];
  for (const [uid, permissions] of members) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds: [], crewIds: [], permissions});
    await db().doc(`events/${E}/profiles/${uid}`).set({displayName: uid.toUpperCase()});
  }
}

const adult = (name: string) => ({name, birthDate: '1980-03-01', answers: {}});

async function register(uid = 'asha', people = [adult('Asha'), adult('Amit')]) {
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
const refund = (registrationId: string, amount: number, over: object = {}) =>
  fin(issueRefund, {registrationId, amount, method: 'cash', idempotencyKey: key(), ...over});
const moneyOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const regOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
const ledgerOf = async (id: string) => (await db().collection(`events/${E}/ledger`)
  .where('registrationId', '==', id).get()).docs.map((d) => d.data());
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data() ?? {};
const outbox = async (template: string) => (await db().collection('mailOutbox').where('template', '==', template)
  .get()).docs.map((d) => d.data());
const changes = async (id: string) => (await db().collection(`events/${E}/registrations/${id}/changes`).get())
  .docs.map((d) => d.data());
const reason = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {reason?: string}; code?: string}).details?.reason ?? (e as {code: string}).code;
  }
  throw new Error('expected a refusal');
};
const cancelMine = (uid: string) => ftest.wrap(cancelRegistration)({auth: {uid}, data: {slug: SLUG}});
const cancelByCommittee = (id: string) =>
  ftest.wrap(cancelRegistration)({auth: {uid: 'reg'}, data: {slug: SLUG, registrationId: id}});

/** Card on and Ready, paid through the fake Stripe for [uid]'s Amount to pay. */
async function cardReady(): Promise<FakeGateway> {
  const fake = new FakeGateway();
  gateway.useGatewayForTests(fake, WEBHOOK_SECRET);
  await db().doc(`events/${E}`).update({'settings.money.methods': {card: {on: true}}});
  await db().doc(`events/${E}/moneyAccount/current`).set({accountId: 'acct_1', status: 'ready'});
  return fake;
}
let events = 0;
async function payByCard(fake: FakeGateway, uid: string, amount?: number) {
  await ftest.wrap(startCheckout)({auth: {uid}, data: {slug: SLUG, returnTo: 'web', ...(amount ? {amount} : {})}});
  const session = [...fake.sessions.values()].pop()!;
  fake.pay(session.id);
  const now = Math.floor(Date.now() / 1000);
  const {body, signature} = FakeGateway.request(
    FakeGateway.checkoutEvent('checkout.session.completed', fake.sessions.get(session.id)!, {id: `evt_${++events}`}),
    {nowSeconds: now});
  await handleStripeWebhook(body, signature, now);
  return session.id;
}

const realNow = clock.now;
beforeAll(async () => {
  for (const uid of ['fin', 'owner']) {
    await getAuth().createUser({uid, email: `${uid}@example.com`}).catch(() => undefined);
  }
});
beforeEach(async () => {
  await clearFirestoreEmulator();
  clock.now = () => FEB;
  await seed();
});
afterEach(() => gateway.useGatewayForTests(null));
afterAll(() => {
  clock.now = realNow;
  ftest.cleanup();
});

describe('issueRefund (Req 33)', () => {
  test('a recorded refund writes the ledger, the balance, a numbered refund receipt and the log, once', async () => {
    const id = await register();
    await pay(id, 30000);
    const k = key();
    const first = await fin(issueRefund, {registrationId: id, amount: 10000, method: 'check', reference: '2210',
      reason: 'Overpaid', idempotencyKey: k});
    const again = await fin(issueRefund, {registrationId: id, amount: 10000, method: 'check', reference: '2210',
      idempotencyKey: k});
    expect(first).toEqual({repeated: false, status: 'partlyPaid'});
    expect(again.repeated).toBe(true);

    expect(await moneyOf(id)).toEqual(expect.objectContaining({paid: 30000, refunded: 10000, balanceDue: 10000}));
    const refunds = (await ledgerOf(id)).filter((e) => e.kind === 'refund');
    expect(refunds).toEqual([expect.objectContaining({
      method: 'check', amount: 10000, feePart: 10000, donationPart: 0, reference: '2210', reason: 'Overpaid',
      by: 'fin', receiptNumber: '0002',
    })]);
    const receipt = (await db().doc(`events/${E}/receipts/0002`).get()).data()!;
    expect(receipt).toEqual(expect.objectContaining({kind: 'refund', amount: 10000, refunded: 10000}));
    expect(await changes(id)).toContainEqual(expect.objectContaining({action: 'refundIssued', method: 'check'}));
    expect(JSON.stringify(await changes(id))).not.toContain('10000');
  });

  test('refuses more than was paid, a check or Zelle without a reference, and anyone without money.refund', async () => {
    const id = await register();
    expect(await reason(refund(id, 100))).toBe('notPaid');
    await pay(id, 30000);
    expect(await reason(refund(id, 30001))).toBe('tooMuch');
    expect(await reason(refund(id, 100, {donationPart: 1}))).toBe('tooMuch');
    expect(await reason(refund(id, 100, {method: 'zelle'}))).toBe('invalid');
    expect(await reason(refund(id, 100, {method: 'bitcoin'}))).toBe('invalid');
    expect(await reason(as('rec')(issueRefund, {registrationId: id, amount: 100, method: 'cash',
      idempotencyKey: key()}))).toBe('permission-denied');
    expect(await reason(as('reg')(issueRefund, {registrationId: id, amount: 100, method: 'cash',
      idempotencyKey: key()}))).toBe('permission-denied');
  });

  test('comes off the fee, and off the donation only when Finance chooses (L40)', async () => {
    const id = await register();
    await db().doc(`events/${E}/registrations/${id}/money/current`).update({'donation.pledged': 5000});
    await pay(id, 35000);
    expect((await moneyOf(id)).donation.received).toBe(5000);
    await refund(id, 8000, {donationPart: 3000});
    const m = await moneyOf(id);
    expect(m).toEqual(expect.objectContaining({refunded: 5000, balanceDue: 5000}));
    expect(m.donation).toEqual(expect.objectContaining({received: 2000, pledged: 2000}));
  });

  test('a card refund goes to the card through the gateway, newest payment first, never more than is left', async () => {
    const fake = await cardReady();
    const id = await register();
    await db().doc(`events/${E}`).update({'settings.money.partPayments': {on: true, minimum: 5000}});
    await payByCard(fake, 'asha', 10000);
    const second = await payByCard(fake, 'asha');
    expect((await moneyOf(id)).paid).toBe(30000);

    expect(await reason(refund(id, 30001, {method: 'card'}))).toBe('tooMuch');
    await refund(id, 25000, {method: 'card'});
    const made = fake.calls.filter((c) => c.op === 'createRefund').map((c) => c.args as Record<string, unknown>);
    expect(made).toEqual([
      expect.objectContaining({accountId: 'acct_1', paymentIntent: `pi_${second}`, amount: 20000,
        metadata: expect.objectContaining({eventId: E, registrationId: id})}),
      expect.objectContaining({amount: 5000}),
    ]);
    const entry = (await ledgerOf(id)).find((e) => e.kind === 'refund')!;
    expect(entry).toEqual(expect.objectContaining({method: 'card', amount: 25000, reference: 're_1, re_2'}));
    expect(entry.refundOf).toHaveLength(2);
    // Only $50 is left on the cards now, though $150 of fee was paid.
    await pay(id, 10000);
    expect(await reason(refund(id, 5001, {method: 'card'}))).toBe('cardTooMuch');
    const view = await as('fin')(getGroupRegistration, {groupId: (await regOf(id)).groupId});
    expect(view.money.cardRefundable).toBe(5000);
  });

  test('when Stripe refuses nothing is recorded, and trying again works', async () => {
    const fake = await cardReady();
    const id = await register();
    await payByCard(fake, 'asha');
    fake.refuseNextRefund(402);
    const k = key();
    expect(await reason(fin(issueRefund, {registrationId: id, amount: 1000, method: 'card', idempotencyKey: k})))
      .toBe('stripeUnavailable');
    expect((await ledgerOf(id)).some((e) => e.kind === 'refund')).toBe(false);
    expect((await moneyOf(id)).refundLock).toBeUndefined();
    await fin(issueRefund, {registrationId: id, amount: 1000, method: 'card', idempotencyKey: k});
    expect((await moneyOf(id)).refunded).toBe(1000);
  });
});

describe('cancelling with money paid (Req 32, 33c)', () => {
  test('a family gets the policy\'s refund as a request, shown under Refund due, and Finance is alerted', async () => {
    const id = await register();
    await pay(id, 30000);
    // Their My registration says what cancelling gives back before they do.
    clock.now = () => Date.UTC(2027, 5, 15);
    const before = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(before.money.cancelRefund).toBe(15000);

    const result = await cancelMine('asha');
    expect(result).toEqual({status: 'cancelled', refundRequested: 15000});
    const m = await moneyOf(id);
    expect(m.refundRequest).toEqual(expect.objectContaining({
      amount: 15000, suggested: 'policy', percent: 50, by: 'asha', status: 'open',
    }));
    expect(m).toEqual(expect.objectContaining({refundDue: 15000, balanceDue: 0, amountToPay: 0}));
    expect(m.refunded ?? 0).toBe(0);
    expect((await regOf(id)).refundOwed).toBe(true);
    expect(await outbox('refundRequested')).toEqual(expect.arrayContaining([
      expect.objectContaining({to: 'fin@example.com', push: true, data: expect.objectContaining({groupName: 'asha'})}),
    ]));
    const after = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(after.money.refundRequest).toEqual(expect.objectContaining({amount: 15000, status: 'open'}));
    // A cancelled group is out of the money totals.
    expect(await tally()).toEqual(expect.objectContaining({billed: 0, refundDue: 15000}));
  });

  test('nothing paid, no request; the committee\'s cancellation suggests everything paid (L35)', async () => {
    const unpaid = await register('kiran', [adult('Kiran')]);
    expect((await cancelMine('kiran')).refundRequested).toBeNull();
    expect((await moneyOf(unpaid)).refundRequest).toBeUndefined();

    const id = await register();
    await pay(id, 20000);
    clock.now = () => Date.UTC(2027, 6, 5);
    await cancelByCommittee(id);
    expect((await moneyOf(id)).refundRequest).toEqual(expect.objectContaining({
      amount: 20000, suggested: 'full', percent: 100, by: 'reg',
    }));
  });

  test('Finance refunds the request (closing it) or dismisses it with a reason', async () => {
    const a = await register();
    const b = await register('kiran', [adult('Kiran')]);
    await pay(a, 30000);
    await pay(b, 15000);
    await cancelMine('asha');
    await cancelMine('kiran');
    const due = await fin(getRefundsDue, {});
    expect(due.rows.map((r: {registrationId: string}) => r.registrationId).sort()).toEqual([a, b].sort());
    expect(due.total).toBe(45000);

    await refund(a, 30000);
    expect((await moneyOf(a))).toEqual(expect.objectContaining({
      refundDue: 0, status: 'refunded', refundRequest: expect.objectContaining({status: 'refunded', closedBy: 'fin'}),
    }));
    expect((await regOf(a)).refundOwed).toBe(false);

    expect(await reason(fin(dismissRefundRequest, {registrationId: b}))).toBe('invalid');
    await fin(dismissRefundRequest, {registrationId: b, reason: 'Gave their place to a friend'});
    expect((await moneyOf(b))).toEqual(expect.objectContaining({
      refundDue: 0, refundRequest: expect.objectContaining({status: 'dismissed', reason: 'Gave their place to a friend'}),
    }));
    expect(await reason(fin(dismissRefundRequest, {registrationId: b, reason: 'again'}))).toBe('noRequest');
    expect(await changes(b)).toContainEqual(expect.objectContaining({action: 'refundRequestDismissed'}));
    expect((await fin(getRefundsDue, {})).rows).toEqual([]);
    expect(await reason(as('rec')(dismissRefundRequest, {registrationId: b, reason: 'x'}))).toBe('permission-denied');
    expect(await reason(as('reg')(getRefundsDue, {}))).toBe('permission-denied');
  });
});

describe('merging duplicates moves the money (Req 36)', () => {
  test('payments, refunds and donations move with transfer entries; the kept fee is worked out again', async () => {
    const keep = await register('asha', [adult('Asha'), adult('Amit')]);
    const merge = await register('amit', [adult('Amit'), adult('Riya')]);
    await pay(keep, 30000);
    await db().doc(`events/${E}/registrations/${merge}/money/current`).update({'donation.pledged': 2000});
    await pay(merge, 32000);
    await refund(merge, 1000);
    const keepPeople = await db().collection(`events/${E}/participants`).where('registrationId', '==', keep).get();
    const mergePeople = await db().collection(`events/${E}/participants`).where('registrationId', '==', merge).get();
    const amitKeep = keepPeople.docs.find((d) => d.data().name === 'Amit')!.id;
    const amitMerge = mergePeople.docs.find((d) => d.data().name === 'Amit')!.id;

    await as('reg')(mergeRegistrations, {keepId: keep, mergeId: merge, same: [{keep: amitKeep, merge: amitMerge}]});
    const kept = await moneyOf(keep);
    expect(kept).toEqual(expect.objectContaining({paid: 60000, refunded: 1000}));
    expect(kept.donation).toEqual(expect.objectContaining({pledged: 2000, received: 2000}));
    const gone = await moneyOf(merge);
    expect(gone).toEqual(expect.objectContaining({paid: 0, refunded: 0, refundDue: null, status: null}));
    expect((await ledgerOf(merge)).find((e) => e.kind === 'transfer'))
      .toEqual(expect.objectContaining({amount: -31000, feePart: -29000, donationPart: -2000, to: keep}));
    expect((await ledgerOf(keep)).find((e) => e.kind === 'transfer'))
      .toEqual(expect.objectContaining({amount: 31000, feePart: 29000, donationPart: 2000, from: merge}));
    expect(await changes(keep)).toContainEqual(expect.objectContaining({action: 'merged', moneyMoved: true}));

    // Riya joins: three adults, $450, against $590 paid net: $140 Refund due, nothing refunded.
    await priceGroupNow(db(), E, (await regOf(keep)).groupId);
    expect(await moneyOf(keep)).toEqual(expect.objectContaining({refundDue: 14000, refunded: 1000, status: 'paid'}));
  });
});

describe('cancelEvent (Req 35; L36)', () => {
  test('the Owner cancels: everyone is cancelled, paying groups get full refund requests, families are told', async () => {
    const paid = await register('asha');
    const unpaid = await register('kiran', [adult('Kiran')]);
    await pay(paid, 10000);
    expect(await reason(as('fin')(cancelEvent, {}))).toBe('permission-denied');

    const result = await as('owner')(cancelEvent, {});
    expect(result).toEqual({cancelled: 2, refundsDue: 1});
    const event = (await db().doc(`events/${E}`).get()).data()!;
    expect(event.status).toBe('ended');
    expect(event.cancelled).toEqual(expect.objectContaining({by: 'owner'}));
    expect(await regOf(paid)).toEqual(expect.objectContaining({status: 'cancelled', cancelReason: 'eventCancelled'}));
    expect((await regOf(unpaid)).status).toBe('cancelled');
    expect((await moneyOf(paid)).refundRequest).toEqual(expect.objectContaining({amount: 10000, suggested: 'full'}));
    const due = await fin(getRefundsDue, {});
    expect(due).toEqual(expect.objectContaining({total: 10000, cancelled: expect.objectContaining({at: FEB})}));
    expect((await outbox('eventCancelled')).map((m) => m.to).sort()).toEqual(['asha@example.com', 'kiran@example.com']);

    // Again: nothing more is cancelled or emailed.
    expect(await as('owner')(cancelEvent, {})).toEqual({cancelled: 0, refundsDue: 0});
    expect(await outbox('eventCancelled')).toHaveLength(2);
  });

  test('an event that took payments is never deleted', async () => {
    const id = await register();
    await pay(id, 100);
    expect(await reason(as('owner')(deleteEvent, {}))).toBe('moneyExists');
  });
});
