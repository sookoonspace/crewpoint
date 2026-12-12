/**
 * Stage 2B money acceptance (#326 onward). Test names start with the
 * scenario ID from docs/testing/CREWPOINT_CONVENTION_TEST_v4.md. Families
 * register through `submitRegistration`, and the server stores each
 * registration's fee in `registrations/{id}/money/current`.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../test/setup';
import {computePermissions} from '../src/events/permissions';
import {FakeGateway, WEBHOOK_SECRET} from '../test/money/fakeGateway';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../src/registration/submitRegistration');
const {updateRegistration} = require('../src/registration/updateRegistration');
const {recordPayment, applyNewPrices} = require('../src/money/finance');
const {reportPayment, confirmPaymentReport, rejectPaymentReport} = require('../src/money/reports');
const {saveCategories} = require('../src/participants/saveCategories');
const {priceGroupNow} = require('../src/money/groupFees');
const gateway = require('../src/money/gateway');
const {startCheckout} = require('../src/money/checkout');
const {handleStripeWebhook} = require('../src/money/stripeWebhook');
const {cancelRegistration} = require('../src/registration/cancelRegistration');
const {issueRefund, getRefundsDue} = require('../src/money/refunds');
const {clock} = require('../src/utils/clock');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'derod';
const SLUG = 'derod-2027';
const db = () => getAdminDb();

/** The convention: $150 per adult (18+ on Jul 16, 2027), children free. */
async function seed() {
  await db().doc(`events/${E}`).set({
    title: 'Derod Gaam Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner',
    currency: 'USD', adminIds: ['owner'], memberIds: ['owner'], memberCount: 1, capacity: 400,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      money: {prices: {byCategory: {adult: 15000, child: 0}}},
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  // The treasurer holds the Finance preset and nothing else.
  await db().doc(`events/${E}/members/treasurer`).set({
    uid: 'treasurer', roleIds: ['finance'], crewIds: [], permissions: computePermissions(['finance'], {}),
  });
}

/** Someone [age] on Jan 1, 2027, so the same age on the event's first day. */
const aged = (name: string, age: number) => ({name, birthDate: `${2027 - age}-01-01`, answers: {}});

async function registerId(uid: string, people: object[]): Promise<string> {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid, token: {email: `${uid}@example.com`}},
    data: {slug: SLUG, submissionId: `${uid}-1`, groupName: uid, contact: {email: `${uid}@example.com`}, people,
      groupAnswers: {}},
  });
  return registrationId;
}

const moneyOf = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data()!;

async function register(uid: string, people: object[]) {
  return (await moneyOf(await registerId(uid, people))).fee;
}

let keys = 0;
const treasurer = (fn: unknown, data: object) =>
  ftest.wrap(fn)({auth: {uid: 'treasurer'}, data: {eventId: E, idempotencyKey: `acceptance-${++keys}`, ...data}});

beforeEach(async () => {
  await clearFirestoreEmulator();
  await seed();
});
afterAll(() => {
  gateway.useGatewayForTests(null);
  ftest.cleanup();
});

/** Card on, with the event's Stripe account Ready, paid through a fake Stripe. */
async function cardReady(): Promise<FakeGateway> {
  const fake = new FakeGateway();
  gateway.useGatewayForTests(fake, WEBHOOK_SECRET);
  await db().doc(`events/${E}`).update({'settings.money.methods': {card: {on: true}}});
  await db().doc(`events/${E}/moneyAccount/current`).set({accountId: 'acct_1', status: 'ready'});
  return fake;
}
const payByCard = (uid: string) => ftest.wrap(startCheckout)({auth: {uid}, data: {slug: SLUG, returnTo: 'web'}});
const stripeSends = (fake: FakeGateway, type: 'checkout.session.completed' | 'checkout.session.expired',
  sessionId: string, id: string) => {
  const now = Math.floor(Date.now() / 1000);
  const {body, signature} = FakeGateway.request(
    FakeGateway.checkoutEvent(type, fake.sessions.get(sessionId)!, {id}), {nowSeconds: now});
  return handleStripeWebhook(body, signature, now);
};
const ledger = async () => (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());

