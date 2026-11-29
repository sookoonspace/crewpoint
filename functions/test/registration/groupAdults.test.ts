/**
 * Spec #233 Req 43-46, 52 (#251): the contact invites another adult of the
 * group by email or phone; whoever signs in with that email or phone
 * becomes a linked adult who can do what the contact can on that group;
 * the contact removes linked adults and hands over the contact role.
 */
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {inviteGroupAdult, acceptGroupInvite, removeGroupAdult, handOverContact} =
  require('../../src/registration/groupAdults');
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {getMyRegistration} = require('../../src/registration/myRegistration');
const {updateRegistration} = require('../../src/registration/updateRegistration');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const DAY = 24 * 3600_000;
const db = () => getAdminDb();
const rejected = (code: string, reason?: string) =>
  expect.objectContaining({code, ...(reason ? {details: expect.objectContaining({reason})} : {})});

async function seed({capacity = 10, review = false} = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner',
    adminIds: ['owner'], memberIds: ['owner'], memberCount: 1, capacity, timeZone: 'America/Chicago',
    startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.now() + 30 * DAY, sections: [], review,
        registrationRoleId: 'participant',
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  await db().doc(`events/${E}/members/owner`).set({
    uid: 'owner', roleIds: ['owner'], crewIds: [], permissions: computePermissions(['owner'], {}),
  });
}

const asha = {uid: 'asha', token: {email: 'asha@example.com', email_verified: true}};
const meeraByEmail = {uid: 'meera', token: {email: 'meera@example.com', email_verified: true}};
const meeraByPhone = {uid: 'meera', token: {phone_number: '+13125550100'}};
const call = (fn: unknown, auth: object | null, data: object) =>
  ftest.wrap(fn)({...(auth ? {auth} : {}), data: {slug: SLUG, ...data}});

async function register(auth: object = asha, groupName = 'Patels', names = ['Asha Patel', 'Meera Patel', 'Dev Patel']) {
  await call(submitRegistration, auth, {
    submissionId: `s-${groupName}`, groupName, contact: {email: 'asha@example.com'},
    people: [
      {name: names[0], birthDate: '1980-03-01'},
      {name: names[1], birthDate: '1982-05-09'},
      {name: names[2], birthDate: '2016-05-09'},
    ],
  });
}
const all = async (path: string) => (await db().collection(path).get()).docs.map((d) => ({id: d.id, ...d.data()} as any));
const person = async (name: string) => (await all(`events/${E}/participants`)).find((p) => p.name === name)!;
const invite = (data: object, auth: object = asha) => call(inviteGroupAdult, auth, data);
const accept = (inviteId: string, auth: object = meeraByEmail) => call(acceptGroupInvite, auth, {inviteId});
const changes = async () => {
  const reg = (await all(`events/${E}/registrations`)).find((r) => r.contactUid === 'asha' || r.contactUid === 'meera')!;
  return (await all(`events/${E}/registrations/${reg.id}/changes`)).map((c) => c.action);
};

beforeEach(() => clearFirestoreEmulator());
afterEach(() => {
  clock.now = () => Date.now();
});
afterAll(() => ftest.cleanup());

