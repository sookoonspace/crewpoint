/**
 * Stage 2A Gujarati on the server (#254). Test names start with the
 * scenario ID from docs/testing/CREWPOINT_CONVENTION_TEST_v4.md.
 */
import {getAdminApp} from '../test/setup';
import {renderEmail} from '../src/mail/render';

getAdminApp();
/* eslint-disable @typescript-eslint/no-var-requires */
const {withEventTitle} = require('../src/mail/send');
const {publicEventView} = require('../src/registration/publicEvent');
const {registrationOf} = require('../src/registration/registrationSettings');
/* eslint-enable @typescript-eslint/no-var-requires */

const event = {
  title: 'Derod Gaam Convention 2027',
  description: 'Three days together in Chicago.',
  translations: {gu: {title: 'દેરોદ ગામ સંમેલન 2027', description: 'શિકાગોમાં ત્રણ દિવસ સાથે.'}},
  status: 'published',
  labels: {group: {one: 'Family', other: 'Families', gu: {one: 'પરિવાર', other: 'પરિવારો'}}},
};

test('A-03 the event page carries the event name and description in English and Gujarati, spelled દેરોદ', () => {
  const view = publicEventView({
    event, registration: {...registrationOf(event), slug: 'derod-2027'}, placesUsed: 0, now: 0,
  });
  expect(view).toMatchObject({
    title: 'Derod Gaam Convention 2027',
    description: 'Three days together in Chicago.',
    gu: {title: 'દેરોદ ગામ સંમેલન 2027', description: 'શિકાગોમાં ત્રણ દિવસ સાથે.'},
  });
  expect(JSON.stringify(view)).not.toContain('ડેરોડ');
});

test('U-03 a Gujarati email renders the event\'s Gujarati name (દેરોદ) as UTF-8, in subject, text and HTML', () => {
  const email = renderEmail({
    template: 'registrationConfirmation',
    language: 'gu',
    data: withEventTitle(
      {eventTitle: event.title, people: '• સવિતા મિસ્ત્રી', link: 'https://example.com/e/derod-2027/registration'},
      event, 'gu'),
    labels: event.labels,
  });
  expect(email.subject).toBe('દેરોદ ગામ સંમેલન 2027 માટે તમારી નોંધણી થઈ ગઈ છે');
  expect(email.text).toContain('દેરોદ ગામ સંમેલન 2027 માટે તમારા પરિવાર');
  expect(email.text).toContain('• સવિતા મિસ્ત્રી');
  expect(email.html).toContain('<html lang="gu"><head><meta charset="utf-8">');
  expect(email.html).toContain('દેરોદ ગામ સંમેલન 2027');
  expect(email.html + email.text + email.subject).not.toContain('ડેરોડ');
  expect(email.text).not.toContain('Derod Gaam');
});