describe('C — Fees & payments', () => {
  test('C-01 $150 per adult for every family matches §4: F3 $600 (Neel 17 a kid), F4 $150, F5 $450 (Rohan 18 an adult), F11 $150', async () => {
    const f3 = await register('f3', [
      aged('Kunal', 44), aged('Meera', 41), aged('Ramesh', 72), aged('Kamla', 70),
      // Born Jul 17, 2009: 17 on the first day, so a kid, though 18 during the event.
      {name: 'Neel', birthDate: '2009-07-17', answers: {}},
      aged('Asha', 8), aged('Om', 4),
    ]);
    const f4 = await register('f4', [aged('Savita', 74)]);
    const f5 = await register('f5', [
      aged('Vikram', 47), aged('Anjali', 45), aged('Rohan', 18), aged('Tara', 14), aged('Kabir', 9),
    ]);
    const f11 = await register('f11', [aged('Kavita', 38), aged('Ishan', 13), aged('Mira', 7)]);

    expect([f3.total, f4.total, f5.total, f11.total]).toEqual([60000, 15000, 45000, 15000]);
    expect(f3.lines[4]).toEqual(expect.objectContaining({categoryId: 'child', amount: 0}));
    expect(f5.lines[2]).toEqual(expect.objectContaining({categoryId: 'adult', amount: 15000}));
  });

  test('C-04 the treasurer records check #1043 and cash, each with its method and reference', async () => {
    const f5 = await registerId('f5', [aged('Vikram', 47), aged('Anjali', 45), aged('Rohan', 18), aged('Tara', 14)]);
    await treasurer(recordPayment, {registrationId: f5, amount: 30000, method: 'check', reference: '1043'});
    expect(await moneyOf(f5)).toEqual(expect.objectContaining({paid: 30000, balanceDue: 15000, status: 'partlyPaid'}));
    await treasurer(recordPayment, {registrationId: f5, amount: 15000, method: 'cash', reference: 'Desk receipt 7'});
    expect(await moneyOf(f5)).toEqual(expect.objectContaining({paid: 45000, balanceDue: 0, status: 'paid'}));

    const ledger = (await db().collection(`events/${E}/ledger`).where('registrationId', '==', f5).get()).docs
      .map((d) => d.data()).sort((a, b) => b.amount - a.amount);
    expect(ledger).toEqual([
      expect.objectContaining({kind: 'payment', method: 'check', reference: '1043', amount: 30000, by: 'treasurer'}),
      expect.objectContaining({kind: 'payment', method: 'cash', reference: 'Desk receipt 7', amount: 15000}),
    ]);
    // A check needs its number.
    await expect(treasurer(recordPayment, {registrationId: f5, amount: 100, method: 'check'}))
      .rejects.toMatchObject({details: {reason: 'invalid', problems: ['reference']}});
    // People and group carry the status only, never an amount.
    const reg = (await db().doc(`events/${E}/registrations/${f5}`).get()).data()!;
    const group = (await db().doc(`events/${E}/groups/${reg.groupId}`).get()).data()!;
    expect([reg.paymentStatus, group.paymentStatus]).toEqual(['paid', 'paid']);
    expect(JSON.stringify(group)).not.toMatch(/\b(45000|30000)\b/);
  });

  test('C-08 a new price per adult leaves stored fees and paid families alone until Finance applies it to chosen groups', async () => {
    const f4 = await registerId('f4', [aged('Savita', 74)]);
    const f11 = await registerId('f11', [aged('Kavita', 38), aged('Ishan', 13), aged('Mira', 7)]);
    await treasurer(recordPayment, {registrationId: f4, amount: 15000, method: 'cash'});
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 17500, child: 0}});

    // Nothing is re-billed by the price change itself.
    expect([(await moneyOf(f4)).fee.total, (await moneyOf(f11)).fee.total]).toEqual([15000, 15000]);
    expect(await tally()).toEqual(expect.objectContaining({billed: 30000, paid: 15000, outstanding: 15000}));
    expect((await moneyOf(f4)).status).toBe('paid');

    // Finance chooses F11 only; paid F4 keeps its fee.
    expect(await treasurer(applyNewPrices, {registrationIds: [f11]})).toEqual({changed: 1, refused: {}});
    expect([(await moneyOf(f4)).fee.total, (await moneyOf(f11)).fee.total]).toEqual([15000, 17500]);
    expect(await tally()).toEqual(expect.objectContaining({billed: 32500, outstanding: 17500}));
  });

  // Zelle and check reports (#328): a family reports, Finance decides.
  const report = (uid: string, data: object) => ftest.wrap(reportPayment)({
    auth: {uid}, data: {slug: SLUG, sentOn: '2026-11-30', idempotencyKey: `report-${++keys}`, ...data},
  });
  const decide = (fn: unknown, data: object) =>
    ftest.wrap(fn)({auth: {uid: 'treasurer'}, data: {eventId: E, ...data}});

  test('C-03 F4 sends Zelle: Pending until the treasurer confirms it, then Paid with a receipt; totals before and after match', async () => {
    const f4 = await registerId('f4', [aged('Savita', 74)]);
    const before = await tally();
    expect(before).toEqual(expect.objectContaining({billed: 15000, outstanding: 15000}));
    const {reportId} = await report('f4', {method: 'zelle', amount: 15000, senderName: 'Savita Shah'});
    expect(await moneyOf(f4)).toEqual(expect.objectContaining({pending: 15000, status: 'pending'}));
    // Pending money never counts as paid.
    expect(await tally()).toEqual(expect.objectContaining({billed: 15000, pending: 15000, outstanding: 0}));
    expect((await tally()).paid ?? 0).toBe(0);
    await decide(confirmPaymentReport, {reportId, amount: 15000});
    expect(await moneyOf(f4)).toEqual(expect.objectContaining({paid: 15000, pending: 0, status: 'paid'}));
    expect(await tally()).toEqual(expect.objectContaining({billed: 15000, paid: 15000, pending: 0, outstanding: 0}));
    const [entry] = (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
    expect(entry).toEqual(expect.objectContaining({kind: 'payment', method: 'zelle', amount: 15000, reportId}));
    // The confirmed payment gets its numbered receipt (#332), naming the sender.
    const receipts = (await db().collection(`events/${E}/receipts`).get()).docs.map((d) => d.data());
    expect(receipts).toEqual([expect.objectContaining({number: '0001', method: 'zelle', reference: 'Savita Shah',
      amount: 15000, registrationId: f4})]);
    expect(entry.receiptNumber).toBe('0001');
  });

  test('C-14 F11\'s Zelle never arrives: the treasurer rejects the report, the family is emailed and is unpaid again', async () => {
    const f11 = await registerId('f11', [aged('Kavita', 38), aged('Ishan', 13), aged('Mira', 7)]);
    const {reportId} = await report('f11', {method: 'zelle', amount: 15000});
    expect((await moneyOf(f11)).status).toBe('pending');
    await decide(rejectPaymentReport, {reportId, reason: 'Nothing arrived in our account by Feb 20'});
    expect(await moneyOf(f11)).toEqual(expect.objectContaining({pending: 0, outstanding: 15000, status: 'unpaid'}));
    const mail = (await db().collection('mailOutbox').where('template', '==', 'paymentReportRejected').get()).docs;
    expect(mail.map((d) => d.data().to)).toEqual(['f11@example.com']);
    expect(mail[0].data().data.reason).toBe('Nothing arrived in our account by Feb 20');
  });

  test('C-15 F5\'s Zelle is $400 against a $450 fee: the treasurer records $400 and the balance shows $50', async () => {
    const f5 = await registerId('f5', [aged('Vikram', 47), aged('Anjali', 45), aged('Rohan', 18), aged('Tara', 14)]);
    const {reportId} = await report('f5', {method: 'zelle', amount: 45000});
    await decide(confirmPaymentReport, {reportId, amount: 40000});
    expect(await moneyOf(f5)).toEqual(expect.objectContaining({
      paid: 40000, pending: 0, balanceDue: 5000, outstanding: 5000, status: 'partlyPaid',
    }));
  });

  test('C-08 the children\'s age goes from 17 to 12: the owner moves Ishan (13) to Adult, keeping F11\'s fee, or letting it follow', async () => {
    await db().doc(`events/${E}/members/owner`).set({
      uid: 'owner', roleIds: ['owner'], crewIds: [], permissions: computePermissions(['owner'], {}),
    });
    const f11 = await registerId('f11', [aged('Kavita', 38), aged('Ishan', 13), aged('Mira', 7)]);
    const groupId = (await db().doc(`events/${E}/registrations/${f11}`).get()).data()!.groupId;
    await treasurer(recordPayment, {registrationId: f11, amount: 15000, method: 'check', reference: '3101'});
    const categories = [
      {id: 'child', name: 'Child', maxAge: 12, isChild: true}, {id: 'adult', name: 'Adult', minAge: 13},
    ];
    const owner = (data: object) => ftest.wrap(saveCategories)({auth: {uid: 'owner'}, data: {eventId: E, categories, ...data}});
    const ishan = async () => (await db().collection(`events/${E}/participants`).where('name', '==', 'Ishan').get())
      .docs[0].data();

    expect((await owner({preview: true})).moves).toEqual([{from: 'child', to: 'adult', count: 1}]);
    // Moved, fee kept: F11 stays paid at $150.
    await owner({existing: 'move', fees: 'keep'});
    expect((await ishan()).categoryId).toBe('adult');
    await priceGroupNow(db(), E, groupId);
    expect(await moneyOf(f11)).toEqual(expect.objectContaining({status: 'paid'}));
    expect((await moneyOf(f11)).fee.total).toBe(15000);

    // Back to 17, then moved with fees following: Ishan is priced as an adult.
    await owner({categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      existing: 'move', fees: 'keep'});
    expect((await ishan()).categoryId).toBe('child');
    await owner({existing: 'move', fees: 'update'});
    await priceGroupNow(db(), E, groupId);
    expect((await moneyOf(f11)).fee.total).toBe(30000);
    expect(await moneyOf(f11)).toEqual(expect.objectContaining({paid: 15000, balanceDue: 15000, status: 'partlyPaid'}));
  });

  test('C-11 one person cancels, the family stays, and its places and fee recalculate', async () => {
    const f3 = await registerId('f3', [
      aged('Kunal', 44), aged('Meera', 41), aged('Ramesh', 72), aged('Kamla', 70), aged('Asha', 8),
    ]);
    expect((await moneyOf(f3)).fee.total).toBe(60000);
    await treasurer(recordPayment, {registrationId: f3, amount: 60000, method: 'check', reference: '2210'});
    const places = async () => (await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed;
    expect(await places()).toBe(5);

    // Ramesh can't come: the family sends its registration without him.
    const people = (await db().collection(`events/${E}/participants`).where('registrationId', '==', f3).get()).docs
      .filter((d) => d.data().name !== 'Ramesh')
      .map((d) => ({id: d.id, name: d.data().name, birthDate: d.data().isChild ? '2019-01-01' : '1980-01-01', answers: {}}));
    await ftest.wrap(updateRegistration)({
      auth: {uid: 'f3', token: {email: 'f3@example.com'}},
      data: {slug: SLUG, groupName: 'f3', contact: {email: 'f3@example.com'}, groupAnswers: {}, people},
    });

    expect((await db().doc(`events/${E}/registrations/${f3}`).get()).data()!.status).toBe('submitted');
    expect(await places()).toBe(4);
    // $450 now, $600 paid: Refund due shows, and nothing is refunded on its own.
    expect(await moneyOf(f3)).toEqual(expect.objectContaining({paid: 60000, refundDue: 15000, status: 'paid'}));
    expect((await moneyOf(f3)).fee.total).toBe(45000);
    expect((await moneyOf(f3)).refunded ?? 0).toBe(0);
    expect(await tally()).toEqual(expect.objectContaining({billed: 45000, refundDue: 15000}));
  });
  test('C-17 F4\'s card is declined: nothing is recorded or sent, F4 stays Unpaid and can pay again', async () => {
    const fake = await cardReady();
    const id = await registerId('f4', [aged('Vikram', 45)]);
    await db().collection('mailOutbox').get().then((s) => Promise.all(s.docs.map((d) => d.ref.delete())));
    const first = await payByCard('f4');
    // Stripe shows the decline on its own page; the page is never paid and expires.
    await stripeSends(fake, 'checkout.session.expired', 'cs_test_1', 'evt_c17');
    expect(await ledger()).toEqual([]);
    expect((await db().collection('mailOutbox').get()).size).toBe(0);
    expect(await moneyOf(id)).toEqual(expect.objectContaining({status: 'unpaid', amountToPay: 15000}));
    const again = await payByCard('f4');
    expect(again.url).not.toBe(first.url);
  });

  test('C-18 F5 taps Pay twice and Stripe sends its event three times: one $450 payment', async () => {
    const fake = await cardReady();
    const id = await registerId('f5', [aged('Rohan', 18), aged('Meena', 44), aged('Sunil', 47)]);
    const taps = await Promise.all([payByCard('f5'), payByCard('f5')]);
    expect(taps[0].url).toBe(taps[1].url);
    fake.pay('cs_test_1');
    const results = [];
    for (const id of ['evt_c18_a', 'evt_c18_a', 'evt_c18_b']) {
      results.push((await stripeSends(fake, 'checkout.session.completed', 'cs_test_1', id)).result);
    }
    expect(results).toEqual(['applied', 'duplicate', 'duplicate']);
    const entries = await ledger();
    expect(entries).toEqual([expect.objectContaining({kind: 'payment', method: 'card', amount: 45000})]);
    expect(await moneyOf(id)).toEqual(expect.objectContaining({paid: 45000, status: 'paid'}));
    expect((await tally()).paid).toBe(45000);
  });
});

