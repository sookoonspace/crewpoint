/**
 * Spec #321 Req 5, 6; Technical Decisions 1, 4, 5 (#329): the Stripe seam.
 * Only the Owner connects or disconnects the event's account; its status
 * comes from Stripe and from `account.updated`; losing Ready turns
 * "Payment needed to confirm" off and alerts the Owner and Finance. The
 * webhook refuses bad signatures and ignores other projects' and unknown
 * events; repeats and late events change nothing. No test reaches Stripe.
 */
import {getAuth} from 'firebase-admin/auth';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {FakeGateway, WEBHOOK_SECRET} from './fakeGateway';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const gateway = require('../../src/money/gateway');
const {startStripeOnboarding, disconnectStripe, projectTag} = require('../../src/money/stripeAccount');
const {handleStripeWebhook} = require('../../src/money/stripeWebhook');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const db = () => getAdminDb();
const NOW = 1_800_000_000;

async function seed({currency = 'USD', paymentToConfirm = false} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', creatorId: 'owner', currency,
    adminIds: ['owner', 'co'], memberIds: ['owner', 'co', 'fin', 'reg'], memberCount: 4,
    settings: {money: {prices: {byCategory: {adult: 15000}}, paymentToConfirm}},
  });
  for (const [uid, roles] of [['owner', ['owner']], ['co', ['coOwner']], ['fin', ['finance']], ['reg', ['crewMember']]]) {
    await db().doc(`events/${E}/members/${uid}`).set({
      uid, roleIds: roles, crewIds: [], permissions: computePermissions(roles as string[], {}),
    });
  }
}

let fake: FakeGateway;
const call = (fn: unknown, uid = 'owner', data: object = {}) =>
  ftest.wrap(fn)({auth: {uid}, data: {eventId: E, ...data}});
const connect = (uid = 'owner', data: object = {country: 'US'}) => call(startStripeOnboarding, uid, data);
const account = async () => (await db().doc(`events/${E}/moneyAccount/current`).get()).data();
const event = async () => (await db().doc(`events/${E}`).get()).data()!;
const mail = async () => (await db().collection('mailOutbox').where('template', '==', 'stripeNotReady').get())
  .docs.map((d) => d.data().to).sort();
const refusal = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {reason?: string}; code?: string}).details?.reason ?? (e as {code: string}).code;
  }
  throw new Error('expected a refusal');
};
const webhook = (e: object, opts: {secret?: string; nowSeconds?: number} = {}) => {
  const {body, signature} = FakeGateway.request(e, {nowSeconds: NOW, ...opts});
  return handleStripeWebhook(body, signature, NOW);
};

beforeAll(async () => {
  for (const uid of ['owner', 'fin', 'co']) {
    await getAuth().createUser({uid, email: `${uid}@example.com`}).catch(() => undefined);
  }
});
beforeEach(async () => {
  await clearFirestoreEmulator();
  fake = new FakeGateway();
  gateway.useGatewayForTests(fake, WEBHOOK_SECRET);
});
afterAll(() => {
  gateway.useGatewayForTests(null);
  ftest.cleanup();
});