describe('inviting another adult (Req 43, 45)', () => {
  test('by email: the invite is emailed (N-02) with a link that works for 14 days', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const sent = await invite({participantId: meera.id, email: 'Meera@Example.com'});
    expect(sent).toEqual({inviteId: expect.any(String), link: expect.stringContaining(
      `/e/${SLUG}/registration?invite=${sent.inviteId}`), expiresAt: expect.any(Number), method: 'email'});
    expect(sent.expiresAt - Date.now()).toBeGreaterThan(14 * DAY - 60_000);
    const [stored] = await all(`events/${E}/groupInvites`);
    expect(stored).toEqual(expect.objectContaining({
      participantId: meera.id, method: 'email', email: 'meera@example.com', status: 'pending', invitedBy: 'asha',
    }));
    const [mail] = (await all('mailOutbox')).filter((m) => m.template === 'groupInvite');
    expect(mail).toEqual(expect.objectContaining({to: 'meera@example.com', eventId: E}));
    expect(mail.data).toEqual(expect.objectContaining({
      name: 'Meera Patel', inviterName: 'Asha Patel', groupName: 'Patels', link: sent.link,
    }));
    expect(await changes()).toContain('adultInvited');
  });

  test('by phone: nothing is sent; the link comes back to share', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const sent = await invite({participantId: meera.id, phone: '(312) 555-0100'});
    expect(sent.method).toBe('phone');
    const [stored] = await all(`events/${E}/groupInvites`);
    expect(stored).toEqual(expect.objectContaining({method: 'phone', phone: '+13125550100'}));
    expect((await all('mailOutbox')).filter((m) => m.template === 'groupInvite')).toHaveLength(0);
  });

  test('only adults in the caller\'s own registration, never children or someone linked', async () => {
    await seed();
    await register();
    const dev = await person('Dev Patel');
    const me = await person('Asha Patel');
    await expect(invite({participantId: dev.id, email: 'dev@example.com'}))
      .rejects.toEqual(rejected('failed-precondition', 'notAdult'));
    await expect(invite({participantId: me.id, email: 'x@example.com'}))
      .rejects.toEqual(rejected('failed-precondition', 'alreadyLinked'));
    await expect(invite({participantId: (await person('Meera Patel')).id, email: 'not an email'}))
      .rejects.toEqual(rejected('invalid-argument', 'invalidEmail'));
    // Someone with no registration here can't invite anyone.
    await expect(invite({participantId: dev.id, email: 'x@example.com'}, {uid: 'stranger', token: {}}))
      .rejects.toEqual(rejected('not-found', 'notRegistered'));
  });

  test('sending again replaces the earlier invite, whose link stops working', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const first = await invite({participantId: meera.id, email: 'meera@example.com'});
    const second = await invite({participantId: meera.id, email: 'meera@example.com'});
    await expect(accept(first.inviteId)).rejects.toEqual(rejected('failed-precondition', 'inviteUsed'));
    await accept(second.inviteId);
  });
});

describe('accepting (Req 43-45)', () => {
  test('only the email or phone it was sent to, and only within 14 days', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, email: 'meera@example.com'});
    await expect(accept(inviteId, {uid: 'other', token: {email: 'other@example.com', email_verified: true}}))
      .rejects.toEqual(rejected('permission-denied', 'inviteWrongAccount'));
    await expect(accept(inviteId, {uid: 'meera', token: {email: 'meera@example.com', email_verified: false}}))
      .rejects.toEqual(rejected('permission-denied', 'inviteWrongAccount'));
    await expect(accept('nope')).rejects.toEqual(rejected('not-found', 'inviteNotFound'));
    clock.now = () => Date.now() + 15 * DAY;
    await expect(accept(inviteId)).rejects.toEqual(rejected('failed-precondition', 'inviteExpired'));
  });

  test('L-05: the invitee becomes a linked adult of that group only, and a member', async () => {
    await seed();
    await register();
    await register({uid: 'ravi', token: {}}, 'Shahs', ['Ravi Shah', 'Gita Shah', 'Neel Shah']);
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, email: 'meera@example.com'});
    expect(await accept(inviteId)).toEqual({groupName: 'Patels'});
    // Opening the link again is harmless.
    expect(await accept(inviteId)).toEqual({groupName: 'Patels'});

    const linked = await person('Meera Patel');
    expect(linked.uid).toBe('meera');
    const groups = await all(`events/${E}/groups`);
    const patels = groups.find((g) => g.name === 'Patels');
    const shahs = groups.find((g) => g.name === 'Shahs');
    expect(patels.adultUids).toEqual(expect.arrayContaining(['asha', 'meera']));
    expect(shahs.adultUids).not.toContain('meera');
    const member = (await db().doc(`events/${E}/members/meera`).get()).data()!;
    expect(member).toEqual(expect.objectContaining({
      roleIds: ['participant'], groupIds: [patels.id], participantId: linked.id,
    }));
    expect(member.permissions).toContain('group.editOwn');
    expect((await db().doc(`events/${E}/participants/${linked.id}/private/details`).get()).data()!.email)
      .toBe('meera@example.com');
    expect(await changes()).toEqual(expect.arrayContaining(['adultLinked']));
    expect((await all(`events/${E}/groupInvites`))[0].status).toBe('accepted');

    // They see and change their group's registration like the contact.
    const view = await call(getMyRegistration, meeraByEmail, {});
    expect(view.registration).toEqual(expect.objectContaining({
      groupName: 'Patels', isContact: false,
      adults: expect.arrayContaining([
        {uid: 'asha', name: 'Asha Patel', contact: true, you: false},
        {uid: 'meera', name: 'Meera Patel', contact: false, you: true},
      ]),
    }));
  });

  test('a phone invite is accepted by signing in with that number', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, phone: '312-555-0100'});
    await expect(accept(inviteId, meeraByEmail)).rejects.toEqual(rejected('permission-denied', 'inviteWrongAccount'));
    await accept(inviteId, meeraByPhone);
    expect((await person('Meera Patel')).uid).toBe('meera');
  });

  test('for a registration still pending, they are linked and see it, and join when it is approved', async () => {
    await seed({review: true});
    await register();
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, email: 'meera@example.com'});
    await accept(inviteId);
    expect((await db().doc(`events/${E}/members/meera`).get()).exists).toBe(false);
    const view = await call(getMyRegistration, meeraByEmail, {});
    expect(view.registration.status).toBe('pending');
  });

  test('a linked adult edits the registration (Req 44)', async () => {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, email: 'meera@example.com'});
    await accept(inviteId);
    const view = await call(getMyRegistration, meeraByEmail, {});
    const people = view.registration.people.map((p: any) => ({
      id: p.id, name: p.name === 'Dev Patel' ? 'Devraj Patel' : p.name,
      birthDate: {['Asha Patel']: '1980-03-01', ['Meera Patel']: '1982-05-09', ['Dev Patel']: '2016-05-09'}[p.name as string],
    }));
    await call(updateRegistration, meeraByEmail, {contact: {email: 'asha@example.com'}, people});
    expect((await all(`events/${E}/participants`)).map((p) => p.name)).toContain('Devraj Patel');
  });
});

