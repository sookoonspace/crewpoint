/**
 * Spec #233 Req 13b, 50, 52 (#253): getting personal links to guests. The
 * committee makes links for every invited group at once, emails the
 * invitation to one group or to every group not yet sent one, reminds
 * parties that haven't answered, and sees each link as Not sent, Sent,
 * Opened or Answered. Nothing is sent by SMS.
 */
import {Timestamp} from 'firebase-admin/firestore';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {deliveryState} from '../../src/registration/rsvp';
import {renderEmail} from '../../src/mail/render';

/* eslint-disable @typescript-eslint/no-var-requires */
const ftest = require('firebase-functions-test')();
getAdminApp();
const {getRsvp, saveRsvp} = require('../../src/registration/rsvpLinks');
const {createRsvpLinks, listRsvpLinks, sendRsvpInvitations, remindRsvp, eventDateText} =
  require('../../src/registration/rsvpDelivery');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'wedding-id';
const db = () => getAdminDb();
const ROLES: Record<string, string[]> = {owner: ['owner'], helper: ['participant']};

async function seed(over: object = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Asha & Ravi', status: 'published', creatorId: 'owner', adminIds: ['owner'],
    memberIds: Object.keys(ROLES), timeZone: 'America/Chicago',
    startDate: Timestamp.fromMillis(Date.UTC(2027, 1, 13)), dateOnly: true,
    settings: {registration: {mode: 'invited', deadline: Date.UTC(2027, 0, 31, 23)}},
    ...over,
  });
  for (const [uid, roleIds] of Object.entries(ROLES)) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds, permissions: computePermissions(roleIds, {})});
  }
  // Shah: two adults sharing one email, a child with none. Patel: a phone only.
  // Mehta: no people, so no link. Joshi: signed up through the form.
  const groups = {shah: 'Shah', patel: 'Patel', mehta: 'Mehta', joshi: 'Joshi'};
  for (const [id, name] of Object.entries(groups)) {
    await db().doc(`events/${E}/groups/${id}`).set({name, sortName: name.toLowerCase()});
  }
  const people: Array<[string, string, string, object]> = [
    ['anil', 'Anil Shah', 'shah', {email: 'Shah.Family@Example.com'}],
    ['mira', 'Mira Shah', 'shah', {email: 'shah.family@example.com'}],
    ['kid', 'Kavi Shah', 'shah', {}],
    ['raj', 'Raj Patel', 'patel', {phone: '+13125550100'}],
    ['jay', 'Jay Joshi', 'joshi', {email: 'jay@example.com'}],
  ];
  for (const [id, name, groupId, details] of people) {
    await db().doc(`events/${E}/participants/${id}`).set({
      name, sortName: name.toLowerCase(), groupId, isChild: id === 'kid', status: 'active', fields: {},
      createdAt: Timestamp.fromMillis(Date.UTC(2026, 0, 1)),
    });
    await db().doc(`events/${E}/participants/${id}/private/details`).set(details);
  }
  await db().doc(`events/${E}/registrations/r-joshi`).set({groupId: 'joshi', kind: 'form', status: 'submitted'});
  await db().doc(`events/${E}/groups/joshi`).update({registrationId: 'r-joshi'});
}

const call = (fn: unknown, data: object = {}, uid = 'owner') =>
  ftest.wrap(fn)({auth: {uid}, data: {eventId: E, ...data}});
const list = async (uid = 'owner') => call(listRsvpLinks, {}, uid);
const outbox = async () => (await db().collection('mailOutbox').get()).docs.map((d) => d.data());
const rowOf = async (groupId: string) =>
  (await list()).groups.find((g: {groupId: string}) => g.groupId === groupId);

beforeEach(() => clearFirestoreEmulator());
afterAll(() => ftest.cleanup());

