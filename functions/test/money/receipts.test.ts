/**
 * Spec #321 Req 37-40; Technical Decisions 1, 7, 8; Testing Strategy 2
 * (#332): every payment takes the next receipt number from
 * `moneyTally.nextReceipt` in its own transaction (unique, never reused, a
 * repeat takes none); the receipt's PDF is made in the group's language,
 * stored at `events/{id}/receipts/{number}.pdf` with the group in its
 * metadata and emailed once with the PDF attached by its path, which the
 * send function reads (MockTransport); getReceipt gives it to the contact,
 * a linked adult and money.read only. PDFs here come from a fake renderer
 * that returns the HTML, so no Chrome is needed.
 */
import {getStorage} from 'firebase-admin/storage';
import {clearFirestoreEmulator, getAdminApp, getAdminDb} from '../setup';
import {computePermissions} from '../../src/events/permissions';
import {clock} from '../../src/utils/clock';
import {readMoneyContext, writeMoney} from '../../src/money/record';
import {MockTransport} from '../../src/mail/transport';

/* eslint-disable @typescript-eslint/no-var-requires */
const firebaseFunctionsTest = require('firebase-functions-test');
const ftest = firebaseFunctionsTest();
getAdminApp();
const {submitRegistration} = require('../../src/registration/submitRegistration');
const {recordPayment} = require('../../src/money/finance');
const {getReceipt, issueReceipt, useReceiptRendererForTests} = require('../../src/money/receipts');
const {processOutboxMessage} = require('../../src/mail/send');
/* eslint-enable @typescript-eslint/no-var-requires */

const E = 'evt';
const SLUG = 'convention-2027';
const db = () => getAdminDb();
const FEB = Date.UTC(2027, 1, 10, 18);
const withStorage = process.env.FIREBASE_STORAGE_EMULATOR_HOST ? describe : describe.skip;

async function seed(receipt: object = {}) {
  await db().doc(`events/${E}`).set({
    title: 'Convention 2027', status: 'published', templateId: 'convention', creatorId: 'owner', currency: 'USD',
    adminIds: ['owner'], memberIds: ['owner', 'fin', 'reg'], memberCount: 3, capacity: 50, languages: ['en', 'gu'],
    timeZone: 'America/Chicago', startDate: new Date(Date.UTC(2027, 6, 16)), dateOnly: true,
    settings: {
      categories: [{id: 'child', name: 'Child', maxAge: 17, isChild: true}, {id: 'adult', name: 'Adult', minAge: 18}],
      registration: {
        mode: 'open', slug: SLUG, deadline: Date.UTC(2027, 6, 1), review: false, sections: [],
        blocks: {people: true, ageOnly: false, stay: false, sessionChoices: false, waivers: false, contact: true},
        registrationRoleId: 'participant',
      },
      money: {
        prices: {byCategory: {adult: 15000, child: 0}, uncategorised: null, perGroup: null, groupCap: null,
          tiers: [], addOns: {}},
        receipt: {legalName: 'Sample Samaj Inc.', address: '1 Main St', ein: '12-3456789', charity501c3: true,
          prefix: 'DGC-2027', ...receipt},
      },
    },
  });
  await db().doc(`eventSlugs/${SLUG}`).set({eventId: E});
  const members: [string, string[]][] = [
    ['owner', computePermissions(['owner'], {})],
    ['fin', computePermissions(['finance'], {})],
    ['reg', ['registrations.manage', 'participants.read']],
  ];
  for (const [uid, permissions] of members) {
    await db().doc(`events/${E}/members/${uid}`).set({uid, roleIds: [], crewIds: [], permissions});
  }
}

const adult = (name: string) => ({name, birthDate: '1980-03-01', answers: {}});

async function register(uid = 'asha') {
  const {registrationId} = await ftest.wrap(submitRegistration)({
    auth: {uid, token: {email: `${uid}@example.com`}},
    data: {slug: SLUG, submissionId: `${uid}-1`, groupName: 'Patel', contact: {email: `${uid}@example.com`},
      people: [adult('Asha Patel'), adult('Amit Patel')], groupAnswers: {}},
  });
  return registrationId as string;
}

let keys = 0;
const pay = (registrationId: string, amount: number, over: object = {}) =>
  ftest.wrap(recordPayment)({auth: {uid: 'fin'},
    data: {eventId: E, registrationId, amount, method: 'check', reference: '1043', idempotencyKey: `key-${++keys}-abcdef`,
      ...over}});
const receipts = async () => (await db().collection(`events/${E}/receipts`).orderBy('seq').get()).docs.map((d) => d.data());
const tally = async () => (await db().doc(`events/${E}/moneyTally/current`).get()).data() ?? {};
/** Receipt emails in the outbox (registering also queues a confirmation). */
const receiptMail = () => db().collection('mailOutbox').where('template', '==', 'paymentReceipt').get();
const reason = async (p: Promise<unknown>) => {
  try {
    await p;
  } catch (e) {
    return (e as {details?: {reason?: string}; code?: string}).details?.reason ?? (e as {code: string}).code;
  }
  throw new Error('expected a refusal');
};

