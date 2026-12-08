/**
 * Spec #321 Req 3, 15, 24, 25b, 44 (#325): `money.refund` saves the event's
 * money settings, checked on the server and logged; clients cannot write
 * them; templates give the ways to pay.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {saveMoneySettings, moneyOf} = require('../../src/money/moneySettings');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const db = () => getAdminDb();
const rejected = (code: string, reason?: string) =>
  expect.objectContaining({code, ...(reason ? {details: expect.objectContaining({reason})} : {})});

async function seed(over: object = {}) {
  const people = [['owner', ['owner']], ['admin', ['admin']], ['finance', ['finance']], ['lead', ['crewLead']]] as const;
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner', 'admin'], memberIds: people.map(([uid]) => uid), memberCount: people.length,
    settings: {categories: [{id: 'child', name: 'Child', maxAge: 17}, {id: 'adult', name: 'Adult', minAge: 18}]},
    ...over,
  });
  for (const [uid, roleIds] of people) {
    await db().doc(`events/${E}/members/${uid}`).set({
      uid, roleIds, crewIds: [], permissions: computePermissions(roleIds, {}),
    });
  }
  await db().doc(`events/${E}/sessions/dinner`).set({title: 'Dinner', startAt: 0, hidden: false});
}

const save = (money: object, uid = 'finance') =>
  ftest.wrap(saveMoneySettings)({auth: {uid}, data: {eventId: E, money}});
const event = async () => (await db().doc(`events/${E}`).get()).data()!;
const log = async () => (await db().collection(`events/${E}/settingsLog`).get()).docs.map((d) => d.data());

const convention = {
  prices: {byCategory: {adult: 15000, child: 0}, addOns: {dinner: 2500}},
  methods: {
    card: {on: true},
    zelle: {on: true, to: 'treasurer@example.org', name: 'Sample Nonprofit'},
    check: {on: true, payee: 'Sample Nonprofit', address: '1 Main St, Chicago, IL'},
    cash: {on: true},
    atCheckIn: {on: true},
  },
  partPayments: {on: true, minimum: 5000},
  receipt: {legalName: 'Sample Nonprofit Inc.', ein: '12-3456789', charity501c3: true, prefix: 'DGC-2027'},
};

beforeEach(async () => {
  await clearFirestoreEmulator();
  await seed();
});
afterAll(() => ftest.cleanup());

describe('saveMoneySettings', () => {
  test.each(['finance', 'admin', 'owner'])('%s, holding money.refund, saves them and the change is logged', async (uid) => {
    await save(convention, uid);
    const money = (await event()).settings.money;
    expect(money.prices.byCategory).toEqual({adult: 15000, child: 0});
    expect(money.methods.zelle).toEqual(convention.methods.zelle);
    expect(money.receipt.prefix).toBe('DGC-2027');
    const entries = await log();
    expect(entries).toHaveLength(1);
    expect(entries[0]).toEqual(expect.objectContaining({setting: 'money', changedBy: uid}));
    expect(entries[0].to.partPayments).toEqual({on: true, minimum: 5000});
  });

  test('the same settings again record nothing', async () => {
    await save(convention);
    await save(convention);
    expect(await log()).toHaveLength(1);
  });

  test('someone without money.refund is refused', async () => {
    await expect(save(convention, 'lead')).rejects.toEqual(rejected('permission-denied'));
    await expect(save(convention, 'stranger')).rejects.toEqual(rejected('permission-denied'));
    expect((await event()).settings.money).toBeUndefined();
  });

  test('signing in is required', async () => {
    await expect(ftest.wrap(saveMoneySettings)({data: {eventId: E, money: convention}}))
      .rejects.toEqual(rejected('unauthenticated'));
  });

  test.each([
    [{prices: {byCategory: {senior: 100}}}],
    [{prices: {addOns: {breakfast: 100}}}],
    [{methods: {zelle: {on: true}}}],
    [{receipt: {ein: '123'}}],
  ])('%j is refused with the reason invalid', async (money) => {
    await expect(save(money)).rejects.toEqual(rejected('invalid-argument', 'invalid'));
  });

  test('a currency without cents is refused (Req 3)', async () => {
    await db().doc(`events/${E}`).update({currency: 'JPY'});
    await expect(save(convention)).rejects.toEqual(rejected('failed-precondition', 'currencyUnsupported'));
  });

  test('an archived event is refused', async () => {
    await db().doc(`events/${E}`).update({status: 'archived'});
    await expect(save(convention)).rejects.toEqual(rejected('failed-precondition'));
  });

  describe('"Payment needed to confirm" (Req 24, 25b)', () => {
    test('is refused while the Stripe account is not Ready', async () => {
      await expect(save({...convention, paymentToConfirm: true}))
        .rejects.toEqual(rejected('failed-precondition', 'stripeNotReady'));
      await db().doc(`events/${E}/moneyAccount/current`).set({status: 'pending'});
      await expect(save({...convention, paymentToConfirm: true}))
        .rejects.toEqual(rejected('failed-precondition', 'stripeNotReady'));
    });

    test('is saved once the account is Ready', async () => {
      await db().doc(`events/${E}/moneyAccount/current`).set({status: 'ready'});
      await save({...convention, paymentToConfirm: true});
      expect((await event()).settings.money.paymentToConfirm).toBe(true);
    });

    test('turning it off never needs the account', async () => {
      await db().doc(`events/${E}`).update({'settings.money': {...convention, paymentToConfirm: true}});
      await save({...convention, paymentToConfirm: false});
      expect((await event()).settings.money.paymentToConfirm).toBe(false);
    });
  });
});

describe('moneyOf (Req 15)', () => {
  test("a new Convention event offers the template's ways to pay and no prices", async () => {
    const money = moneyOf(await event());
    expect(money.methods.card.on).toBe(true);
    expect(money.methods.zelle.on).toBe(true);
    expect(money.methods.check.on).toBe(true);
    expect(money.methods.atCheckIn.on).toBe(true);
    expect(money.methods.cash.on).toBe(false);
    expect(money.prices.byCategory).toEqual({});
  });

  test('a Party offers none', () => {
    const money = moneyOf({templateId: 'party'});
    expect(Object.values(money.methods).some((m) => (m as {on: boolean}).on)).toBe(false);
  });
});