describe('the gateway seam', () => {
  test('under the emulators the default gateway refuses, so onboarding says Stripe is unavailable', async () => {
    await seed();
    gateway.useGatewayForTests(null);
    expect(gateway.paymentGateway()).toBeInstanceOf(gateway.RefusingGateway);
    expect(gateway.webhookSecret()).toBeNull();
    expect(await refusal(connect())).toBe('stripeUnavailable');
  });

  describe('Stripe\'s API', () => {
    type Sent = {url: string; init: {method: string; headers: Record<string, string>; body?: string}};
    const fetching = (status: number, body: object) => {
      const sent: Sent[] = [];
      const fn = (async (url: string, init: Sent['init']) => {
        sent.push({url, init});
        return {ok: status < 300, status, json: async () => body};
      }) as unknown as typeof fetch;
      return {sent, fn};
    };

    test('accounts are made with Accounts v2: full Stripe dashboard, Stripe collects fees and losses, card payments, the tags and key', async () => {
      const {sent, fn} = fetching(200, {id: 'acct_v2', object: 'v2.core.account', metadata: {eventId: E, project: 'p'}});
      const made = await new gateway.StripeGateway('sk_test_x', fn).createAccount({
        metadata: {eventId: E, project: 'p'}, idempotencyKey: 'account-p-evt-0', country: 'CA',
      });
      expect(made).toEqual({id: 'acct_v2', chargesEnabled: false, detailsSubmitted: false, metadata: {eventId: E, project: 'p'}});
      expect(sent).toHaveLength(1);
      const {url, init} = sent[0];
      expect(url).toBe('https://api.stripe.com/v2/core/accounts');
      expect(init.method).toBe('POST');
      expect(init.headers).toEqual(expect.objectContaining({
        'Authorization': 'Bearer sk_test_x', 'Content-Type': 'application/json',
        'Stripe-Version': gateway.STRIPE_V2_API_VERSION, 'Idempotency-Key': 'account-p-evt-0',
      }));
      expect(JSON.parse(init.body!)).toEqual({
        identity: {country: 'ca'},
        dashboard: 'full',
        defaults: {responsibilities: {fees_collector: 'stripe', losses_collector: 'stripe'}},
        configuration: {merchant: {capabilities: {card_payments: {requested: true}}}},
        metadata: {eventId: E, project: 'p'},
      });
    });

    test('retrieving an account and its onboarding link stay on the v1 API, which reads v2 accounts too', async () => {
      const {sent, fn} = fetching(200, {id: 'acct_v2', charges_enabled: true, details_submitted: true, metadata: {}, url: 'https://connect.stripe.com/x'});
      const stripe = new gateway.StripeGateway('sk_test_x', fn);
      expect(await stripe.retrieveAccount('acct_v2')).toEqual(expect.objectContaining({chargesEnabled: true, detailsSubmitted: true}));
      await stripe.createAccountLink({accountId: 'acct_v2', refreshUrl: 'https://r', returnUrl: 'https://b'});
      expect(sent.map((s) => s.url)).toEqual(['https://api.stripe.com/v1/accounts/acct_v2', 'https://api.stripe.com/v1/account_links']);
      expect(sent.every((s) => s.init.headers['Stripe-Version'] === gateway.STRIPE_API_VERSION)).toBe(true);
    });

    test('a refusal from Accounts v2 is a StripeError with its status', async () => {
      const {fn} = fetching(400, {error: {code: 'account_creation_invalid', message: 'no'}});
      const failed = await new gateway.StripeGateway('sk_test_x', fn)
        .createAccount({metadata: {}, idempotencyKey: 'k', country: 'US'}).catch((e: unknown) => e);
      expect(failed).toBeInstanceOf(gateway.StripeError);
      expect((failed as {status: number; refused: boolean})).toEqual(expect.objectContaining({status: 400, refused: true}));
    });

    test('a refund goes on the event\'s account, against the payment, with its tags and key (#333)', async () => {
      const {sent, fn} = fetching(200, {id: 're_1', status: 'pending', amount: 15000});
      const made = await new gateway.StripeGateway('sk_test_x', fn).createRefund({
        accountId: 'acct_1', paymentIntent: 'pi_1', amount: 15000,
        metadata: {eventId: E, registrationId: 'r1', project: 'p', refundKey: 'k1'}, idempotencyKey: 'refund-p-evt-k1-0',
      });
      expect(made).toEqual({id: 're_1', status: 'pending', amount: 15000});
      const {url, init} = sent[0];
      expect(url).toBe('https://api.stripe.com/v1/refunds');
      expect(init.headers).toEqual(expect.objectContaining({
        'Stripe-Account': 'acct_1', 'Idempotency-Key': 'refund-p-evt-k1-0', 'Stripe-Version': gateway.STRIPE_API_VERSION,
      }));
      const body = decodeURIComponent(init.body!);
      expect(body).toContain('payment_intent=pi_1');
      expect(body).toContain('amount=15000');
      expect(body).toContain('metadata[registrationId]=r1');
      expect(body).not.toMatch(/application_fee/);
    });

    test('no JSON request may set an application fee either', () => {
      expect(() => gateway.jsonBody({configuration: {merchant: {application_fee_amount: 5}}})).toThrow(/application fee/);
      expect(gateway.jsonBody({dashboard: 'full'})).toBe('{"dashboard":"full"}');
    });
  });

  test('no request may set an application fee', () => {
    expect(() => gateway.formEncode({amount: 100, application_fee_amount: 5})).toThrow(/application fee/);
    expect(() => gateway.formEncode({payment_intent_data: {application_fee_amount: 5}})).toThrow(/application fee/);
    expect(gateway.formEncode({type: 'standard', metadata: {eventId: 'e 1'}}))
      .toEqual(['type=standard', 'metadata%5BeventId%5D=e%201']);
  });

  test('signatures: the right secret within five minutes only', () => {
    const body = '{"id":"evt_1"}';
    const good = gateway.signStripePayload(body, WEBHOOK_SECRET, NOW);
    expect(gateway.verifyStripeSignature(body, good, WEBHOOK_SECRET, NOW)).toBe(true);
    expect(gateway.verifyStripeSignature(body, good, WEBHOOK_SECRET, NOW + 301)).toBe(false);
    expect(gateway.verifyStripeSignature(body + ' ', good, WEBHOOK_SECRET, NOW)).toBe(false);
    expect(gateway.verifyStripeSignature(body, gateway.signStripePayload(body, 'other', NOW), WEBHOOK_SECRET, NOW))
      .toBe(false);
    expect(gateway.verifyStripeSignature(body, undefined, WEBHOOK_SECRET, NOW)).toBe(false);
    expect(gateway.verifyStripeSignature(body, 't=abc,v1=00', WEBHOOK_SECRET, NOW)).toBe(false);
  });
});