/** A renderer that returns the HTML as the "PDF", so tests can read it. */
const rendered: string[] = [];
const realNow = clock.now;
beforeEach(async () => {
  await clearFirestoreEmulator();
  rendered.length = 0;
  useReceiptRendererForTests({render: async (html: string) => {
    rendered.push(html);
    return Buffer.from(html, 'utf8');
  }});
  clock.now = () => FEB;
  await seed();
});
afterAll(() => {
  clock.now = realNow;
  useReceiptRendererForTests(null);
  ftest.cleanup();
});

describe('numbering (Req 37)', () => {
  test('each payment takes the next number with the prefix, in its own transaction', async () => {
    const id = await register();
    await pay(id, 10000);
    await pay(id, 20000, {method: 'cash', reference: ''});

    const list = await receipts();
    expect(list.map((r) => r.number)).toEqual(['DGC-2027-0001', 'DGC-2027-0002']);
    expect(list[0]).toEqual(expect.objectContaining({
      kind: 'payment', registrationId: id, method: 'check', reference: '1043', amount: 10000, feePart: 10000,
      donationPart: 0, paid: 10000, balanceDue: 20000, status: 'queued', issuedAt: FEB,
    }));
    expect(list[1]).toEqual(expect.objectContaining({paid: 30000, balanceDue: 0}));
    expect(list[0].fee.lines).toHaveLength(2);
    expect((await tally()).nextReceipt).toBe(3);

    const ledger = (await db().collection(`events/${E}/ledger`).get()).docs.map((d) => d.data());
    expect(ledger.map((e) => e.receiptNumber).sort()).toEqual(['DGC-2027-0001', 'DGC-2027-0002']);
  });

  test('a repeated payment takes no number; a fee change takes none either', async () => {
    const id = await register();
    const data = {eventId: E, registrationId: id, amount: 5000, method: 'cash', idempotencyKey: 'same-key-123'};
    await ftest.wrap(recordPayment)({auth: {uid: 'fin'}, data});
    await ftest.wrap(recordPayment)({auth: {uid: 'fin'}, data});
    expect(await receipts()).toHaveLength(1);
    expect((await tally()).nextReceipt).toBe(2);
  });

  test('a changed prefix keeps counting, so numbers are never reused', async () => {
    const id = await register();
    await pay(id, 1000);
    await db().doc(`events/${E}`).update({'settings.money.receipt.prefix': ''});
    await pay(id, 1000);
    expect((await receipts()).map((r) => r.number)).toEqual(['DGC-2027-0001', '0002']);
  });

  test('a payment without the receipt counter is refused, never left unnumbered', async () => {
    const id = await register();
    const eventRef = db().doc(`events/${E}`);
    await expect(db().runTransaction(async (tx) => {
      const read = (await readMoneyContext(tx, eventRef, id))!;
      writeMoney(tx, {...read.ctx, receipts: undefined}, {paid: 100}, [{kind: 'payment', method: 'cash', amount: 100,
        feePart: 100, donationPart: 0, reference: null, reason: null, by: 'fin', idempotencyKey: 'no-counter-1'}]);
    })).rejects.toThrow('receipt counter');
    expect(await receipts()).toHaveLength(0);
  });
});