describe('Receipts (#332)', () => {
  const {issueReceipt, useReceiptRendererForTests} = require('../src/money/receipts');
  const {receiptHtml} = require('../src/money/receiptHtml');
  const pages: string[] = [];
  beforeEach(async () => {
    pages.length = 0;
    useReceiptRendererForTests({render: async (html: string) => {
      pages.push(html);
      return Buffer.from(html, 'utf8');
    }});
    await db().doc(`events/${E}`).update({'settings.money.receipt': {
      legalName: 'Derod Gaam Samaj Inc.', address: '1 Main St, Dallas TX', ein: '12-3456789', charity501c3: true,
      prefix: 'DGC-2027',
    }});
  });
  afterAll(() => useReceiptRendererForTests(null));

  test('C-07 receipts name the organization and the payment method: check #1043 and a card payment each get the next number', async () => {
    const fake = await cardReady();
    const f4 = await registerId('f4', [aged('Neha', 40)]);
    await treasurer(recordPayment, {registrationId: f4, amount: 15000, method: 'check', reference: '1043'});
    await registerId('f5', [aged('Rohan', 18), aged('Meena', 44), aged('Sunil', 47)]);
    await payByCard('f5');
    fake.pay('cs_test_1');
    await stripeSends(fake, 'checkout.session.completed', 'cs_test_1', 'evt_c07');

    const numbers = (await db().collection(`events/${E}/receipts`).orderBy('seq').get()).docs.map((d) => d.id);
    expect(numbers).toEqual(['DGC-2027-0001', 'DGC-2027-0002']);
    for (const n of numbers) await issueReceipt(E, n);
    const [check, card] = pages;
    for (const page of pages) {
      expect(page).toContain('Derod Gaam Samaj Inc.');
      expect(page).toContain('EIN 12-3456789');
    }
    expect(check).toContain('Check #1043');
    expect(check).toContain('DGC-2027-0001');
    expect(card).toContain('Card');
    expect(card).toContain('DGC-2027-0002');
    const mail = await db().collection('mailOutbox').where('template', '==', 'paymentReceipt').get();
    expect(mail.docs.map((d) => d.data().attachments[0].filename).sort())
      .toEqual(['DGC-2027-0001.pdf', 'DGC-2027-0002.pdf']);
  });

  test('Z-06 the 501(c)(3) wording: fee and donation apart, the no-goods-or-services statement with legal name, EIN and date, kept in English on a Gujarati receipt', () => {
    const view = {
      language: 'gu', kind: 'payment', number: 'DGC-2027-0007', issuedAt: Date.UTC(2027, 1, 10, 18),
      timeZone: 'America/Chicago', currency: 'USD', eventTitle: 'દેરોદ ગામ સંમેલન 2027', words: {fee: 'ફી', group: 'પરિવાર'},
      organization: {legalName: 'Derod Gaam Samaj Inc.', address: '', ein: '12-3456789', charity501c3: true},
      groupName: 'Patel', contactName: 'Asha Patel', method: 'zelle', reference: 'Asha Patel',
      amount: 25100, feePart: 15000, donationPart: 10100, fee: null, noFee: false, paid: 15000, refunded: 0,
      balanceDue: 0, donationReceived: 10100, refundPolicy: null,
    };
    const page = receiptHtml(view);
    expect(page).toContain('Registration fee: not tax-deductible.');
    expect(page).toContain('No goods or services were provided in exchange for this donation of $101.00. ' +
      'Derod Gaam Samaj Inc. is a tax-exempt organization under section 501(c)(3) of the Internal Revenue Code, ' +
      'EIN 12-3456789. Date received: February 10, 2027.');
    expect(page).toContain('નોંધણી ફી: કરમાં બાદ મળવાપાત્ર નથી.');
    expect(page).toContain('$150.00');
    expect(page).toContain('$101.00');
    const english = receiptHtml({...view, language: 'en'});
    expect(english).not.toContain('નોંધણી');
  });
});

