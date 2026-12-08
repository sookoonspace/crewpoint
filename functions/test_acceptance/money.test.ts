/**
 * Stage 2B money acceptance (#326 onward). Test names start with the
 * scenario ID from docs/testing/CREWPOINT_CONVENTION_TEST_v4.md. Families
 * register through `submitRegistration`, and the server stores each
 * registration's fee in `registrations/{id}/money/current`.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../test/setup';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../src/registration/submitRegistration');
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
}

/** Someone [age] on Jan 1, 2027, so the same age on the event's first day. */
const aged = (name: string, age: number) => ({name, birthDate: `${2027 - age}-01-01`, answers: {}});

async function register(uid: string, people: object[]) {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid, token: {email: `${uid}@example.com`}},
    data: {slug: SLUG, submissionId: `${uid}-1`, groupName: uid, contact: {email: `${uid}@example.com`}, people,
      groupAnswers: {}},
  });
  return (await db().doc(`events/${E}/registrations/${registrationId}/money/current`).get()).data()!.fee;
}

beforeEach(async () => {
  await clearFirestoreEmulator();
  await seed();
});
afterAll(() => ftest.cleanup());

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
});
