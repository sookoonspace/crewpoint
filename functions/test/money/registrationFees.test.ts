/**
 * Spec #321 Req 8, 9, 11, 12, 13, 14; Testing Strategy 2 (#326): the server
 * works out and stores each registration's fee in
 * `registrations/{id}/money/current` when a group registers, edits or
 * completes a registration; later price changes leave stored fees alone;
 * the form and event page get the price rules (never the EIN or anyone's
 * money); quoteFee prices a form as Submit would; personal RSVP links carry
 * no fee. Groups added by hand or imported come with #326's next PR.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {updateRegistration} = require('../../src/registration/updateRegistration');
const {getRegistrationForm} = require('../../src/registration/registrationForm');
const {findPublicEvent} = require('../../src/registration/eventPage');
const {quoteFee} = require('../../src/money/quoteFee');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const MAY = Date.UTC(2027, 4, 2, 18);

const money = {
  prices: {
    byCategory: {adult: 15000, child: 5000}, uncategorised: null, perGroup: null, groupCap: null,
    tiers: [{until: Date.UTC(2027, 2, 1, 6), label: {en: 'Early-bird'}, byCategory: {adult: 12500}}],
    addOns: {golf: 2500},
  },
  methods: {
    card: {on: true}, zelle: {on: true, to: 'treasurer@example.org', name: 'Sample Nonprofit'},
    check: {on: true, payee: 'Sample Nonprofit', address: '1 Main St'}, cash: {on: true}, atCheckIn: {on: false},
  },
  donation: {on: true, heading: {en: 'Give'}, note: null, suggested: [2500]},
  partPayments: {on: true, minimum: 5000},
  payBy: Date.UTC(2027, 5, 1),
  refundPolicy: {steps: [{until: Date.UTC(2027, 5, 1), percent: 100}], afterPercent: 0, keepCardFee: false},
  receipt: {legalName: 'Sample Nonprofit Inc.', ein: '12-3456789', charity501c3: true, prefix: 'DGC-2027', address: ''},
};

async function seed(over: {money?: object | null} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner'], memberCount: 1, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: true, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      ...(over.money === null ? {} : {money: over.money ?? money}),
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  await db().doc(`events/${E}/members/owner`).set({
    uid: 'owner', roleIds: ['owner'], crewIds: [], permissions: computePermissions(['owner'], {}),
  });
  await db().doc(`events/${E}/sessions/golf`).set({
    title: 'Golf clinic', hidden: false, attendance: 'bySession',
    startAt: new Date(Date.UTC(2027, 6, 17, 15)), endAt: new Date(Date.UTC(2027, 6, 17, 17)),
  });
}

const asha = {name: 'Asha Patel', birthDate: '1980-03-01', answers: {}, signUps: ['golf']};
const dev = {name: 'Dev Patel', birthDate: '2016-05-09', answers: {}};
const form = (over: object = {}) => ({
  slug: SLUG, submissionId: 'sub-1', groupName: 'Patel', contact: {email: 'asha@example.com'},
  people: [asha, dev], groupAnswers: {}, ...over,
});
const auth = {uid: 'asha', token: {email: 'asha@example.com'}};
const call = (fn: unknown, data: object) => ftest.wrap(fn)({auth, data});
const feeOf = async (registrationId: string) =>
  (await db().doc(`events/${E}/registrations/${registrationId}/money/current`).get()).data()?.fee;

const realNow = clock.now;
beforeEach(async () => {
  await clearFirestoreEmulator();
  clock.now = () => FEB;
});
afterAll(() => {
  clock.now = realNow;
  ftest.cleanup();
});

describe('fees on registering (Req 8)', () => {
  test('submitting stores the fee with its lines, at that day\'s tier, on the money document only', async () => {
    await seed();
    const {registrationId} = await call(submitRegistration, form());
    const fee = await feeOf(registrationId);
    expect(fee.lines.map((l: any) => [l.categoryId, l.amount, l.tier, l.pricedOn])).toEqual([
      ['adult', 12500, 'Early-bird', FEB], ['child', 5000, 'Early-bird', FEB],
    ]);
    expect(fee.addOns).toEqual([expect.objectContaining({sessionId: 'golf', amount: 2500})]);
    expect(fee.total).toBe(20000);
    // Amounts never go on the registration, group or people.
    const reg = (await db().doc(`events/${E}/registrations/${registrationId}`).get()).data()!;
    const group = (await db().doc(`events/${E}/groups/${reg.groupId}`).get()).data()!;
    for (const doc of [reg, group]) expect(JSON.stringify(doc)).not.toMatch(/\b(12500|20000)\b|fee/);
  });

  test('an event without prices stores no fee', async () => {
    await seed({money: null});
    const {registrationId} = await call(submitRegistration, form());
    expect(await feeOf(registrationId)).toBeUndefined();
  });

  test('a waitlisted group is priced too, though asked to pay only once it has a place', async () => {
    await seed();
    await db().doc(`events/${E}`).update({capacity: 1});
    const {registrationId, status} = await call(submitRegistration, form());
    expect(status).toBe('waitlisted');
    expect((await feeOf(registrationId)).total).toBe(20000);
  });
});

describe('fees on editing (Req 9)', () => {
  async function registered() {
    await seed();
    const {registrationId} = await call(submitRegistration, form());
    const people = (await db().collection(`events/${E}/participants`).get()).docs
      .map((d) => ({id: d.id, ...d.data()}) as any);
    return {registrationId, ashaId: people.find((p) => p.name === 'Asha Patel').id,
      devId: people.find((p) => p.name === 'Dev Patel').id};
  }

  test('a person added later is priced at that day; the others keep theirs, even after prices change', async () => {
    const {registrationId, ashaId, devId} = await registered();
    clock.now = () => MAY;
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 20000, child: 9000}});
    await call(updateRegistration, form({people: [
      {...asha, id: ashaId}, {...dev, id: devId}, {name: 'Mira Patel', birthDate: '1982-01-01', answers: {}},
    ]}));
    const fee = await feeOf(registrationId);
    expect(fee.lines.map((l: any) => [l.amount, l.pricedOn])).toEqual([[12500, FEB], [5000, FEB], [20000, MAY]]);
    expect(fee.total).toBe(40000);
  });

  test('a removed person takes their line away', async () => {
    const {registrationId, ashaId} = await registered();
    await call(updateRegistration, form({people: [{...asha, id: ashaId}]}));
    const fee = await feeOf(registrationId);
    expect(fee.lines.map((l: any) => l.personId)).toEqual([ashaId]);
    expect(fee.total).toBe(15000);
  });

  test('a price change alone leaves the stored fee as it was', async () => {
    const {registrationId} = await registered();
    const before = await feeOf(registrationId);
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 99000, child: 99000}});
    expect(await feeOf(registrationId)).toEqual(before);
  });
});

describe('fees on completing a group added by hand (Req 11)', () => {
  test('the group\'s people on the form and the rest are all priced', async () => {
    await seed();
    await db().doc(`events/${E}/groups/g1`).set({name: 'Shah', sortName: 'shah', adultUids: []});
    const person = (id: string, name: string, categoryId: string) => db().doc(`events/${E}/participants/${id}`).set({
      name, sortName: name.toLowerCase(), groupId: 'g1', isChild: categoryId === 'child', status: 'active', categoryId,
    });
    await person('nita', 'Nita Shah', 'adult');
    await person('rohan', 'Rohan Shah', 'child');
    await db().doc(`events/${E}/registrations/c1`).set({
      groupId: 'g1', contactUid: null, status: 'draft', completion: {email: 'nita@example.com', by: 'owner', at: FEB},
    });
    await ftest.wrap(submitRegistration)({
      auth: {uid: 'nita-account', token: {email: 'nita@example.com', email_verified: true}},
      data: {slug: SLUG, submissionId: 's1', completeRegistrationId: 'c1', contact: {email: 'nita@example.com'},
        people: [{id: 'nita', name: 'Nita Shah', birthDate: '1985-02-02', answers: {}}]},
    });
    const fee = await feeOf('c1');
    expect(fee.lines.map((l: any) => [l.personId, l.amount]).sort()).toEqual([['nita', 12500], ['rohan', 5000]]);
  });
});

describe('what the form and event page get (Req 12, 13)', () => {
  test('the form gets prices, ways to pay with details, donation, part payments, pay-by and refunds; never the EIN', async () => {
    await seed();
    const view = await call(getRegistrationForm, {slug: SLUG});
    expect(view.money).toEqual(expect.objectContaining({
      currency: 'USD',
      prices: money.prices,
      methods: ['zelle', 'check', 'cash'],
      zelle: {to: 'treasurer@example.org', name: 'Sample Nonprofit'},
      check: {payee: 'Sample Nonprofit', address: '1 Main St'},
      donation: money.donation,
      partPayments: money.partPayments,
      payBy: money.payBy,
      refundPolicy: money.refundPolicy,
    }));
    const text = JSON.stringify(view);
    expect(text).not.toContain('12-3456789');
    expect(text).not.toContain('DGC-2027');
    expect(view.fee).toBeNull();
  });

  test('a registered group reads its own stored fee with the form', async () => {
    await seed();
    await call(submitRegistration, form());
    expect((await call(getRegistrationForm, {slug: SLUG})).fee.total).toBe(20000);
  });

  test('the event page gets the price summary\'s rules and categories, never payment details or anyone\'s money', async () => {
    await seed();
    await call(submitRegistration, form());
    const {view} = await findPublicEvent(SLUG);
    expect(view.price).toEqual({
      currency: 'USD',
      prices: money.prices,
      categories: [{id: 'child', name: 'Child', maxAge: 17}, {id: 'adult', name: 'Adult', minAge: 18}],
    });
    const text = JSON.stringify(view);
    for (const hidden of ['treasurer', '12-3456789', '20000', 'Main St']) expect(text).not.toContain(hidden);
  });

  test('without prices both say nothing about money', async () => {
    await seed({money: null});
    expect((await call(getRegistrationForm, {slug: SLUG})).money).toBeNull();
    expect((await findPublicEvent(SLUG)).view.price).toBeNull();
  });
});

describe('quoteFee (Req 13)', () => {
  test('prices a form as Submit would, writing nothing', async () => {
    await seed();
    const {fee} = await call(quoteFee, form());
    expect(fee.total).toBe(20000);
    expect((await db().collection(`events/${E}/registrations`).get()).size).toBe(0);
  });

  test('when editing, people already registered keep their lines', async () => {
    await seed();
    await call(submitRegistration, form());
    const ashaId = (await db().collection(`events/${E}/participants`).where('name', '==', 'Asha Patel').get()).docs[0].id;
    clock.now = () => MAY;
    const {fee} = await call(quoteFee, form({people: [{...asha, id: ashaId}, {name: 'Mira', birthDate: '1982-01-01', answers: {}}]}));
    expect(fee.lines.map((l: any) => l.amount)).toEqual([12500, 15000]);
  });

  test('an event without prices quotes nothing', async () => {
    await seed({money: null});
    expect(await call(quoteFee, form())).toEqual({fee: null});
  });

  test('signing in is required', async () => {
    await seed();
    await expect(ftest.wrap(quoteFee)({data: form()})).rejects.toEqual(expect.objectContaining({code: 'unauthenticated'}));
  });
});

test('personal RSVP links carry no fee (Req 14)', async () => {
  const fs = require('fs');
  const path = require('path');
  const source = fs.readFileSync(path.join(__dirname, '../../src/registration/rsvpLinks.ts'), 'utf8');
  expect(source).not.toMatch(/feeToStore|moneyDoc|priceGroup/);
  // And a priced event's form never prices an RSVP party: they register
  // through the link, which writes no money document.
  await seed();
  expect((await db().collectionGroup('money').get()).size).toBe(0);
});