describe('connecting and disconnecting', () => {
  test('the Owner connects: a tagged Standard account, Verification pending, and Stripe\'s link back to Fees and payments', async () => {
    await seed();
    const result = await connect();
    expect(result).toEqual({status: 'pending', url: 'https://connect.stripe.test/setup/acct_1'});
    expect(fake.calls[0]).toEqual({op: 'createAccount', args: {
      metadata: {eventId: E, project: projectTag()}, idempotencyKey: `account-${projectTag()}-${E}-0`, country: 'US',
    }});
    const link = fake.calls[1].args as {returnUrl: string; refreshUrl: string};
    expect(link.returnUrl).toMatch(new RegExp(`/dashboard/event/${E}/settings/money\\?stripe=return$`));
    expect(link.refreshUrl).toMatch(/\?stripe=refresh$/);
    expect(await account()).toEqual(expect.objectContaining({
      accountId: 'acct_1', status: 'pending', connectedBy: 'owner', country: 'US',
    }));
    // Again: the same account, checked with Stripe, never a second one.
    await connect();
    expect(fake.calls.filter((c) => c.op === 'createAccount')).toHaveLength(1);
    fake.setReady('acct_1');
    expect(await connect()).toEqual({status: 'ready', url: null});
    expect((await account())!.status).toBe('ready');
    // No call carried an application fee.
    expect(JSON.stringify(fake.calls)).not.toMatch(/application_fee/);
  });

  test('after Stripe refuses to make the account, the next try asks again with a new key, never replaying the refusal', async () => {
    await seed();
    fake.refuseNextCreate(400);
    expect(await refusal(connect())).toBe('stripeUnavailable');
    expect(await account()).toEqual(expect.objectContaining({status: 'notConnected', createRefusals: 1}));
    expect(await connect()).toEqual({status: 'pending', url: 'https://connect.stripe.test/setup/acct_1'});
    const keys = fake.calls.filter((c) => c.op === 'createAccount')
      .map((c) => (c.args as {idempotencyKey: string}).idempotencyKey);
    expect(keys).toEqual([`account-${projectTag()}-${E}-0`, `account-${projectTag()}-${E}-1`]);
    expect(await account()).toEqual(expect.objectContaining({accountId: 'acct_1', status: 'pending'}));
  });

  test('a Stripe server error or lost connection keeps the same key, as Stripe may have made the account', async () => {
    await seed();
    fake.refuseNextCreate(500);
    await expect(connect()).rejects.toThrow();
    await connect();
    const keys = fake.calls.filter((c) => c.op === 'createAccount')
      .map((c) => (c.args as {idempotencyKey: string}).idempotencyKey);
    expect(keys).toEqual([`account-${projectTag()}-${E}-0`, `account-${projectTag()}-${E}-0`]);
  });

  test('a new account needs the Owner\'s country (US, Canada or UK), which Stripe can never change; continuing setup does not', async () => {
    await seed();
    expect(await refusal(connect('owner', {}))).toBe('countryRequired');
    expect(await refusal(connect('owner', {country: 'IN'}))).toBe('countryRequired');
    expect(fake.calls).toEqual([]);
    await connect('owner', {country: 'GB'});
    expect((fake.calls[0].args as {country: string}).country).toBe('GB');
    // Continue setup: the account exists, so no country is asked again.
    expect(await connect('owner', {})).toEqual(expect.objectContaining({status: 'pending'}));
    expect((await account())!.country).toBe('GB');
  });

  test('only the Owner: Co-owners, Finance and others are refused', async () => {
    await seed();
    for (const uid of ['co', 'fin', 'reg']) {
      expect(await refusal(connect(uid))).toBe('permission-denied');
      expect(await refusal(call(disconnectStripe, uid))).toBe('permission-denied');
    }
    expect(fake.calls).toEqual([]);
  });

  test('a currency Stripe cards are not offered in is refused', async () => {
    await seed({currency: 'JPY'});
    expect(await refusal(connect())).toBe('currencyUnsupported');
  });

  test('disconnecting a Ready account turns "Payment needed to confirm" off and alerts the Owner and Finance', async () => {
    await seed({paymentToConfirm: true});
    await connect();
    fake.setReady('acct_1');
    await connect();
    expect(await call(disconnectStripe)).toEqual({status: 'notConnected'});
    expect(await account()).toEqual(expect.objectContaining({
      accountId: null, status: 'notConnected', previousAccountId: 'acct_1', disconnectedBy: 'owner',
    }));
    expect((await event()).settings.money.paymentToConfirm).toBe(false);
    const log = (await db().collection(`events/${E}/settingsLog`).get()).docs.map((d) => d.data());
    expect(log).toEqual([expect.objectContaining({action: 'paymentToConfirmOff', reason: 'stripeNotReady'})]);
    // The Owner, and everyone who records payments (Finance, Co-owners).
    expect(await mail()).toEqual(['co@example.com', 'fin@example.com', 'owner@example.com']);
  });
});