describe('deliveryState', () => {
  test('answered beats opened beats sent beats not sent', () => {
    expect(deliveryState({})).toBe('notSent');
    expect(deliveryState({sentAt: 1})).toBe('sent');
    expect(deliveryState({sentAt: 1, openedAt: 2})).toBe('opened');
    expect(deliveryState({openedAt: 2})).toBe('opened');
    expect(deliveryState({sentAt: 1, openedAt: 2, answeredAt: 3})).toBe('answered');
  });
});

describe('createRsvpLinks', () => {
  test('makes a link for every invited group with people, keeps existing ones, and skips form sign-ups', async () => {
    await seed();
    expect(await call(createRsvpLinks)).toEqual({created: 2, kept: 0});
    const before = await list();
    expect(before.groups.map((g: {groupId: string}) => g.groupId)).toEqual(['patel', 'shah']);
    expect(before.withoutLink).toBe(0);
    // Again: nothing new, the same links.
    expect(await call(createRsvpLinks)).toEqual({created: 0, kept: 2});
    expect((await list()).groups.map((g: {link: string}) => g.link))
      .toEqual(before.groups.map((g: {link: string}) => g.link));
    expect((await db().doc(`events/${E}/participants/anil`).get()).data()!.rsvp).toBe('notAnswered');
  });

  test('needs registrations.manage', async () => {
    await seed();
    await expect(call(createRsvpLinks, {}, 'helper'))
      .rejects.toEqual(expect.objectContaining({code: 'permission-denied'}));
    await expect(list('helper')).rejects.toEqual(expect.objectContaining({code: 'permission-denied'}));
  });
});

describe('listRsvpLinks', () => {
  test('gives each group its contact; emails and phones only with participants.readPrivate', async () => {
    await seed();
    await call(createRsvpLinks);
    const shah = await rowOf('shah');
    expect(shah).toEqual(expect.objectContaining({
      groupName: 'Shah', state: 'notSent', contactName: 'Anil Shah', hasEmail: true,
      email: 'shah.family@example.com', phone: null,
    }));
    expect(shah.link).toMatch(/\/r\/[A-Za-z0-9_-]{22}$/);
    expect(await rowOf('patel')).toEqual(expect.objectContaining({
      contactName: 'Raj Patel', hasEmail: false, email: null, phone: '+13125550100',
    }));
    // An admin without private details sees only whether there is an email.
    await db().doc(`events/${E}/members/owner`).update({permissions: ['registrations.manage']});
    expect(await rowOf('shah')).toEqual(expect.objectContaining({hasEmail: true, email: null, phone: null}));
  });

  test('counts invitable groups still without a link', async () => {
    await seed();
    expect((await list()).withoutLink).toBe(2);
  });
});

describe('sendRsvpInvitations', () => {
  test('emails every group with an email not yet sent one, once per address, and marks it Sent', async () => {
    await seed();
    await call(createRsvpLinks);
    expect(await call(sendRsvpInvitations)).toEqual({sent: 1, noEmail: 1});
    const mail = await outbox();
    expect(mail).toHaveLength(1);
    expect(mail[0]).toEqual(expect.objectContaining({
      to: 'shah.family@example.com', template: 'rsvpInvitation', language: 'en', eventId: E,
    }));
    const shah = await rowOf('shah');
    expect(mail[0].data).toEqual({
      eventTitle: 'Asha & Ravi', date: 'Saturday, February 13, 2027',
      closes: expect.stringMatching(/^by Sun, Jan 31, 5:00\sPM CST$/), link: shah.link,
    });
    expect(shah.state).toBe('sent');
    expect(shah.sentAt).toEqual(expect.any(Number));
    // Sending to everyone again skips the groups already sent one.
    expect(await call(sendRsvpInvitations)).toEqual({sent: 0, noEmail: 1});
    expect(await outbox()).toHaveLength(1);
  });

  test('sends to one group again on request, and refuses one with no link or no email', async () => {
    await seed();
    await call(createRsvpLinks);
    await call(sendRsvpInvitations, {groupId: 'shah'});
    await call(sendRsvpInvitations, {groupId: 'shah'});
    expect(await outbox()).toHaveLength(2);
    await expect(call(sendRsvpInvitations, {groupId: 'patel'}))
      .rejects.toEqual(expect.objectContaining({details: {reason: 'noEmail'}}));
    await expect(call(sendRsvpInvitations, {groupId: 'mehta'}))
      .rejects.toEqual(expect.objectContaining({details: {reason: 'noLink'}}));
  });

  test('goes in Gujarati for an event whose first language is Gujarati', async () => {
    await seed({languages: ['gu', 'en']});
    await call(createRsvpLinks);
    await call(sendRsvpInvitations, {groupId: 'shah'});
    const [mail] = await outbox();
    expect(mail.language).toBe('gu');
    expect(mail.data.closes).toMatch(/સુધીમાં$/);
  });
});

