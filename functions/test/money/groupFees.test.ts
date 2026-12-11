/**
 * Spec #321 Req 9, 11, 14; L37 (#326): every group in a priced event gets
 * its fee however it arrived. A group added by hand or imported gets a
 * quiet registration (status and kind `added`, owner decision on #326)
 * holding its fee, never linked from the group, taking no places and never
 * anyone's "my registration"; a completion link upgrades it in place. A
 * group's people changing works its fee out again; an event's first prices
 * price every group; groups on personal RSVP links carry no fee.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {priceGroupNow, onFeePeopleWritten, onPricesSet, pricesSet, addedRegistrationId} =
  require('../../src/money/groupFees');
const {sendCompletionLink} = require('../../src/registration/completion');
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {getMyRegistration} = require('../../src/registration/myRegistration');
const {getRegistrationForm} = require('../../src/registration/registrationForm');
const {getRegistrationSummary} = require('../../src/registration/committee');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const MAY = Date.UTC(2027, 4, 2, 18);
const prices = {
  byCategory: {adult: 15000, child: 5000}, uncategorised: null, perGroup: null, groupCap: null, tiers: [], addOns: {},
};

async function seed({priced = true} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'nita'], memberCount: 2, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), sections: [], registrationRoleId: 'participant',
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
      },
      ...(priced ? {money: {prices}} : {}),
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  for (const [uid, roleIds] of [['owner', ['owner']], ['nita', ['participant']]] as const) {
    await db().doc(`events/${E}/members/${uid}`).set({
      uid, roleIds, crewIds: [], permissions: computePermissions([...roleIds], {}),
      ...(uid === 'nita' ? {groupIds: ['g1']} : {}),
    });
  }
  // The organizer added the Shahs by hand; Nita is their linked adult.
  await db().doc(`events/${E}/groups/g1`).set({name: 'Shah', sortName: 'shah', adultUids: ['nita']});
  await person('nita', 'Nita Shah', 'adult');
  await person('rohan', 'Rohan Shah', 'child');
}

const person = (id: string, name: string, categoryId: string | null, over: object = {}) =>
  db().doc(`events/${E}/participants/${id}`).set({
    name, sortName: name.toLowerCase(), groupId: 'g1', isChild: categoryId === 'child', status: 'active',
    categoryId, ...over,
  });
const added = () => db().doc(`events/${E}/registrations/${addedRegistrationId('g1')}`);
const feeOf = async (id = addedRegistrationId('g1')) =>
  (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()?.fee;
const realNow = clock.now;

beforeEach(async () => {
  await clearFirestoreEmulator();
  clock.now = () => FEB;
});
afterAll(() => {
  clock.now = realNow;
  ftest.cleanup();
});

describe('a group added by hand (Req 11, L37)', () => {
  test('gets a quiet registration with its fee, not linked from the group and taking no places', async () => {
    await seed();
    expect(await priceGroupNow(db(), E, 'g1')).toBe('priced');
    const reg = (await added().get()).data()!;
    expect(reg).toEqual(expect.objectContaining({groupId: 'g1', kind: 'added', status: 'added', contactUid: null, size: 2}));
    const fee = await feeOf();
    expect(fee.lines.map((l: any) => [l.personId, l.amount, l.pricedOn])).toEqual([['nita', 15000, FEB], ['rohan', 5000, FEB]]);
    expect(fee.total).toBe(20000);
    const group = (await db().doc(`events/${E}/groups/g1`).get()).data()!;
    expect(group.registrationId).toBeUndefined();
    expect(group.registrationStatus).toBeUndefined();
    expect((await db().doc(`events/${E}/registrationTally/current`).get()).exists).toBe(false);
  });

  test('working it out again changes nothing', async () => {
    await seed();
    await priceGroupNow(db(), E, 'g1');
    const before = await feeOf();
    clock.now = () => MAY;
    expect(await priceGroupNow(db(), E, 'g1')).toBe('unchanged');
    expect(await feeOf()).toEqual(before);
  });

  test('a person added at the door is priced that day; one removed takes their line away', async () => {
    await seed();
    await priceGroupNow(db(), E, 'g1');
    clock.now = () => MAY;
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 20000, child: 5000}});
    const ref = db().doc(`events/${E}/participants/kiran`);
    const before = await ref.get();
    await person('kiran', 'Kiran Shah', 'adult');
    await ftest.wrap(onFeePeopleWritten)({
      data: ftest.makeChange(before, await ref.get()), params: {eventId: E, participantId: 'kiran'},
    });
    expect((await feeOf()).lines.map((l: any) => [l.personId, l.amount])).toEqual(
      [['nita', 15000], ['rohan', 5000], ['kiran', 20000]]);
    expect((await added().get()).data()!.size).toBe(3);

    const rohan = db().doc(`events/${E}/participants/rohan`);
    const was = await rohan.get();
    await rohan.delete();
    await ftest.wrap(onFeePeopleWritten)({
      data: ftest.makeChange(was, await rohan.get()), params: {eventId: E, participantId: 'rohan'},
    });
    expect((await feeOf()).total).toBe(35000);
  });

  test('an imported group is priced as its people arrive', async () => {
    await seed();
    await db().doc(`events/${E}/groups/g2`).set({name: 'Desai', sortName: 'desai', adultUids: []});
    const ref = db().doc(`events/${E}/participants/meera`);
    const before = await ref.get();
    await ref.set({name: 'Meera Desai', sortName: 'meera desai', groupId: 'g2', isChild: false, status: 'active',
      categoryId: 'adult', imported: true, externalId: 'X-17'});
    await ftest.wrap(onFeePeopleWritten)({
      data: ftest.makeChange(before, await ref.get()), params: {eventId: E, participantId: 'meera'},
    });
    expect((await feeOf(addedRegistrationId('g2'))).total).toBe(15000);
  });

  test('a change that cannot change a fee is ignored', async () => {
    await seed();
    await priceGroupNow(db(), E, 'g1');
    const ref = db().doc(`events/${E}/participants/nita`);
    const before = await ref.get();
    await ref.update({name: 'Nita R. Shah'});
    clock.now = () => MAY;
    await ftest.wrap(onFeePeopleWritten)({
      data: ftest.makeChange(before, await ref.get()), params: {eventId: E, participantId: 'nita'},
    });
    expect((await feeOf()).pricedAt).toBe(FEB);
  });

  test('an event without prices gets no quiet registrations', async () => {
    await seed({priced: false});
    expect(await priceGroupNow(db(), E, 'g1')).toBe('skipped');
    expect((await added().get()).exists).toBe(false);
  });

  test('a group on a personal RSVP link carries no fee (Req 14)', async () => {
    await seed();
    await db().doc(`events/${E}/registrationLinks/h1`).set({groupId: 'g1', active: true, tokenHash: 'h1'});
    expect(await priceGroupNow(db(), E, 'g1')).toBe('skipped');
    expect((await added().get()).exists).toBe(false);
  });
});

describe('the quiet registration is nobody\'s "my registration"', () => {
  test('a linked adult of the group finds no registration, and the summary counts none', async () => {
    await seed();
    await priceGroupNow(db(), E, 'g1');
    const mine = await ftest.wrap(getMyRegistration)({auth: {uid: 'nita'}, data: {slug: SLUG}});
    expect(mine.registration ?? null).toBeNull();
    const form = await ftest.wrap(getRegistrationForm)({auth: {uid: 'nita'}, data: {slug: SLUG}});
    expect(form.registration).toBeNull();
    expect(form.fee).toBeNull();
    const summary = await ftest.wrap(getRegistrationSummary)({auth: {uid: 'owner'}, data: {eventId: E}});
    expect(JSON.stringify(summary)).not.toContain('added');
  });
});

describe('completing a group added by hand', () => {
  test('the link upgrades the quiet registration in place, and completing keeps its lines', async () => {
    await seed();
    await priceGroupNow(db(), E, 'g1');
    const {registrationId} = await ftest.wrap(sendCompletionLink)({
      auth: {uid: 'owner'}, data: {eventId: E, groupId: 'g1', email: 'nita@example.com'},
    });
    expect(registrationId).toBe(addedRegistrationId('g1'));
    const draft = (await added().get()).data()!;
    expect(draft.status).toBe('draft');
    expect(draft.kind).toBeUndefined();
    clock.now = () => MAY;
    await db().doc(`events/${E}`).update({'settings.money.prices.byCategory': {adult: 20000, child: 9000}});
    await ftest.wrap(submitRegistration)({
      auth: {uid: 'nita', token: {email: 'nita@example.com', email_verified: true}},
      data: {slug: SLUG, submissionId: 's1', completeRegistrationId: registrationId, contact: {email: 'nita@example.com'},
        people: [{id: 'nita', name: 'Nita Shah', birthDate: '1985-02-02', answers: {}}]},
    });
    const fee = await feeOf();
    expect(fee.lines.map((l: any) => [l.personId, l.amount]).sort()).toEqual([['nita', 15000], ['rohan', 5000]]);
    expect((await added().get()).data()!.status).toBe('submitted');
  });

  test('a donation chosen while completing is kept apart from the fee (#331)', async () => {
    await seed();
    await db().doc(`events/${E}`).update({
      'settings.money.donation': {on: true, heading: {en: 'Help'}, note: null, suggested: [2500]},
    });
    await priceGroupNow(db(), E, 'g1');
    const {registrationId} = await ftest.wrap(sendCompletionLink)({
      auth: {uid: 'owner'}, data: {eventId: E, groupId: 'g1', email: 'nita@example.com'},
    });
    await ftest.wrap(submitRegistration)({
      auth: {uid: 'nita', token: {email: 'nita@example.com', email_verified: true}},
      data: {slug: SLUG, submissionId: 's1', completeRegistrationId: registrationId, contact: {email: 'nita@example.com'},
        people: [{id: 'nita', name: 'Nita Shah', birthDate: '1985-02-02', answers: {}}], donation: {pledged: 2500}},
    });
    const money = (await added().collection('money').doc('current').get()).data()!;
    expect(money.donation).toEqual({pledged: 2500, processingHelp: 0, received: 0});
    expect(money.amountToPay).toBe(money.balanceDue + 2500);
  });
});

describe('an event\'s first prices (Req 11)', () => {
  test('price every group already in it, registered or added by hand, at that day', async () => {
    await seed({priced: false});
    const {registrationId} = await ftest.wrap(submitRegistration)({
      auth: {uid: 'asha', token: {email: 'asha@example.com'}},
      data: {slug: SLUG, submissionId: 'a1', groupName: 'Patel', contact: {email: 'asha@example.com'},
        people: [{name: 'Asha Patel', birthDate: '1980-03-01', answers: {}}], groupAnswers: {}},
    });
    expect(await feeOf(registrationId)).toBeUndefined();
    const ref = db().doc(`events/${E}`);
    const before = await ref.get();
    clock.now = () => MAY;
    await ref.update({'settings.money': {prices}});
    const after = await ref.get();
    expect(pricesSet(before.data(), after.data())).toBe(true);
    await ftest.wrap(onPricesSet)({data: ftest.makeChange(before, after), params: {eventId: E}});
    expect((await feeOf(registrationId)).lines.map((l: any) => [l.amount, l.pricedOn])).toEqual([[15000, MAY]]);
    expect((await feeOf()).total).toBe(20000);
    // Later price changes are not "first prices".
    expect(pricesSet(after.data(), after.data())).toBe(false);
  });
});
