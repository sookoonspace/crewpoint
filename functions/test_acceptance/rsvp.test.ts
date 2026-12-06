/**
 * Personal RSVP links acceptance (#252; Spec #233 Req 13, 47-49). Test
 * names start with the scenario ID from `ai_specs/event-platform-plan.md`
 * and `docs/guide/GAPS.md`. The committee makes a party's link with
 * `manageRsvpLink` (or `createRsvpLinks` for all), guests answer through
 * `saveRsvp` with no account, `remindRsvp` chases the rest (#253), and
 * counts come from `recalculateEvent`.
 */
import {Timestamp} from 'firebase-admin/firestore';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../test/setup';
import {computePermissions} from '../src/events/permissions';

/* eslint-disable @typescript-eslint/no-var-requires */
const ftest = require('firebase-functions-test')();
getAdminApp();
const {getRsvp, saveRsvp, manageRsvpLink} = require('../src/registration/rsvpLinks');
const {recalculateEvent} = require('../src/counts/recalculate');
const {createRsvpLinks, remindRsvp} = require('../src/registration/rsvpDelivery');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'asha-ravi';
const db = () => getAdminDb();

/** A wedding: dinner, by invitation, a meal per guest and a side per party. */
async function seed() {
  await db().doc(`events/${E}`).set({
    title: 'Asha & Ravi', status: 'published', templateId: 'wedding', creatorId: 'owner',
    adminIds: ['owner'], memberIds: ['owner'], timeZone: 'America/Chicago', capacity: 150,
    startDate: Timestamp.fromDate(new Date('2027-05-01T00:00:00Z')), dateOnly: true,
    settings: {
      attendancePolicy: 'everyone',
      registration: {
        mode: 'invited', extraGuests: 1,
        sections: [{id: 'dinner', name: {en: 'Dinner'}, fieldIds: ['meal', 'side']}],
      },
    },
  });
  await db().doc(`events/${E}/members/owner`).set({
    uid: 'owner', roleIds: ['owner'], permissions: computePermissions(['owner'], {}),
  });
  await db().doc(`events/${E}/fields/meal`).set({
    label: 'Meal', type: 'singleChoice', options: ['Veg', 'Chicken'], scope: 'participant',
    visibility: 'standard', required: true, order: 0,
  });
  await db().doc(`events/${E}/fields/side`).set({
    label: 'Side', type: 'singleChoice', options: ['Bride', 'Groom'], scope: 'group', visibility: 'standard', order: 1,
  });
  const party = async (groupId: string, name: string, people: string[]) => {
    await db().doc(`events/${E}/groups/${groupId}`).set({name, sortName: name.toLowerCase()});
    for (const [i, person] of people.entries()) {
      await db().doc(`events/${E}/participants/${groupId}-${i}`).set({
        name: person, sortName: person.toLowerCase(), groupId, isChild: false, status: 'active',
        fields: {}, createdAt: Timestamp.fromMillis(1000 + i),
      });
    }
  };
  await party('shah', 'Shah', ['Anil Shah', 'Mira Shah', 'Dev Shah']);
  await party('rao', 'Rao', ['Gita Rao', 'Sam Rao']);
}

const linkFor = async (groupId: string) => {
  const made = await ftest.wrap(manageRsvpLink)({auth: {uid: 'owner'}, data: {eventId: E, groupId, action: 'create'}});
  return String(made.link).split('/r/')[1];
};
const save = (token: string, data: object) => ftest.wrap(saveRsvp)({data: {token, ...data}, rawRequest: {headers: {}}});
const counts = async () => {
  await recalculateEvent(db(), E, new Date());
  return (await db().doc(`events/${E}/stats/current`).get()).data()!;
};

beforeEach(async () => {
  await clearFirestoreEmulator();
  await seed();
});
afterAll(() => ftest.cleanup());

test('PA-02 GAP-WED-13 a guest answers from the personal link, with no install or account', async () => {
  const token = await linkFor('shah');
  // No auth at all: the link is the invitation.
  const page = await ftest.wrap(getRsvp)({data: {token}, rawRequest: {headers: {'x-forwarded-for': '10.3.0.1'}}});
  expect(page.guests.map((g: {name: string}) => g.name)).toEqual(['Anil Shah', 'Mira Shah', 'Dev Shah']);
  expect(await save(token, {answers: {'shah-0': 'yes'}, people: {'shah-0': {meal: 'Veg'}}}))
    .toEqual({yes: 1, maybe: 0, no: 0});
  // Nobody became a member (Req 62).
  expect((await db().collection(`events/${E}/members`).get()).size).toBe(1);
});