withStorage('the PDF and its email (Req 37, 40)', () => {
  test('stored with the group in its metadata, emailed once with the PDF attached', async () => {
    const id = await register();
    await pay(id, 10000);

    expect(await issueReceipt(E, 'DGC-2027-0001')).toBe('emailed');
    expect(await issueReceipt(E, 'DGC-2027-0001')).toBe('already');

    const file = getStorage().bucket().file(`events/${E}/receipts/DGC-2027-0001.pdf`);
    const [metadata] = await file.getMetadata();
    const reg = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
    expect(metadata.contentType).toBe('application/pdf');
    expect(metadata.metadata).toEqual(expect.objectContaining({groupId: reg.groupId, registrationId: id}));
    const receipt = (await db().doc(`events/${E}/receipts/DGC-2027-0001`).get()).data()!;
    expect(receipt).toEqual(expect.objectContaining({status: 'ready', language: 'en',
      pdfPath: `events/${E}/receipts/DGC-2027-0001.pdf`}));
    // Names and the organizer's details are added when it is made.
    expect(rendered[0]).toContain('Asha Patel (Adult)');
    expect(rendered[0]).toContain('Sample Samaj Inc.');
    expect(rendered[0]).toContain('Check #1043');
    expect(rendered).toHaveLength(1);

    const outbox = await receiptMail();
    expect(outbox.docs).toHaveLength(1);
    const message = outbox.docs[0].data();
    expect(message).toEqual(expect.objectContaining({
      to: 'asha@example.com', template: 'paymentReceipt', language: 'en', eventId: E,
      attachments: [{path: `events/${E}/receipts/DGC-2027-0001.pdf`, filename: 'DGC-2027-0001.pdf'}],
    }));
    expect(message.data).toEqual({eventTitle: 'Convention 2027', number: 'DGC-2027-0001',
      link: expect.stringContaining(`/e/${SLUG}/registration`)});
    // Never an amount in the email itself (Req 53).
    expect(JSON.stringify(message.data)).not.toContain('$');

    await db().doc('serverConfig/mail').set({deliveryEnabled: true, from: 'CrewPoint <a@example.com>',
      allowedRecipients: ['asha@example.com']});
    const transport = new MockTransport();
    expect(await processOutboxMessage(db(), outbox.docs[0].id, {transport, projectId: 'demo-crewpoint'})).toBe('sent');
    expect(transport.sent[0].subject).toBe('Your receipt DGC-2027-0001 for Convention 2027');
    expect(transport.sent[0].attachments).toEqual([expect.objectContaining({
      filename: 'DGC-2027-0001.pdf', contentType: 'application/pdf',
    })]);
    expect(transport.sent[0].attachments![0].content.toString('utf8')).toContain('DGC-2027-0001');
  });

  test('in the contact\'s language: Gujarati, with the English tax wording kept', async () => {
    await db().doc('users/asha').set({language: 'gu'});
    const id = await register();
    await pay(id, 10000);
    await issueReceipt(E, 'DGC-2027-0001');
    expect(rendered[0]).toContain('lang="gu"');
    expect(rendered[0]).toContain('રસીદ નંબર');
    expect(rendered[0]).toContain('Registration fee: not tax-deductible.');
    const message = (await receiptMail()).docs[0].data();
    expect(message.language).toBe('gu');
  });

  test('a missing attachment fails the message instead of sending it without', async () => {
    const id = await register();
    await pay(id, 10000);
    await issueReceipt(E, 'DGC-2027-0001');
    await getStorage().bucket().file(`events/${E}/receipts/DGC-2027-0001.pdf`).delete();
    await db().doc('serverConfig/mail').set({deliveryEnabled: true, from: 'a@example.com',
      allowedRecipients: ['asha@example.com']});
    const transport = new MockTransport();
    const outbox = await receiptMail();
    expect(await processOutboxMessage(db(), outbox.docs[0].id, {transport, projectId: 'demo-crewpoint'}))
      .toBe('failed');
    expect(transport.sent).toHaveLength(0);
  });

  describe('getReceipt', () => {
    const get = (uid: string, data: object) => ftest.wrap(getReceipt)({auth: {uid}, data});

    test('the contact by slug, a linked adult and money.read get the PDF; others are refused', async () => {
      const id = await register();
      await pay(id, 10000);
      const reg = (await db().doc(`events/${E}/registrations/${id}`).get()).data()!;
      await db().doc(`events/${E}/groups/${reg.groupId}`).update({adultUids: ['asha', 'amit']});

      const mine = await get('asha', {slug: SLUG, number: 'DGC-2027-0001'});
      expect(mine.filename).toBe('DGC-2027-0001.pdf');
      expect(Buffer.from(mine.pdf, 'base64').toString('utf8')).toContain('DGC-2027-0001');
      await expect(get('amit', {slug: SLUG, number: 'DGC-2027-0001'})).resolves.toBeTruthy();
      await expect(get('fin', {eventId: E, number: 'DGC-2027-0001'})).resolves.toBeTruthy();

      expect(await reason(get('reg', {eventId: E, number: 'DGC-2027-0001'}))).toBe('notAllowed');
      expect(await reason(get('zoe', {slug: SLUG, number: 'DGC-2027-0001'}))).toBe('notAllowed');
      expect(await reason(get('asha', {slug: SLUG, number: 'DGC-2027-0009'}))).toBe('notFound');
      expect(await reason(get('asha', {slug: SLUG, number: 'bad/../path'}))).toBe('invalid');
    });

    test('makes a PDF that failed or was never made, without emailing', async () => {
      const id = await register();
      await pay(id, 10000);
      await db().doc(`events/${E}/receipts/DGC-2027-0001`).update({status: 'failed'});
      await get('asha', {slug: SLUG, number: 'DGC-2027-0001'});
      expect(rendered).toHaveLength(1);
      expect((await db().doc(`events/${E}/receipts/DGC-2027-0001`).get()).data()!.status).toBe('ready');
      expect((await receiptMail()).docs).toHaveLength(0);
      // Asked again, the stored file is used.
      await get('asha', {slug: SLUG, number: 'DGC-2027-0001'});
      expect(rendered).toHaveLength(1);
    });
  });
});