describe('the webhook', () => {
  async function connected(ready = false) {
    await seed({paymentToConfirm: ready});
    await connect();
    if (ready) {
      fake.setReady('acct_1');
      await connect();
    }
    return fake.accounts.get('acct_1')!;
  }

  test('a bad or missing signature is refused with 400 and changes nothing', async () => {
    const a = await connected();
    const ready = FakeGateway.accountUpdated(fake.setReady(a.id));
    expect(await webhook(ready, {secret: 'whsec_wrong'})).toEqual({status: 400, result: 'badSignature'});
    expect(await handleStripeWebhook(JSON.stringify(ready), undefined, NOW))
      .toEqual({status: 400, result: 'badSignature'});
    expect((await account())!.status).toBe('pending');
  });

  test('account.updated makes the account Ready, once: a repeat is a duplicate', async () => {
    const a = await connected();
    const ready = FakeGateway.accountUpdated(fake.setReady(a.id), {id: 'evt_ready', created: 2000});
    expect(await webhook(ready)).toEqual({status: 200, result: 'applied'});
    expect(await account()).toEqual(expect.objectContaining({status: 'ready', lastEventAt: 2000}));
    expect((await db().doc('providerEvents/evt_ready').get()).data())
      .toEqual(expect.objectContaining({type: 'account.updated', eventId: E, result: 'applied'}));
    expect(await webhook(ready)).toEqual({status: 200, result: 'duplicate'});
  });

  test('out of order: an older event arriving late changes nothing', async () => {
    const a = await connected();
    const newer = FakeGateway.accountUpdated(fake.setReady(a.id), {id: 'evt_new', created: 3000});
    const older = FakeGateway.accountUpdated({...a, chargesEnabled: false}, {id: 'evt_old', created: 2000});
    await webhook(newer);
    expect(await webhook(older)).toEqual({status: 200, result: 'stale'});
    expect((await account())!.status).toBe('ready');
  });

  test('losing Ready turns "Payment needed to confirm" off and alerts the Owner and Finance', async () => {
    const a = await connected(true);
    const lost = FakeGateway.accountUpdated(fake.setReady(a.id, false), {id: 'evt_lost', created: 5000});
    expect(await webhook(lost)).toEqual({status: 200, result: 'applied'});
    expect((await account())!.status).toBe('pending');
    expect((await event()).settings.money.paymentToConfirm).toBe(false);
    expect(await mail()).toEqual(['co@example.com', 'fin@example.com', 'owner@example.com']);
  });

  test('another project\'s events, unknown events and a disconnected account are ignored', async () => {
    const a = await connected();
    const foreign = FakeGateway.accountUpdated({...fake.setReady(a.id), metadata: {eventId: E, project: 'crewpoint-stg'}});
    expect(projectTag()).not.toBe('crewpoint-stg');
    expect(await webhook(foreign)).toEqual({status: 200, result: 'ignored'});
    const unknown = FakeGateway.accountUpdated({...a, metadata: {eventId: 'nope', project: projectTag()}},
      {id: 'evt_unknown'});
    expect(await webhook(unknown)).toEqual({status: 200, result: 'ignored'});
    await call(disconnectStripe);
    expect(await webhook(FakeGateway.accountUpdated(fake.setReady(a.id), {id: 'evt_after', created: 9000})))
      .toEqual({status: 200, result: 'ignored'});
    expect((await account())!.status).toBe('notConnected');
    expect(await webhook({id: 'evt_x', type: 'payout.paid', created: 1, data: {object: {}}}))
      .toEqual({status: 200, result: 'ignored'});
    expect((await db().collection('providerEvents').get()).size).toBe(0);
  });

  test('the organizer removing CrewPoint in Stripe disconnects the account', async () => {
    await connected(true);
    const removed = {id: 'evt_deauth', type: 'account.application.deauthorized', created: 6000, account: 'acct_1',
      data: {object: {id: 'ca_platform', object: 'application'}}};
    expect(await webhook(removed)).toEqual({status: 200, result: 'applied'});
    expect(await account()).toEqual(expect.objectContaining({status: 'notConnected', accountId: null,
      previousAccountId: 'acct_1'}));
    expect((await event()).settings.money.paymentToConfirm).toBe(false);
  });
});
