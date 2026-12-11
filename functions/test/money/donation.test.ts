/**
 * Spec #321 Req 27, 28, 29, 29a, 29b, 30, 48; L4, L13, L40; Testing
 * Strategy 2 (#331): donations. The form sends `donation.pledged` and,
 * when ticked, `donation.processingHelp`, which adds what the card rate
 * takes from the total as a donation line; nothing about the fee changes.
 * `setDonation` changes, removes or adds to the donation still to send,
 * expiring any open payment page. A payment goes to the fee first. No test
 * reaches Stripe.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';
import {FakeGateway, WEBHOOK_SECRET} from './fakeGateway';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const gateway = require('../../src/money/gateway');
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {startCheckout} = require('../../src/money/checkout');
const {setDonation} = require('../../src/money/donation');
const {handleStripeWebhook} = require('../../src/money/stripeWebhook');
const {cancelRegistration} = require('../../src/registration/cancelRegistration');
const {getMyRegistration} = require('../../src/registration/myRegistration');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);

async function seed({donation = true, processingHelp = true, card = true} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner'], memberCount: 1, capacity: 50,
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
        methods: {card: {on: card}, zelle: {on: true, to: 'pay@example.org', name: 'Committee'}},
        partPayments: {on: true, minimum: 5000},
        processingHelp,
        donation: {on: donation, heading: {en: 'Help the convention'}, note: null, suggested: [2500, 5100]},
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  await db().doc(`events/${E}/moneyAccount/current`).set({accountId: 'acct_1', status: 'ready'});
  await db().doc(`events/${E}/members/owner`).set({
    uid: 'owner', roleIds: ['owner'], crewIds: [], permissions: computePermissions(['owner'], {}),
  });
}

const adult = (name: string) => ({name, birthDate: '1980-03-01', answers: {}});

/** Amit and Asha: a $300 fee. */
const register = (donation?: object, uid = 'asha') => ftest.wrap(submitRegistration)({
  auth: {uid, token: {email: `${uid}@example.com`}},
  data: {slug: SLUG, submissionId: `${uid}-1`, groupName: uid, contact: {email: `${uid}@example.com`},
    people: [adult('Amit'), adult('Asha')], groupAnswers: {}, ...(donation ? {donation} : {})},
});

let fake: FakeGateway;
const set = (data: object, uid = 'asha') => ftest.wrap(setDonation)({auth: {uid}, data: {slug: SLUG, ...data}});
const pay = (data: object = {}) =>
  ftest.wrap(startCheckout)({auth: {uid: 'asha'}, data: {slug: SLUG, returnTo: 'web', ...data}});
const moneyOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const ledger = async () => (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data()!;
const webhook = (e: object) => {
  const {body, signature} = FakeGateway.request(e, {nowSeconds: Math.floor(FEB / 1000)});
  return handleStripeWebhook(body, signature, Math.floor(FEB / 1000));
};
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
  fake = new FakeGateway();
  gateway.useGatewayForTests(fake, WEBHOOK_SECRET);
});
afterAll(() => {
  clock.now = realNow;
  gateway.useGatewayForTests(null);
  ftest.cleanup();
});

describe('the form\'s donation (Req 27, 28, 29)', () => {
  test('a pledge is kept apart from the fee; Amount to pay is "Fee $300 · Donation $51 · Total $351"', async () => {
    await seed();
    const result = await register({pledged: 5100});
    expect(result.amountToPay).toBe(35100);
    const money = await moneyOf(result.registrationId);
    expect(money.fee.total).toBe(30000);
    expect(money.donation).toEqual({pledged: 5100, processingHelp: 0, received: 0});
    expect(money).toEqual(expect.objectContaining({balanceDue: 30000, amountToPay: 35100, status: 'unpaid'}));
    expect(await tally()).toEqual(expect.objectContaining({billed: 30000, donationsPledged: 5100}));
  });

  test('help with processing fees adds a donation line worked out on the total; the fee never changes', async () => {
    await seed();
    const result = await register({pledged: 5100, processingHelp: true});
    const money = await moneyOf(result.registrationId);
    expect(money.fee.total).toBe(30000);
    expect(money.donation).toEqual({pledged: 6180, processingHelp: 1080, received: 0});
    expect(result.amountToPay).toBe(36180);
  });

  test('help alone, with no donation chosen, works on the fee', async () => {
    await seed();
    const result = await register({pledged: 0, processingHelp: true});
    expect((await moneyOf(result.registrationId)).donation).toEqual({pledged: 927, processingHelp: 927, received: 0});
  });

  test('"No, thank you" (or nothing sent) pledges nothing', async () => {
    await seed();
    const result = await register({pledged: 0});
    expect((await moneyOf(result.registrationId)).donation).toBeUndefined();
    expect(result.amountToPay).toBe(30000);
  });

  test.each([
    ['the donation box off', {donation: false}, {pledged: 5100}],
    ['help with processing fees off', {processingHelp: false}, {pledged: 0, processingHelp: true}],
    ['help without cards', {card: false}, {pledged: 0, processingHelp: true}],
    ['a fraction of a cent', {}, {pledged: 51.5}],
    ['a negative amount', {}, {pledged: -100}],
    ['an amount too large', {}, {pledged: 100_000_01}],
  ])('refuses %s', async (_, settings, donation) => {
    await seed(settings);
    expect(await reason(register(donation))).toBe('invalid');
    expect((await db().collection(`events/${E}/registrations`).get()).size).toBe(0);
  });
});