describe('Refunds and cancellations (#333)', () => {
  const realNow = clock.now;
  afterEach(() => {
    clock.now = realNow;
  });
  /** F[n] pays the whole fee by card through the fake Stripe. */
  async function paidByCard(fake: FakeGateway, uid: string, n: number) {
    await payByCard(uid);
    const session = [...fake.sessions.values()].pop()!;
    fake.pay(session.id);
    await stripeSends(fake, 'checkout.session.completed', session.id, `evt_${uid}_${n}`);
  }
  const cancelMine = (uid: string) => ftest.wrap(cancelRegistration)({auth: {uid}, data: {slug: SLUG}});

  test('C-06 F8 cancels after paying $300: the treasurer refunds $300 to the card; F8 leaves every count and total, and the record is kept', async () => {
    const fake = await cardReady();
    const f8 = await registerId('f8', [aged('Nilesh', 52), aged('Hema', 50)]);
    await paidByCard(fake, 'f8', 1);
    expect(await moneyOf(f8)).toEqual(expect.objectContaining({paid: 30000, status: 'paid'}));
    const places = async () => (await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed;
    expect(await places()).toBe(2);

    // No refund policy set: the family's request is the whole $300, and nothing is refunded yet.
    expect(await cancelMine('f8')).toEqual({status: 'cancelled', refundRequested: 30000});
    expect((await moneyOf(f8)).refunded ?? 0).toBe(0);
    expect(fake.calls.some((c) => c.op === 'createRefund')).toBe(false);
    const due = await treasurer(getRefundsDue, {});
    expect(due.rows).toEqual([expect.objectContaining({registrationId: f8, refundDue: 30000, groupName: 'f8'})]);

    await treasurer(issueRefund, {registrationId: f8, amount: 30000, method: 'card'});
    expect(fake.calls.filter((c) => c.op === 'createRefund')).toHaveLength(1);
    expect(await moneyOf(f8)).toEqual(expect.objectContaining({refunded: 30000, refundDue: 0, status: 'refunded'}));
    expect(await places()).toBe(0);
    expect(await tally()).toEqual(expect.objectContaining({billed: 0, paid: 0, outstanding: 0, refundDue: 0}));
    // The cancellation and the refund stay on record, with a refund receipt.
    const reg = (await db().doc(`events/${E}/registrations/${f8}`).get()).data()!;
    expect(reg).toEqual(expect.objectContaining({status: 'cancelled', cancelReason: 'byGroup'}));
    const log = (await db().collection(`events/${E}/registrations/${f8}/changes`).get()).docs.map((d) => d.data().action);
    expect(log).toEqual(expect.arrayContaining(['cancelled', 'refundRequested', 'refundIssued']));
    expect((await ledger()).find((e) => e.kind === 'refund')).toEqual(expect.objectContaining({
      method: 'card', amount: 30000, receiptNumber: '0002',
    }));
  });

  test('C-10 F5 removes Rohan after paying $450: $150 refund due, handled by the treasurer', async () => {
    const f5 = await registerId('f5', [aged('Vikram', 47), aged('Anjali', 45), aged('Rohan', 18), aged('Tara', 14)]);
    await treasurer(recordPayment, {registrationId: f5, amount: 45000, method: 'check', reference: '1043'});
    const people = (await db().collection(`events/${E}/participants`).where('registrationId', '==', f5).get()).docs
      .filter((d) => d.data().name !== 'Rohan')
      .map((d) => ({id: d.id, name: d.data().name, birthDate: d.data().isChild ? '2013-01-01' : '1980-01-01', answers: {}}));
    await ftest.wrap(updateRegistration)({
      auth: {uid: 'f5', token: {email: 'f5@example.com'}},
      data: {slug: SLUG, groupName: 'f5', contact: {email: 'f5@example.com'}, groupAnswers: {}, people},
    });
    expect(await moneyOf(f5)).toEqual(expect.objectContaining({refundDue: 15000, status: 'paid'}));
    expect((await treasurer(getRefundsDue, {})).rows).toEqual([expect.objectContaining({registrationId: f5, refundDue: 15000})]);

    await treasurer(issueRefund, {registrationId: f5, amount: 15000, method: 'check', reference: '501'});
    expect(await moneyOf(f5)).toEqual(expect.objectContaining({refunded: 15000, refundDue: 0, balanceDue: 0, status: 'paid'}));
    expect((await treasurer(getRefundsDue, {})).rows).toEqual([]);
  });

  test('C-13 the refund window is a setting: 100% until Jun 1, 50% until Jul 1, none after, on the day the family cancels', async () => {
    await db().doc(`events/${E}`).update({'settings.money.refundPolicy': {
      steps: [{until: Date.UTC(2027, 5, 1), percent: 100}, {until: Date.UTC(2027, 6, 1), percent: 50}],
      afterPercent: 0, keepCardFee: false,
    }});
    const ids: Record<string, string> = {};
    for (const uid of ['f1', 'f2', 'f3']) {
      ids[uid] = await registerId(uid, [aged(uid, 40), aged(`${uid}b`, 40)]);
      await treasurer(recordPayment, {registrationId: ids[uid], amount: 30000, method: 'cash'});
    }
    clock.now = () => Date.UTC(2027, 4, 20);
    expect((await cancelMine('f1')).refundRequested).toBe(30000);
    clock.now = () => Date.UTC(2027, 5, 20);
    expect((await cancelMine('f2')).refundRequested).toBe(15000);
    clock.now = () => Date.UTC(2027, 6, 5);
    expect((await cancelMine('f3')).refundRequested).toBe(0);
    // The $0 request still reaches the treasurer, who decides.
    const due = await treasurer(getRefundsDue, {});
    expect(due.rows.map((r: {registrationId: string}) => r.registrationId).sort()).toEqual(Object.values(ids).sort());
    expect(due.total).toBe(45000);
  });
});
