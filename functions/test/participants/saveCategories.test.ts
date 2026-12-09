/**
 * #351: changing an event's age groups. A preview says who would move; the
 * organizer keeps people where they are or moves them, and when moving,
 * keeps their fees or (with money.refund) lets them follow the new age
 * group. Waivers for an age group follow the move.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {saveCategories} = require('../../src/participants/saveCategories');
const {recordPayment} = require('../../src/money/finance');
const {priceGroupNow} = require('../../src/money/groupFees');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const CHILD = {id: 'child', name: 'Child', maxAge: 17, isChild: true};
const ADULT = {id: 'adult', name: 'Adult', minAge: 18};
// The children's age going from 17 to 12.
const NEW = [{...CHILD, maxAge: 12}, {...ADULT, minAge: 13}];

async function seed({waivers = false} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'mgr'], memberCount: 2, capacity: 50,
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [CHILD, ADULT],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers, contact: true},
        registrationRoleId: 'participant',
      },
      money: {prices: {byCategory: {adult: 15000, child: 0}}},
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  for (const [uid, permissions] of [
    ['owner', computePermissions(['owner'], {})],
    // Manages the event, but does not handle refunds.
    ['mgr', ['event.manage', 'participants.read']],
  ] as [string, string[]][]) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds: [], crewIds: [], permissions});
  }
}

const person = (name: string, birthDate: string) => ({name, birthDate, answers: {}});

/** The Patels: Amit (adult, $150), Dev (15, a child, free) and Riya (11). */
async function register() {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid: 'asha', token: {email: 'asha@example.com'}},
    data: {slug: SLUG, submissionId: 's1', groupName: 'Patels', contact: {email: 'asha@example.com'},
      people: [person('Amit', '1980-03-01'), person('Dev', '2012-05-01'), person('Riya', '2016-05-09')],
      groupAnswers: {}, acceptWaivers: undefined},
  });
  const reg = (await db().doc(`events/${E}/registrations/${registrationId}`).get()).data()!;
  return {registrationId: registrationId as string, groupId: reg.groupId as string};
}

const save = (data: object, uid = 'owner') =>
  ftest.wrap(saveCategories)({auth: {uid}, data: {eventId: E, categories: NEW, ...data}});
const dev = async () => (await db().collection(`events/${E}/participants`).where('name', '==', 'Dev').get()).docs[0];
const money = async (id: string) => (await db().doc(`events/${E}/registrations/${id}/money/current`).get()).data()!;
const refusal = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    const err = e as {details?: {reason?: string; problems?: string[]}; code?: string};
    return err.details?.problems ?? err.details?.reason ?? err.code;
  }
  throw new Error('expected a refusal');
};

const realNow = clock.now;
beforeEach(async () => {
  await clearFirestoreEmulator();
  clock.now = () => FEB;
});
afterAll(() => {
  clock.now = realNow;
  ftest.cleanup();
});

describe('saveCategories', () => {
  test('a preview says who would move and writes nothing', async () => {
    await seed();
    await register();
    expect(await save({preview: true})).toEqual({
      total: 1, moves: [{from: 'child', to: 'adult', count: 1}], noBirthDate: 0, priced: true, canUpdateFees: true,
    });
    expect((await save({preview: true}, 'mgr')).canUpdateFees).toBe(false);
    const event = (await db().doc(`events/${E}`).get()).data()!;
    expect(event.settings.categories).toEqual([CHILD, ADULT]);
    expect((await dev()).data().categoryId).toBe('child');
  });

  test('keep: the new age groups apply only from now on', async () => {
    await seed();
    await register();
    expect(await save({existing: 'keep'})).toEqual({moved: 0});
    expect((await db().doc(`events/${E}`).get()).data()!.settings.categories).toEqual(NEW);
    expect((await dev()).data().categoryId).toBe('child');
    const log = (await db().collection(`events/${E}/settingsLog`).get()).docs.map((d) => d.data());
    expect(log).toEqual([expect.objectContaining({action: 'categoriesChanged', existing: 'keep', moved: 0})]);
  });

  test('move, keeping fees: Dev is an adult now, and the group still owes $150', async () => {
    await seed();
    const {registrationId, groupId} = await register();
    expect(await save({existing: 'move', fees: 'keep'})).toEqual({moved: 1});
    const d = (await dev()).data();
    expect([d.categoryId, d.isChild]).toEqual(['adult', false]);
    const devId = (await dev()).id;
    const line = (await money(registrationId)).fee.lines.find((l: {personId: string}) => l.personId === devId);
    expect([line.categoryId, line.amount]).toEqual(['adult', 0]);
    // The re-pricing a changed person sets off finds nothing to change.
    await priceGroupNow(db(), E, groupId);
    expect((await money(registrationId)).fee.total).toBe(15000);
    const changes = (await db().collection(`events/${E}/registrations/${registrationId}/changes`).get()).docs
      .map((c) => c.data());
    expect(changes).toEqual(expect.arrayContaining([
      expect.objectContaining({action: 'categoryChanged', people: 1, fees: 'keep', by: 'owner'}),
    ]));
  });

  test('move, updating fees: Dev is priced as an adult and a paid group owes more', async () => {
    await seed();
    const {registrationId, groupId} = await register();
    await ftest.wrap(recordPayment)({auth: {uid: 'owner'}, data: {
      eventId: E, registrationId, amount: 15000, method: 'cash', idempotencyKey: 'paid-in-full-1',
    }});
    expect((await money(registrationId)).status).toBe('paid');
    await save({existing: 'move', fees: 'update'});
    await priceGroupNow(db(), E, groupId);
    expect(await money(registrationId)).toEqual(expect.objectContaining({
      paid: 15000, balanceDue: 15000, status: 'partlyPaid',
    }));
    expect((await money(registrationId)).fee.total).toBe(30000);
  });

  test('updating fees needs money.refund', async () => {
    await seed();
    await register();
    expect(await refusal(save({existing: 'move', fees: 'update'}, 'mgr'))).toBe('feesNeedRefund');
    expect(await save({existing: 'move', fees: 'keep'}, 'mgr')).toEqual({moved: 1});
  });

  test('only event.manage, and the age groups must make sense', async () => {
    await seed();
    await db().doc(`events/${E}/members/plain`).set({uid: 'plain', roleIds: [], crewIds: [], permissions: []});
    expect(await refusal(save({existing: 'keep'}, 'plain'))).toBe('permission-denied');
    expect(await refusal(save({categories: [{id: 'a', name: '', minAge: 20, maxAge: 10}]})))
      .toEqual(['categories.0.name', 'categories.0.maxAge']);
    expect(await refusal(save({categories: [{id: 'a', name: 'A'}, {id: 'a', name: 'B', minAge: 131}]})))
      .toEqual(['categories.1.id', 'categories.1.minAge']);
  });

  test('a waiver for adults is missing for Dev once he moves', async () => {
    await seed({waivers: true});
    await db().doc(`events/${E}/waivers/w1`).set({
      title: {en: 'Pool'}, text: {en: 'Text'}, version: 1, appliesTo: {kind: 'category', id: 'adult'}, required: false,
      requireLatest: false,
    });
    await register();
    expect((await dev()).data().missingWaivers).toEqual([]);
    await save({existing: 'move', fees: 'keep'});
    expect((await dev()).data()).toEqual(expect.objectContaining({missingWaivers: ['w1'], waiversMissing: true}));
  });
});