describe('the contact manages linked adults (Req 46)', () => {
  async function linked() {
    await seed();
    await register();
    const meera = await person('Meera Patel');
    const {inviteId} = await invite({participantId: meera.id, email: 'meera@example.com'});
    await accept(inviteId);
  }

  test('only the contact removes a linked adult, who then loses the group', async () => {
    await linked();
    await expect(call(removeGroupAdult, meeraByEmail, {uid: 'asha'}))
      .rejects.toEqual(rejected('permission-denied', 'notContact'));
    await expect(call(removeGroupAdult, asha, {uid: 'asha'})).rejects.toEqual(rejected('failed-precondition', 'isContact'));
    await call(removeGroupAdult, asha, {uid: 'meera'});
    const [patels] = await all(`events/${E}/groups`);
    expect(patels.adultUids).toEqual(['asha']);
    const meera = await person('Meera Patel');
    expect(meera.uid).toBeUndefined();
    expect(meera.registrationStatus).toBe('submitted');
    expect((await db().doc(`events/${E}/members/meera`).get()).exists).toBe(false);
    expect((await call(getMyRegistration, meeraByEmail, {})).registration).toBeNull();
    expect(await changes()).toContain('adultRemoved');
    // She can be invited again.
    expect((await call(getMyRegistration, asha, {})).registration.people
      .find((p: any) => p.name === 'Meera Patel').invitable).toBe(true);
  });

  test('the contact hands the role to a linked adult; there is always exactly one', async () => {
    await linked();
    await expect(call(handOverContact, asha, {uid: 'stranger'})).rejects.toEqual(rejected('not-found', 'notLinked'));
    await call(handOverContact, asha, {uid: 'meera'});
    const [reg] = await all(`events/${E}/registrations`);
    expect(reg.contactUid).toBe('meera');
    expect(await changes()).toContain('contactChanged');
    // The old contact stays linked but no longer manages adults.
    await expect(call(removeGroupAdult, asha, {uid: 'meera'})).rejects.toEqual(rejected('permission-denied', 'notContact'));
    const view = await call(getMyRegistration, asha, {});
    expect(view.registration.isContact).toBe(false);
    expect(view.registration.adults.filter((a: any) => a.contact)).toEqual([
      {uid: 'meera', name: 'Meera Patel', contact: true, you: false},
    ]);
    await call(removeGroupAdult, {uid: 'meera', token: {}}, {uid: 'asha'});
  });
});
