/**
 * Spec #233 Req 13, 13a, 47-49, 62 (#252): personal RSVP links. The
 * committee makes, replaces and turns off a group's link; a guest with no
 * account opens it, answers Yes, No or Maybe for each guest, adds extra
 * guests up to the allowance, and changes answers until the deadline.
 * Tokens are 128-bit and stored hashed; a wrong or turned-off one says only
 * that the invitation is no longer valid.
 */
import {Timestamp} from 'firebase-admin/firestore';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';

/* eslint-disable @typescript-eslint/no-var-requires */
const ftest = require('firebase-functions-test')();
getAdminApp();
const {getRsvp, saveRsvp, getRsvpLink, manageRsvpLink, hashToken, RSVP_SAVES_PER_HOUR} =
  require('../../src/registration/rsvpLinks');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'wedding-secret-id';
const db = () => getAdminDb();
const ROLES: Record<string, string[]> = {owner: ['owner'], guest: ['participant']};

async function seed(over: object = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Asha & Ravi', status: 'published', creatorId: 'owner', adminIds: ['owner'],
    memberIds: Object.keys(ROLES), timeZone: 'America/Chicago', capacity: 100,
    startDate: Timestamp.fromMillis(Date.UTC(2027, 4, 1)), dateOnly: true,
    settings: {
      registration: {
        mode: 'invited', extraGuests: 1,
        sections: [{id: 's1', name: {en: 'Dinner'}, fieldIds: ['meal', 'side']}],
      },
      categories: [{id: 'adult', name: 'Adult'}],
    },
    ...over,
  });
  for (const [uid, roleIds] of Object.entries(ROLES)) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds, permissions: computePermissions(roleIds, {})});
  }
  await db().doc(`events/${E}/fields/meal`).set({
    label: 'Meal', type: 'singleChoice', options: ['Veg', 'Chicken'], scope: 'participant',
    gu: {label: 'ભોજન', options: ['', 'ચિકન']},
    visibility: 'standard', required: true, order: 0,
  });
  await db().doc(`events/${E}/fields/side`).set({
    label: 'Side', type: 'singleChoice', options: ['Bride', 'Groom'], scope: 'group', visibility: 'standard', order: 1,
  });
  await db().doc(`events/${E}/groups/g1`).set({name: 'Shah', sortName: 'shah'});
  for (const [id, name] of [['anil', 'Anil'], ['mira', 'Mira'], ['dev', 'Dev'], ['tara', 'Tara']]) {
    await db().doc(`events/${E}/participants/${id}`).set({
      name, sortName: name.toLowerCase(), groupId: 'g1', isChild: false, status: 'active', categoryId: 'adult',
      fields: {}, createdAt: Timestamp.fromMillis(Date.UTC(2026, 0, 1) + name.length),
    });
  }
}

const manage = (action: string, over: object = {}, uid = 'owner') =>
  ftest.wrap(manageRsvpLink)({auth: {uid}, data: {eventId: E, groupId: 'g1', action, ...over}});
const tokenOf = (link: string) => link.split('/r/')[1];
let address = 0;
const open = (token: string) =>
  ftest.wrap(getRsvp)({data: {token}, rawRequest: {headers: {'x-forwarded-for': `10.2.0.${++address}`}}});
const save = (token: string, data: object) => ftest.wrap(saveRsvp)({data: {token, ...data}, rawRequest: {headers: {}}});
const person = async (id: string) => (await db().doc(`events/${E}/participants/${id}`).get()).data()!;

beforeEach(() => clearFirestoreEmulator());
afterAll(() => ftest.cleanup());

describe('manageRsvpLink', () => {
  test('makes one 128-bit link per group, stored only as its hash, and marks the guests not answered', async () => {
    await seed();
    const made = await manage('create');
    expect(made.active).toBe(true);
    const token = tokenOf(made.link);
    expect(token).toMatch(/^[A-Za-z0-9_-]{22}$/);
    const links = await db().collection(`events/${E}/registrationLinks`).get();
    expect(links.docs.map((d) => d.id)).toEqual([hashToken(token)]);
    expect(JSON.stringify(links.docs[0].data())).not.toContain(token);
    expect((await person('anil')).rsvp).toBe('notAnswered');
    // Making it again keeps the same link, and the committee can read it again.
    expect((await manage('create')).link).toBe(made.link);
    const read = await ftest.wrap(getRsvpLink)({auth: {uid: 'owner'}, data: {eventId: E, groupId: 'g1'}});
    expect(read.link).toBe(made.link);
  });

  test('needs registrations.manage', async () => {
    await seed();
    await expect(manage('create', {}, 'guest')).rejects.toEqual(expect.objectContaining({code: 'permission-denied'}));
  });

  test('refuses a group that registered through the form', async () => {
    await seed();
    await db().doc(`events/${E}/registrations/r1`).set({groupId: 'g1', status: 'submitted', contactUid: 'x'});
    await db().doc(`events/${E}/groups/g1`).update({registrationId: 'r1'});
    await expect(manage('create')).rejects.toEqual(expect.objectContaining({details: {reason: 'registered'}}));
  });
});

