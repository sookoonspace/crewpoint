/**
 * #254 (Spec #233 Req 58): the event's name and description in Gujarati,
 * `translations: {gu: {title, description}}`. Organizers with event.manage
 * save it; rules allow only that shape. Views and emails show it to people
 * using Gujarati, and English where it is missing.
 */
import {readFileSync} from 'fs';
import {resolve} from 'path';
import {RulesTestEnvironment, assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {doc, setDoc, updateDoc} from 'firebase/firestore';
import {computePermissions} from '../../src/events/permissions';
import {eventGujarati, eventTitleIn} from '../../src/events/eventText';
import {getAdminApp} from '../setup';

getAdminApp();
/* eslint-disable @typescript-eslint/no-var-requires */
const {withEventTitle} = require('../../src/mail/send');
const {publicEventView} = require('../../src/registration/publicEvent');
const {registrationOf} = require('../../src/registration/registrationSettings');
/* eslint-enable @typescript-eslint/no-var-requires */

describe('eventGujarati', () => {
  test('gives only the Gujarati that is there', () => {
    expect(eventGujarati({title: 'Reunion'})).toBeNull();
    expect(eventGujarati({translations: {gu: {title: ' ', description: ''}}})).toBeNull();
    expect(eventGujarati({translations: {gu: {title: 'મેળાવડો', description: ' '}}})).toEqual({title: 'મેળાવડો'});
    expect(eventGujarati({translations: {gu: {title: 'મેળાવડો', description: 'વિગતો'}}}))
      .toEqual({title: 'મેળાવડો', description: 'વિગતો'});
  });

  test('the title in a language falls back to English', () => {
    const event = {title: 'Reunion', translations: {gu: {title: 'મેળાવડો'}}};
    expect(eventTitleIn(event, 'gu')).toBe('મેળાવડો');
    expect(eventTitleIn(event, 'en')).toBe('Reunion');
    expect(eventTitleIn({title: 'Reunion'}, 'gu')).toBe('Reunion');
  });

  test('the public view carries it', () => {
    const event = {title: 'Reunion', status: 'published', translations: {gu: {description: 'વિગતો'}}};
    const view = publicEventView({event, registration: {...registrationOf(event), slug: 'r'}, placesUsed: 0, now: 0});
    expect(view).toMatchObject({title: 'Reunion', gu: {description: 'વિગતો'}});
  });
});

describe('emails', () => {
  const event = {title: 'Reunion', translations: {gu: {title: 'મેળાવડો'}}};

  test('name the event in Gujarati for a Gujarati recipient', () => {
    expect(withEventTitle({eventTitle: 'Reunion', link: 'x'}, event, 'gu'))
      .toEqual({eventTitle: 'મેળાવડો', link: 'x'});
  });

  test('stay as queued in English, without a Gujarati name, or without the event', () => {
    const data = {eventTitle: 'Reunion'};
    expect(withEventTitle(data, event, 'en')).toBe(data);
    expect(withEventTitle(data, {title: 'Reunion'}, 'gu')).toEqual(data);
    expect(withEventTitle(data, undefined, 'gu')).toBe(data);
    expect(withEventTitle({link: 'x'}, event, 'gu')).toEqual({link: 'x'});
  });
});

describe('rules', () => {
  let env: RulesTestEnvironment;
  const E = 'events/conv';

  beforeAll(async () => {
    env = await initializeTestEnvironment({
      projectId: 'demo-crewpoint',
      firestore: {
        rules: readFileSync(resolve(__dirname, '../../../firestore.rules'), 'utf8'),
        host: 'localhost', port: 8080,
      },
    });
  });
  afterAll(() => env.cleanup());

  beforeEach(async () => {
    await env.clearFirestore();
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, E), {
        title: 'Reunion', status: 'published', creatorId: 'owner',
        memberIds: ['owner', 'plain'], adminIds: ['owner'],
      });
      for (const [uid, role] of [['owner', 'owner'], ['plain', 'participant']]) {
        await setDoc(doc(db, `${E}/members/${uid}`), {uid, roleIds: [role], permissions: computePermissions([role], {})});
      }
    });
  });

  const save = (uid: string, translations: unknown) =>
    updateDoc(doc(env.authenticatedContext(uid).firestore(), E), {translations});

  test('an organizer saves the name and description in Gujarati, or clears them', async () => {
    await assertSucceeds(save('owner', {gu: {title: 'મેળાવડો', description: 'વિગતો'}}));
    await assertSucceeds(save('owner', {gu: {title: 'મેળાવડો'}}));
    await assertSucceeds(save('owner', {gu: {}}));
    await assertSucceeds(save('owner', null));
  });

  test('someone without event.manage cannot', async () => {
    await assertFails(save('plain', {gu: {title: 'મેળાવડો'}}));
  });

  test('only that shape is allowed', async () => {
    await assertFails(save('owner', {fr: {title: 'Réunion'}}));
    await assertFails(save('owner', {gu: {title: 'મેળાવડો', venue: 'x'}}));
    await assertFails(save('owner', {gu: {title: 5}}));
    await assertFails(save('owner', {gu: {title: 'x'.repeat(201)}}));
    await assertFails(save('owner', {gu: {description: 'x'.repeat(5001)}}));
    await assertFails(save('owner', 'મેળાવડો'));
  });
});