describe('delivery states', () => {
  test('a guest opening the link makes it Opened, and answering makes it Answered', async () => {
    await seed();
    await call(createRsvpLinks);
    const {link} = await rowOf('shah');
    const token = link.split('/r/')[1];
    await ftest.wrap(getRsvp)({data: {token}, rawRequest: {headers: {'x-forwarded-for': '10.9.0.1'}}});
    expect((await rowOf('shah')).state).toBe('opened');
    await ftest.wrap(saveRsvp)({data: {token, answers: {anil: 'no', mira: 'no', kid: 'no'}}, rawRequest: {headers: {}}});
    expect((await rowOf('shah')).state).toBe('answered');
  });
});

describe('remindRsvp', () => {
  test('WE-02: emails only parties that have not answered', async () => {
    await seed();
    await db().doc(`events/${E}/groups/mehta`).delete();
    await db().doc(`events/${E}/groups/desai`).set({name: 'Desai', sortName: 'desai'});
    await db().doc(`events/${E}/participants/nina`).set({
      name: 'Nina Desai', sortName: 'nina desai', groupId: 'desai', isChild: false, status: 'active', fields: {},
    });
    await db().doc(`events/${E}/participants/nina/private/details`).set({email: 'nina@example.com'});
    await call(createRsvpLinks);
    const token = (await rowOf('desai')).link.split('/r/')[1];
    await ftest.wrap(saveRsvp)({data: {token, answers: {nina: 'yes'}}, rawRequest: {headers: {}}});

    expect(await call(remindRsvp)).toEqual({sent: 1, noEmail: 1});
    const mail = await outbox();
    expect(mail.map((m) => [m.to, m.template])).toEqual([['shah.family@example.com', 'rsvpReminder']]);
    // A reminder also counts as sent.
    expect((await rowOf('shah')).state).toBe('sent');
  });
});

describe('the emails', () => {
  test('carry the event, its date and a button to the link, in English and Gujarati', () => {
    const data = {
      eventTitle: 'Asha & Ravi', date: 'Saturday, February 13, 2027', closes: 'by Sun, Jan 31',
      link: 'https://crewpoint-dev.web.app/r/Tok3nTok3nTok3nTok3n12',
    };
    for (const template of ['rsvpInvitation', 'rsvpReminder']) {
      for (const language of ['en', 'gu']) {
        const email = renderEmail({template, language, data});
        expect(email.subject).toContain('Asha & Ravi');
        expect(email.text).toContain(data.link);
        expect(email.text).toContain(data.date);
        expect(email.html).toMatch(new RegExp(`<a href="${data.link}"[^>]*>[^<]+</a>`));
        expect(email.text).not.toMatch(/\{\{/);
      }
    }
  });

  test('dates follow the event: a calendar date, or to be announced', () => {
    expect(eventDateText({startDate: Timestamp.fromMillis(Date.UTC(2027, 1, 13)), dateOnly: true}, 'en'))
      .toBe('Saturday, February 13, 2027');
    expect(eventDateText({}, 'en')).toBe('To be announced');
    expect(eventDateText({}, 'gu')).toBe('હવે જાહેર થશે');
  });
});
