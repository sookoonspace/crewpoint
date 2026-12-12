/**
 * Spec #321 Req 37; TD 1 (#332): receipt PDFs in Storage at
 * `events/{id}/receipts/{number}.pdf`. The group's contact and linked
 * adults (its `adultUids`, found through the file's `groupId` metadata) and
 * money.read read them; nobody writes them, and the older expense receipt
 * photos sharing the folder never open a PDF to every member. Receipt
 * documents in Firestore are read with money.read only. Built like
 * `events/coverRules.test.ts`.
 */
import {readFileSync} from 'fs';
import {resolve} from 'path';
import {RulesTestEnvironment, assertFails, assertSucceeds, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {doc, getDoc, setDoc} from 'firebase/firestore';
import {deleteObject, getBytes, ref, uploadBytes} from 'firebase/storage';
import {PRESET_ROLES, computePermissions} from '../../src/events/permissions';

let env: RulesTestEnvironment;
const E = 'events/conv';
const PDF = `${E}/receipts/DGC-2027-0001.pdf`;
const ROLES = Object.keys(PRESET_ROLES);
const pdf = {contentType: 'application/pdf', customMetadata: {groupId: 'g1', registrationId: 'r1'}};
const bytes = () => new Uint8Array(512);

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-crewpoint',
    firestore: {rules: readFileSync(resolve(__dirname, '../../../firestore.rules'), 'utf8'), host: 'localhost', port: 8080},
    storage: {rules: readFileSync(resolve(__dirname, '../../../storage.rules'), 'utf8'), host: 'localhost', port: 9199},
  });
});
afterAll(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // Everyone is in the event's old member array, as the expense photo rule reads.
    await setDoc(doc(db, E), {title: 'Convention', status: 'published', creatorId: 'owner',
      memberIds: [...ROLES, 'asha', 'amit']});
    for (const role of ROLES) {
      await setDoc(doc(db, `${E}/members/${role}`), {uid: role, roleIds: [role], permissions: computePermissions([role], {})});
    }
    await setDoc(doc(db, `${E}/groups/g1`), {name: 'Patel', adultUids: ['asha', 'amit']});
    await setDoc(doc(db, `${E}/receipts/DGC-2027-0001`), {number: 'DGC-2027-0001', registrationId: 'r1', groupId: 'g1'});
    await uploadBytes(ref(ctx.storage(), PDF), bytes(), pdf);
  });
});

const as = (uid: string) => env.authenticatedContext(uid);
const holds = (role: string) => computePermissions([role], {}).includes('money.read');

test('the group\'s contact and linked adults read its receipt PDF', async () => {
  await assertSucceeds(getBytes(ref(as('asha').storage(), PDF)));
  await assertSucceeds(getBytes(ref(as('amit').storage(), PDF)));
});

test.each(ROLES)('%s reads a receipt PDF only with money.read', async (role) => {
  const read = getBytes(ref(as(role).storage(), PDF));
  await (holds(role) ? assertSucceeds(read) : assertFails(read));
  const record = getDoc(doc(as(role).firestore(), `${E}/receipts/DGC-2027-0001`));
  await (holds(role) ? assertSucceeds(record) : assertFails(record));
});

test('nobody writes or deletes a receipt PDF or record, and outsiders read nothing', async () => {
  for (const uid of ['owner', 'asha', 'finance']) {
    await assertFails(uploadBytes(ref(as(uid).storage(), `${E}/receipts/DGC-2027-0002.pdf`), bytes(), pdf));
    await assertFails(deleteObject(ref(as(uid).storage(), PDF)));
    await assertFails(setDoc(doc(as(uid).firestore(), `${E}/receipts/DGC-2027-0002`), {number: 'x'}));
  }
  await assertFails(getBytes(ref(as('zoe').storage(), PDF)));
  await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), PDF)));
  await assertFails(getDoc(doc(as('asha').firestore(), `${E}/receipts/DGC-2027-0001`)));
});

test('expense receipt photos still work for members, and never as a PDF', async () => {
  const photo = `${E}/receipts/exp1.jpg`;
  await assertSucceeds(uploadBytes(ref(as('participant').storage(), photo), bytes(), {contentType: 'image/jpeg'}));
  await assertSucceeds(getBytes(ref(as('participant').storage(), photo)));
  await assertFails(uploadBytes(ref(as('participant').storage(), `${E}/receipts/exp2.pdf`), bytes(),
    {contentType: 'image/jpeg'}));
});