test('WE-01 the guest list keeps each party with its plus-ones; Yes counts, Maybe apart, No nowhere', async () => {
  const shah = await linkFor('shah');
  await save(shah, {
    answers: {'shah-0': 'yes', 'shah-1': 'maybe', 'shah-2': 'no'},
    people: {'shah-0': {meal: 'Veg'}, 'shah-1': {meal: 'Chicken'}},
    extras: [{name: 'Guest of Anil Shah', guestOf: 'shah-0', answers: {meal: 'Chicken'}}],
  });
  const stats = await counts();
  // Anil and his plus-one; Rao's party has no link and counts as added.
  expect(stats.event.total).toBe(4);
  expect(stats.rsvp).toEqual({yes: 2, maybe: 1, no: 1, notAnswered: 0});
  expect(stats.notConfirmed.maybe).toEqual({groups: 1, people: 1});
  const plusOne = await db().collection(`events/${E}/participants`).where('guestOf', '==', 'shah-0').get();
  expect(plusOne.docs.map((d) => d.data().groupId)).toEqual(['shah']);
});

test('WE-03 each guest\'s meal choice is totalled for the caterer, counting only those coming', async () => {
  const shah = await linkFor('shah');
  const rao = await linkFor('rao');
  await save(shah, {
    answers: {'shah-0': 'yes', 'shah-1': 'yes', 'shah-2': 'maybe'},
    people: {'shah-0': {meal: 'Veg'}, 'shah-1': {meal: 'Chicken'}, 'shah-2': {meal: 'Veg'}},
  });
  await save(rao, {
    answers: {'rao-0': 'yes', 'rao-1': 'no'},
    people: {'rao-0': {meal: 'Veg'}},
    extras: [{name: 'Kiran', guestOf: 'rao-0', answers: {meal: 'Veg'}}],
  });
  const stats = await counts();
  expect(stats.event.byField.meal).toEqual({Veg: 3, Chicken: 1});
});

test('WE-05 guests are grouped by side, with counts', async () => {
  const shah = await linkFor('shah');
  const rao = await linkFor('rao');
  await save(shah, {
    answers: {'shah-0': 'yes', 'shah-1': 'yes'},
    people: {'shah-0': {meal: 'Veg'}, 'shah-1': {meal: 'Veg'}},
    groupAnswers: {side: 'Bride'},
  });
  await save(rao, {answers: {'rao-0': 'yes'}, people: {'rao-0': {meal: 'Veg'}}, groupAnswers: {side: 'Groom'}});
  const stats = await counts();
  // Dev Shah has not answered and Sam Rao has not either, so neither counts.
  expect(stats.event.byField.side).toEqual({Bride: 2, Groom: 1});
  const brideSide = await db().collection(`events/${E}/groups`).where('filterTags', 'array-contains', 'side=Bride').get();
  expect(brideSide.docs.map((d) => d.id)).toEqual(['shah']);
});

test('WE-02 "Remind those who haven\'t answered" emails only the parties with no answer', async () => {
  await db().doc(`events/${E}/participants/shah-0/private/details`).set({email: 'anil@example.com'});
  await db().doc(`events/${E}/participants/rao-0/private/details`).set({email: 'gita@example.com'});
  const owner = {auth: {uid: 'owner'}, data: {eventId: E}};
  expect(await ftest.wrap(createRsvpLinks)(owner)).toEqual({created: 2, kept: 0});
  // The Shahs answer; the Raos don't.
  await save(await linkFor('shah'), {answers: {'shah-0': 'no', 'shah-1': 'no', 'shah-2': 'no'}});
  expect(await ftest.wrap(remindRsvp)(owner)).toEqual({sent: 1, noEmail: 0});
  const mail = (await db().collection('mailOutbox').get()).docs.map((d) => d.data());
  expect(mail.map((m) => [m.to, m.template])).toEqual([['gita@example.com', 'rsvpReminder']]);
});
