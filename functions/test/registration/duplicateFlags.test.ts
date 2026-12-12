/**
 * Spec #233 Req 38-42 (#250): likely duplicates flagged on submit without
 * telling the submitter, listed side by side, cleared for good, and
 * merged with places, counts, membership and the change logs.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {getDuplicates, clearDuplicate, mergeRegistrations} = require('../../src/registration/duplicateFlags');
const {getGroupRegistration} = require('../../src/registration/committee');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const DAY = 24 * 3600_000;
const db = () => getAdminDb();
const rejected = (code: string, reason?: string) =>
  expect.objectContaining({code, ...(reason ? {details: expect.objectContaining({reason})} : {})});

async function seed({capacity = 20} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner',
    adminIds: ['owner'], memberIds: ['owner', 'pia'], memberCount: 2, capacity, timeZone: 'America/Chicago',
    startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.now() + 30 * DAY, sections: [], registrationRoleId: 'participant',
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  for (const [uid, roleIds] of [['owner', ['owner']], ['pia', ['participant']]] as const) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds, crewIds: [], permissions: computePermissions([...roleIds], {})});
  }
}

const register = (uid: string, people: object[], email = `${uid}@example.com`) =>
  ftest.wrap(submitRegistration)({auth: {uid}, data: {
    slug: SLUG, submissionId: `s-${uid}`, groupName: `${uid} family`, contact: {email}, people,
  }});
const call = (fn: unknown, data: object, uid = 'owner') => ftest.wrap(fn)({auth: {uid}, data: {eventId: E, ...data}});
const reg = async (id: string) => (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
const peopleOf = async (registrationId: string) =>
  (await db().collection(`events/${E}/participants`).where('registrationId', '==', registrationId).get()).docs
    .map((d) => ({id: d.id, ...d.data()} as any));
const ramesh = {name: 'Ramesh Patel', birthDate: '1960-03-01'};
const kamla = {name: 'Kamla Patel', birthDate: '1962-05-05'};

beforeEach(() => clearFirestoreEmulator());
afterAll(() => ftest.cleanup());

describe('likely duplicates', () => {
  test('Req 38: a match is flagged on both, the registration still goes in, and nothing tells the submitter', async () => {
    await seed();
    const f3 = await register('f3', [ramesh, kamla]);
    const f10 = await register('f10', [{name: 'ramesh  PATEL', birthDate: '1960-03-01'}, {name: 'Kámla Patel', birthDate: '1963-01-01'}],
      'f3@example.com');
    expect(f10).toEqual({registrationId: f10.registrationId, status: 'submitted', waitlistPosition: null});
    expect((await reg(f3.registrationId)).duplicateOf).toEqual([f10.registrationId]);
    expect((await reg(f10.registrationId)).duplicateOf).toEqual([f3.registrationId]);
    const flagged = [...await peopleOf(f3.registrationId), ...await peopleOf(f10.registrationId)];
    expect(flagged.every((p) => p.possibleDuplicate === true)).toBe(true);
    // The committee's group view links to the pair.
    const view = await call(getGroupRegistration, {groupId: (await reg(f3.registrationId)).groupId});
    expect(view.registration.duplicateOf).toEqual([f10.registrationId]);
    // A different family is not flagged.
    const other = await register('f4', [{name: 'Gita Rao', birthDate: '1984-04-04'}]);
    expect((await reg(other.registrationId)).duplicateOf ?? []).toEqual([]);
  });

  test('Req 39: the committee lists the pairs side by side, with the people matched; nobody else can', async () => {
    await seed();
    const f3 = await register('f3', [ramesh, kamla]);
    const f10 = await register('f10', [ramesh], 'f3@example.com');
    const {pairs} = await call(getDuplicates, {});
    expect(pairs).toHaveLength(1);
    const [pair] = pairs;
    const sides = [pair.a, pair.b].map((s: {registrationId: string}) => s.registrationId).sort();
    expect(sides).toEqual([f3.registrationId, f10.registrationId].sort());
    expect(pair.matches).toHaveLength(1);
    expect(JSON.stringify(pair)).not.toContain('1960-03-01');
    expect(JSON.stringify(pair)).not.toContain('@example.com');
    await expect(call(getDuplicates, {}, 'pia')).rejects.toEqual(rejected('permission-denied'));
  });

  test('Req 41: "Not a duplicate" clears the pair for good', async () => {
    await seed();
    const f3 = await register('f3', [ramesh]);
    const f10 = await register('f10', [ramesh]);
    const {pairs: [pair]} = await call(getDuplicates, {});
    await call(clearDuplicate, {pairId: pair.pairId});
    expect((await call(getDuplicates, {})).pairs).toEqual([]);
    expect((await reg(f3.registrationId)).duplicateOf).toEqual([]);
    expect((await peopleOf(f10.registrationId))[0].possibleDuplicate).toBe(false);
    // Flagging the same pair again opens nothing.
    /* eslint-disable-next-line @typescript-eslint/no-var-requires */
    const {flagDuplicates} = require('../../src/registration/duplicateFlags');
    await flagDuplicates(db(), E, f10.registrationId);
    expect((await call(getDuplicates, {})).pairs).toEqual([]);
  });

  test('Req 40, B-11: a merge keeps one, moves the new people, fills blanks, and takes access back', async () => {
    await seed({capacity: 10});
    const f3 = await register('f3', [ramesh, kamla]);
    const f10 = await register('f10', [ramesh, {name: 'Dev Patel', birthDate: '2001-01-01'}]);
    const [keepRamesh] = (await peopleOf(f3.registrationId)).filter((p) => p.name === 'Ramesh Patel');
    const [dupRamesh] = (await peopleOf(f10.registrationId)).filter((p) => p.name === 'Ramesh Patel');
    // F10 answered a question F3 left blank.
    await db().doc(`events/${E}/participants/${dupRamesh.id}`).update({fields: {diet: 'Jain'}});
    expect((await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed).toBe(4);
    expect((await db().doc(`events/${E}/members/f10`).get()).exists).toBe(true);

    await expect(call(mergeRegistrations, {keepId: f3.registrationId, mergeId: f10.registrationId,
      same: [{keep: keepRamesh.id, merge: 'nobody'}]})).rejects.toEqual(rejected('invalid-argument', 'invalid'));
    await expect(call(mergeRegistrations, {keepId: f3.registrationId, mergeId: f10.registrationId, same: []}, 'pia'))
      .rejects.toEqual(rejected('permission-denied'));
    const result = await call(mergeRegistrations, {
      keepId: f3.registrationId, mergeId: f10.registrationId, same: [{keep: keepRamesh.id, merge: dupRamesh.id}],
    });
    expect(result).toEqual({keptId: f3.registrationId, moved: 1, matched: 1});

    const kept = await peopleOf(f3.registrationId);
    expect(kept.map((p) => p.name).sort()).toEqual(['Dev Patel', 'Kamla Patel', 'Ramesh Patel']);
    expect(kept.find((p) => p.id === keepRamesh.id).fields).toEqual({diet: 'Jain'});
    expect(kept.every((p) => p.possibleDuplicate === false)).toBe(true);
    expect((await db().doc(`events/${E}/participants/${dupRamesh.id}`).get()).exists).toBe(false);
    expect(await peopleOf(f10.registrationId)).toEqual([]);
    expect(await reg(f10.registrationId)).toEqual(expect.objectContaining({
      status: 'cancelled', cancelReason: 'merged', mergedInto: f3.registrationId,
    }));
    expect((await reg(f3.registrationId))).toEqual(expect.objectContaining({size: 3, duplicateOf: []}));
    // Places and counts at once: 4 before, 3 after.
    expect((await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed).toBe(3);
    expect((await db().doc(`events/${E}/stats/current`).get()).data()!.event.total).toBe(3);
    // F10's contact loses access; F3's keeps it.
    expect((await db().doc(`events/${E}/members/f10`).get()).exists).toBe(false);
    expect((await db().doc(`events/${E}/members/f3`).get()).exists).toBe(true);
    const log = async (id: string) =>
      (await db().collection(`events/${E}/registrations/${id}/changes`).get()).docs.map((d) => d.data().action);
    expect(await log(f3.registrationId)).toContain('merged');
    expect(await log(f10.registrationId)).toContain('mergedInto');
    expect((await call(getDuplicates, {})).pairs).toEqual([]);
    // Merging a cancelled registration is refused.
    await expect(call(mergeRegistrations, {keepId: f3.registrationId, mergeId: f10.registrationId, same: []}))
      .rejects.toEqual(rejected('failed-precondition', 'wrongStatus'));
  });

  test('Req 42: a payment on the merged registration moves to the kept one and is logged (#333)', async () => {
    await seed();
    const f3 = await register('f3', [ramesh]);
    const f10 = await register('f10', [ramesh]);
    await db().doc(`events/${E}/registrations/${f10.registrationId}/money/current`).set({paid: 600});
    const [keep] = await peopleOf(f3.registrationId);
    const [dup] = await peopleOf(f10.registrationId);
    await call(mergeRegistrations, {keepId: f3.registrationId, mergeId: f10.registrationId, same: [{keep: keep.id, merge: dup.id}]});
    const changes = (await db().collection(`events/${E}/registrations/${f3.registrationId}/changes`).get()).docs
      .map((d) => d.data()).find((c) => c.action === 'merged');
    expect(changes?.moneyMoved).toBe(true);
    const kept = (await db().doc(`events/${E}/registrations/${f3.registrationId}/money/current`).get()).data();
    expect(kept?.paid).toBe(600);
  });
});