describe('setDonation (Req 29, 29b)', () => {
  test('changes an unpaid donation, keeping help with processing fees worked out again', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100, processingHelp: true});
    await set({amount: 10100, processingHelp: true});
    const help = 1229; // on $300 + $101 = $401
    expect((await moneyOf(registrationId)).donation).toEqual({pledged: 10100 + help, processingHelp: help, received: 0});
    expect((await moneyOf(registrationId)).amountToPay).toBe(30000 + 10100 + help);
    expect(await tally()).toEqual(expect.objectContaining({donationsPledged: 10100 + help}));
  });

  test('removes an unpaid donation', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await set({amount: 0});
    const money = await moneyOf(registrationId);
    expect(money.donation).toEqual({pledged: 0, processingHelp: 0, received: 0});
    expect(money.amountToPay).toBe(30000);
  });

  test('gives more after the fee is paid: Paid, with "Donation not yet sent"', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await pay();
    const session = [...fake.sessions.values()][0];
    fake.pay(session.id);
    await webhook(FakeGateway.checkoutEvent('checkout.session.completed', session));
    let money = await moneyOf(registrationId);
    expect(money.donation).toEqual({pledged: 5100, processingHelp: 0, received: 5100});
    expect(money.status).toBe('paid');

    await set({amount: 2500});
    money = await moneyOf(registrationId);
    expect(money.donation).toEqual({pledged: 7600, processingHelp: 0, received: 5100});
    expect(money).toEqual(expect.objectContaining({status: 'paid', balanceDue: 0, amountToPay: 2500}));
    const mine = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(mine.money.donation).toEqual({pledged: 7600, processingHelp: 0, received: 5100});
    expect(mine.money).toEqual(expect.objectContaining({status: 'paid', balanceDue: 0, amountToPay: 2500}));
  });

  test('a payment goes to the fee first, the donation last (Req 30)', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await pay({amount: 31000});
    const session = [...fake.sessions.values()][0];
    fake.pay(session.id);
    await webhook(FakeGateway.checkoutEvent('checkout.session.completed', session));
    expect((await ledger()).find((e) => e.kind === 'payment')).toEqual(
      expect.objectContaining({amount: 31000, feePart: 30000, donationPart: 1000}));
    expect((await moneyOf(registrationId)).donation.received).toBe(1000);
  });

  test('expires an open payment page, so the next Pay opens one for the new amount', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await pay();
    const first = [...fake.sessions.values()][0];
    await set({amount: 2500});
    expect(fake.sessions.get(first.id)!.status).toBe('expired');
    expect((await moneyOf(registrationId)).checkout).toBeUndefined();
    expect((await db().doc(`events/${E}/checkouts/${first.id}`).get()).data()!.status).toBe('expired');
    expect((await pay()).amount).toBe(32500);
  });

  test('a page already paid refuses until its payment is recorded', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await pay();
    fake.pay([...fake.sessions.values()][0].id);
    expect(await reason(set({amount: 0}))).toBe('paymentProcessing');
    expect((await moneyOf(registrationId)).donation.pledged).toBe(5100);
  });

  test('can never take back what was received, and logs the change without amounts', async () => {
    await seed();
    const {registrationId} = await register({pledged: 5100});
    await set({amount: 2500});
    const changes = (await db().collection(`events/${E}/registrations/${registrationId}/changes`).get()).docs
      .map((d) => d.data()).filter((c) => c.action === 'donationChanged');
    expect(changes).toEqual([expect.objectContaining({by: 'asha'})]);
    expect(JSON.stringify(changes)).not.toMatch(/2500|5100/);
  });

  test.each([
    ['no amount', {}],
    ['a negative amount', {amount: -1}],
    ['a fraction', {amount: 10.5}],
    ['help as a number', {amount: 100, processingHelp: 5}],
  ])('refuses %s as invalid', async (_, data) => {
    await seed();
    await register({pledged: 5100});
    expect(await reason(set(data))).toBe('invalid');
  });

  test('refuses someone without a registration, a cancelled one, and an event without the donation box', async () => {
    await seed();
    expect(await reason(set({amount: 100}, 'stranger'))).toBe('notRegistered');
    await register({pledged: 5100});
    await db().doc(`events/${E}`).update({'settings.money.donation.on': false});
    expect(await reason(set({amount: 100}))).toBe('donationOff');
    await db().doc(`events/${E}`).update({'settings.money.donation.on': true});
    await ftest.wrap(cancelRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(await reason(set({amount: 100}))).toBe('wrongStatus');
  });
});