describe('opening a link (Req 13a)', () => {
  test('a guest with no account sees the party, never the event\'s ID', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    const view = await open(token);
    expect(view.state).toBe('open');
    expect(view.title).toBe('Asha & Ravi');
    expect(view.groupName).toBe('Shah');
    expect(view.guests.map((g: {name: string}) => g.name)).toEqual(['Dev', 'Anil', 'Mira', 'Tara']);
    expect(view.extraGuests).toBe(1);
    expect(view.fields.map((f: {id: string}) => f.id)).toEqual(['meal', 'side']);
    expect(view.fields[0].gu).toEqual({label: 'ભોજન', options: ['', 'ચિકન']});
    expect(JSON.stringify(view)).not.toContain(E);
    const link = (await db().collection(`events/${E}/registrationLinks`).get()).docs[0].data();
    expect(link.openedAt).toBeDefined();
  });

  test('a missing, wrong, turned-off or replaced token is no longer valid', async () => {
    await seed();
    const first = tokenOf((await manage('create')).link);
    const invalid = expect.objectContaining({
      code: 'not-found', message: 'This invitation is no longer valid.', details: {reason: 'invalid'},
    });
    await expect(open('')).rejects.toEqual(invalid);
    await expect(open('AAAAAAAAAAAAAAAAAAAAAA')).rejects.toEqual(invalid);
    const second = tokenOf((await manage('replace')).link);
    expect(second).not.toBe(first);
    await expect(open(first)).rejects.toEqual(invalid);
    expect((await open(second)).state).toBe('open');
    await manage('turnOff');
    await expect(open(second)).rejects.toEqual(invalid);
    await expect(save(second, {answers: {anil: 'yes'}})).rejects.toEqual(invalid);
  });

  test('a draft event shows only that it is not open yet', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    await db().doc(`events/${E}`).update({status: 'draft'});
    expect(await open(token)).toEqual({state: 'notOpen'});
  });
});

describe('saveRsvp (Req 47-49)', () => {
  test('WE-01 PA-02: Yes, Maybe, No and a plus-one, with a meal each (WE-03) and the side (WE-05)', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    const result = await save(token, {
      answers: {anil: 'yes', mira: 'maybe', dev: 'no'},
      people: {anil: {meal: 'Veg'}, mira: {meal: 'Chicken'}},
      extras: [{name: 'Guest of Anil', guestOf: 'anil', answers: {meal: 'Chicken'}}],
      groupAnswers: {side: 'Bride'},
    });
    expect(result).toEqual({yes: 2, maybe: 1, no: 1});
    expect((await person('anil'))).toEqual(expect.objectContaining({
      rsvp: 'yes', registrationStatus: 'submitted', fields: {meal: 'Veg'}, filterTags: ['meal=Veg'],
    }));
    expect((await person('mira')).rsvp).toBe('maybe');
    expect((await person('dev')).rsvp).toBe('no');
    expect((await person('tara')).rsvp).toBe('notAnswered');
    const extras = await db().collection(`events/${E}/participants`).where('guestOf', '==', 'anil').get();
    expect(extras.docs.map((d) => [d.data().name, d.data().rsvp, d.data().fields])).toEqual([
      ['Guest of Anil', 'yes', {meal: 'Chicken'}],
    ]);
    expect((await db().doc(`events/${E}/groups/g1`).get()).data()!.fields).toEqual({side: 'Bride'});
    const regs = await db().collection(`events/${E}/registrations`).get();
    expect(regs.docs[0].data()).toEqual(expect.objectContaining({
      kind: 'rsvp', status: 'submitted', contactUid: null, size: 2, groupId: 'g1',
    }));
    expect((await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed).toBe(2);
    // Links make no one a member (Req 62).
    expect((await db().collection(`events/${E}/members`).get()).size).toBe(2);

    // Answers change until the deadline: Anil can't come, so his guest goes.
    await save(token, {answers: {anil: 'no', mira: 'yes'}, people: {mira: {meal: 'Chicken'}}, extras: []});
    expect((await person('anil')).rsvp).toBe('no');
    expect((await db().collection(`events/${E}/participants`).where('guestOf', '==', 'anil').get()).size).toBe(0);
    expect((await db().doc(`events/${E}/registrationTally/current`).get()).data()!.placesUsed).toBe(1);
    const log = await regs.docs[0].ref.collection('changes').get();
    expect(log.docs.map((d) => d.data().action).sort()).toEqual(['rsvpAnswered', 'rsvpChanged']);
  });

  test('a guest saying Yes must answer required questions; extras stay within the allowance', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    await expect(save(token, {
      answers: {anil: 'yes'}, people: {anil: {}},
      extras: [{name: 'A', guestOf: 'anil', answers: {meal: 'Veg'}}, {name: 'B', guestOf: 'anil', answers: {meal: 'Veg'}}],
    })).rejects.toEqual(expect.objectContaining({
      code: 'invalid-argument', details: {reason: 'invalid', problems: ['extras', 'people.anil.meal']},
    }));
    await manage('setExtraGuests', {extraGuests: 2});
    expect((await save(token, {
      answers: {anil: 'yes'}, people: {anil: {meal: 'Veg'}},
      extras: [{name: 'A', guestOf: 'anil', answers: {meal: 'Veg'}}, {name: 'B', guestOf: 'anil', answers: {meal: 'Veg'}}],
    })).yes).toBe(3);
  });

  test('past the deadline answers show but no longer change', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    await db().doc(`events/${E}`).update({'settings.registration.deadline': Date.now() - 1000});
    expect((await open(token)).state).toBe('closed');
    await expect(save(token, {answers: {anil: 'yes'}, people: {anil: {meal: 'Veg'}}}))
      .rejects.toEqual(expect.objectContaining({details: {reason: 'closed'}}));
  });

  test('about 30 saves an hour per link, then "try again in a few minutes"', async () => {
    await seed();
    const token = tokenOf((await manage('create')).link);
    for (let i = 0; i < RSVP_SAVES_PER_HOUR; i++) await save(token, {answers: {dev: 'no'}});
    await expect(save(token, {answers: {dev: 'no'}})).rejects.toEqual(expect.objectContaining({
      code: 'resource-exhausted', message: 'Please try again in a few minutes.', details: {reason: 'rateLimited'},
    }));
  }, 120000);
});
