/**
 * Spec #321 Req 16, 17, 18, 19, 29a; Technical Decisions 3, 4; L9, L11,
 * L39; Testing Strategy 2 (#330): card payments. `startCheckout` opens a
 * Stripe payment page on the event's account for the Amount to pay or
 * another amount at or above the minimum; an open page is reused while
 * its amount and items are unchanged, else expired and replaced; repeated
 * taps make one page. Only `checkout.session.completed` with the payment
 * made records a payment, once, fee first; an expired or unpaid page
 * records nothing. No test reaches Stripe.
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
const {startCheckout, checkoutAmountProblem, CHECKOUT_SECONDS} = require('../../src/money/checkout');
const {handleStripeWebhook} = require('../../src/money/stripeWebhook');
const {projectTag} = require('../../src/money/stripeAccount');
const {getMyRegistration} = require('../../src/registration/myRegistration');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);

async function seed({card = true, ready = true, partPayments = {on: true, minimum: 5000}} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'fin'], memberCount: 2, capacity: 50,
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
        partPayments,
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  await db().doc(`events/${E}/moneyAccount/current`).set({accountId: 'acct_1', status: ready ? 'ready' : 'pending'});
  for (const [uid, roles] of [['owner', ['owner']], ['fin', ['finance']]] as const) {
    await db().doc(`events/${E}/members/${uid}`).set({
      uid, roleIds: roles, crewIds: [], permissions: computePermissions([...roles], {}),
    });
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

let fake: FakeGateway;
const pay = (data: object = {}, uid = 'asha') =>
  ftest.wrap(startCheckout)({auth: {uid}, data: {slug: SLUG, returnTo: 'web', ...data}});
const moneyOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const ledger = async () => (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
const checkouts = async () => (await db().collection(`events/${E}/checkouts`).get()).docs.map((d) => d.data());
const created = () => fake.calls.filter((c) => c.op === 'createCheckoutSession');
const webhook = (e: object) => {
  const {body, signature} = FakeGateway.request(e, {nowSeconds: Math.floor(FEB / 1000)});
  return handleStripeWebhook(body, signature, Math.floor(FEB / 1000));
};
const completed = (sessionId: string, id = 'evt_cs_1') =>
  webhook(FakeGateway.checkoutEvent('checkout.session.completed', fake.sessions.get(sessionId)!, {id}));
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

describe('checkoutAmountProblem (Req 17)', () => {
  const parts = {on: true, minimum: 5000};
  test('the Amount to pay by default, or any amount from the minimum up to it', () => {
    expect(checkoutAmountProblem(null, 30000, parts)).toBeNull();
    expect(checkoutAmountProblem(30000, 30000, parts)).toBeNull();
    expect(checkoutAmountProblem(5000, 30000, parts)).toBeNull();
    expect(checkoutAmountProblem(4999, 30000, parts)).toBe('belowMinimum');
    expect(checkoutAmountProblem(30001, 30000, parts)).toBe('tooMuch');
    expect(checkoutAmountProblem(0, 30000, parts)).toBe('invalid');
    expect(checkoutAmountProblem(10.5, 30000, parts)).toBe('invalid');
  });
  test('without part payments only the whole Amount to pay', () => {
    expect(checkoutAmountProblem(10000, 30000, {on: false, minimum: 5000})).toBe('partsOff');
    expect(checkoutAmountProblem(30000, 30000, {on: false, minimum: 5000})).toBeNull();
  });
  test('when less than the minimum is left, the whole remainder can always be paid', () => {
    expect(checkoutAmountProblem(3000, 3000, parts)).toBeNull();
    expect(checkoutAmountProblem(2000, 3000, parts)).toBe('belowMinimum');
  });
});

describe('startCheckout (Req 16, 18)', () => {
  test('opens a page on the event\'s account for the Amount to pay, tagged, back to My registration', async () => {
    await seed();
    const id = await register();
    const result = await pay();
    expect(result).toEqual({url: 'https://checkout.stripe.test/cs_test_1', amount: 30000});
    const args = created()[0].args as Record<string, unknown>;
    expect(args).toEqual(expect.objectContaining({
      accountId: 'acct_1', currency: 'USD',
      metadata: {eventId: E, registrationId: id, project: projectTag()},
      successUrl: expect.stringMatching(new RegExp(`/e/${SLUG}/registration\\?checkout=done$`)),
      cancelUrl: expect.stringMatching(new RegExp(`/e/${SLUG}/registration$`)),
      expiresAt: Math.floor(FEB / 1000) + CHECKOUT_SECONDS,
      customerEmail: 'asha@example.com',
    }));
    expect((args.lines as {amount: number}[]).map((l) => l.amount)).toEqual([30000]);
    expect((await moneyOf(id)).checkout).toEqual(expect.objectContaining({
      sessionId: 'cs_test_1', amount: 30000, openedAt: FEB,
    }));
    expect(await checkouts()).toEqual([expect.objectContaining({
      sessionId: 'cs_test_1', registrationId: id, amount: 30000, status: 'open', accountId: 'acct_1',
    })]);
    expect(CHECKOUT_SECONDS).toBeLessThanOrEqual(24 * 3600);
    expect(CHECKOUT_SECONDS).toBeGreaterThan(23 * 3600);
  });

  test('on a phone it returns to the server\'s page, which says to go back to CrewPoint', async () => {
    await seed();
    await register();
    await pay({returnTo: 'app'});
    const args = created()[0].args as {successUrl: string; cancelUrl: string};
    expect(args.successUrl).toMatch(/\/checkout-return\.html\?status=done$/);
    expect(args.cancelUrl).toMatch(/\/checkout-return\.html\?status=cancelled$/);
  });

  test('a second tap reuses the open page; another amount expires it and opens a new one', async () => {
    await seed();
    const id = await register();
    const first = await pay();
    expect(await pay()).toEqual(first);
    expect(created()).toHaveLength(1);
    const part = await pay({amount: 10000});
    expect(part).toEqual({url: 'https://checkout.stripe.test/cs_test_2', amount: 10000});
    expect(fake.sessions.get('cs_test_1')!.status).toBe('expired');
    expect((await moneyOf(id)).checkout.sessionId).toBe('cs_test_2');
    expect((await checkouts()).find((c) => c.sessionId === 'cs_test_1')!.status).toBe('expired');
  });

  test('items changed (a person added to the fee) replace the page even for the same amount', async () => {
    await seed();
    const id = await register();
    await pay({amount: 10000});
    await db().doc(`events/${E}/registrations/${id}/money/current`).update({'fee.total': 45000});
    await pay({amount: 10000});
    expect(created()).toHaveLength(2);
    expect(fake.sessions.get('cs_test_1')!.status).toBe('expired');
  });

  test('a page past its expiry is not reused', async () => {
    await seed();
    await register();
    await pay();
    clock.now = () => FEB + CHECKOUT_SECONDS * 1000;
    await pay();
    expect(created()).toHaveLength(2);
  });

  test('concurrent taps make one page', async () => {
    await seed();
    const id = await register();
    const results = await Promise.all([pay(), pay(), pay()]);
    expect(new Set(results.map((r) => r.url)).size).toBe(1);
    expect(fake.sessions.size).toBe(1);
    expect((await moneyOf(id)).checkoutCount).toBe(1);
    expect(await checkouts()).toHaveLength(1);
  });

  test('refusals: not registered, card not offered or not Ready, nothing due, an amount out of range', async () => {
    await seed({ready: false});
    await register();
    expect(await reason(pay({}, 'stranger'))).toBe('notRegistered');
    expect(await reason(pay())).toBe('cardUnavailable');
    await seed({card: false});
    expect(await reason(pay())).toBe('cardUnavailable');
    await seed();
    expect(await reason(pay({amount: 1000}))).toBe('belowMinimum');
    expect(await reason(pay({amount: 40000}))).toBe('tooMuch');
    expect(await reason(pay({returnTo: 'elsewhere'}))).toBe('invalid');
    expect(fake.sessions.size).toBe(0);
  });
});

describe('the webhook (Req 19; C-17, C-18)', () => {
  test('a completed, paid page records one card payment, fee first, and the group shows Paid', async () => {
    await seed();
    const id = await register();
    await pay();
    fake.pay('cs_test_1');
    expect(await completed('cs_test_1')).toEqual({status: 200, result: 'applied'});
    const entries = await ledger();
    expect(entries).toEqual([expect.objectContaining({
      kind: 'payment', method: 'card', amount: 30000, feePart: 30000, donationPart: 0,
      reference: 'pi_cs_test_1', registrationId: id, by: 'asha',
    })]);
    const m = await moneyOf(id);
    expect(m).toEqual(expect.objectContaining({paid: 30000, status: 'paid', amountToPay: 0}));
    expect(m.checkout).toBeUndefined();
    expect((await checkouts())[0].status).toBe('completed');
    const reg = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
    expect(reg.paymentStatus).toBe('paid');
  });

  test('C-18 repeated taps and repeated or redelivered events record one payment', async () => {
    await seed();
    await register();
    await Promise.all([pay(), pay()]);
    fake.pay('cs_test_1');
    expect((await completed('cs_test_1')).result).toBe('applied');
    expect((await completed('cs_test_1')).result).toBe('duplicate');
    // The same session in a second event (Stripe can send one twice).
    expect((await completed('cs_test_1', 'evt_cs_2')).result).toBe('duplicate');
    expect(await ledger()).toHaveLength(1);
  });

  test('C-17 a declined or abandoned payment records nothing: an expired page only closes', async () => {
    await seed();
    const id = await register();
    await pay();
    // Stripe shows the decline on its page and sends nothing; the page later expires.
    const expired = FakeGateway.checkoutEvent('checkout.session.expired', fake.sessions.get('cs_test_1')!,
      {id: 'evt_exp'});
    expect((await webhook(expired)).result).toBe('applied');
    expect(await ledger()).toEqual([]);
    const m = await moneyOf(id);
    expect(m).toEqual(expect.objectContaining({status: 'unpaid', amountToPay: 30000}));
    expect(m.paid ?? 0).toBe(0);
    expect(m.checkout).toBeUndefined();
    expect((await checkouts())[0].status).toBe('expired');
    expect((await db().collection('mailOutbox').where('template', '!=', 'registrationConfirmationPay').get()).size)
      .toBe(0);
    // Pay stays available: a new page opens.
    expect((await pay()).url).toBe('https://checkout.stripe.test/cs_test_2');
  });

  test('a completed page whose payment has not gone through records nothing', async () => {
    await seed();
    await register();
    await pay();
    expect((await completed('cs_test_1')).result).toBe('ignored');
    expect(await ledger()).toEqual([]);
  });

  test('events from another project, for unknown pages or on another account are ignored', async () => {
    await seed();
    await register();
    await pay();
    fake.pay('cs_test_1');
    const session = fake.sessions.get('cs_test_1')!;
    const other = FakeGateway.checkoutEvent('checkout.session.completed', session, {id: 'evt_o'});
    (other.data.object.metadata as Record<string, string>) = {...session.args.metadata, project: 'crewpoint-prod'};
    expect((await webhook(other)).result).toBe('ignored');
    const unknown = FakeGateway.checkoutEvent('checkout.session.completed', session, {id: 'evt_u'});
    unknown.data.object.id = 'cs_not_ours';
    expect((await webhook(unknown)).result).toBe('ignored');
    const elsewhere = FakeGateway.checkoutEvent('checkout.session.completed', session, {id: 'evt_a'});
    elsewhere.account = 'acct_other';
    expect((await webhook(elsewhere)).result).toBe('ignored');
    expect(await ledger()).toEqual([]);
  });

  test('part, then the rest: Partly paid, then the next page is for what is left, then Paid', async () => {
    await seed();
    const id = await register();
    await pay({amount: 10000});
    fake.pay('cs_test_1');
    await completed('cs_test_1');
    expect(await moneyOf(id)).toEqual(expect.objectContaining({paid: 10000, status: 'partlyPaid', amountToPay: 20000}));
    expect((await pay()).amount).toBe(20000);
    fake.pay('cs_test_2');
    await completed('cs_test_2', 'evt_cs_2');
    expect(await moneyOf(id)).toEqual(expect.objectContaining({paid: 30000, status: 'paid'}));
    expect(await reason(pay())).toBe('nothingDue');
  });
});

describe('My registration and the confirmation email (Req 16)', () => {
  test('My registration shows the open page and whether card is offered', async () => {
    await seed();
    await register();
    await pay({amount: 10000});
    const mine = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(mine.money.checkout).toEqual({amount: 10000, openedAt: FEB, expiresAt: FEB + CHECKOUT_SECONDS * 1000});
    expect(mine.money.ways.methods).toContain('card');
    expect(mine.money.cardOffered).toBe(true);
  });

  test('card offered but not Ready: cardOffered without card among the ways', async () => {
    await seed({ready: false});
    await register();
    const mine = await ftest.wrap(getMyRegistration)({auth: {uid: 'asha'}, data: {slug: SLUG}});
    expect(mine.money.cardOffered).toBe(true);
    expect(mine.money.ways.methods).not.toContain('card');
    expect(mine.money.checkout).toBeNull();
  });

  test('the confirmation email carries a Pay button to My registration when card is open and a fee is due', async () => {
    await seed();
    await register();
    const sent = (await db().collection('mailOutbox').get()).docs.map((d) => d.data());
    expect(sent.map((m) => m.template)).toEqual(['registrationConfirmationPay']);
    expect(sent[0].data.link).toMatch(new RegExp(`/e/${SLUG}/registration$`));
  });

  test('without card, the plain confirmation', async () => {
    await seed({card: false});
    await register();
    const sent = (await db().collection('mailOutbox').get()).docs.map((d) => d.data().template);
    expect(sent).toEqual(['registrationConfirmation']);
  });
});
