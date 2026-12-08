/**
 * Spec #321 Req 54 (#324): the prototype's PDFs under `pdfPrototype/` are
 * server-only. No signed-in or signed-out client reads, writes or deletes
 * them (storage.rules' closing deny). Built like `events/coverRules.test.ts`.
 */
import {readFileSync} from 'fs';
import {resolve} from 'path';
import {RulesTestEnvironment, assertFails, initializeTestEnvironment} from '@firebase/rules-unit-testing';
import {deleteObject, getBytes, ref, uploadBytes} from 'firebase/storage';

let env: RulesTestEnvironment;
const FILE = 'pdfPrototype/receipt-gu.pdf';
const pdf = {contentType: 'application/pdf'};

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-crewpoint',
    storage: {
      rules: readFileSync(resolve(__dirname, '../../../storage.rules'), 'utf8'),
      host: 'localhost', port: 9199,
    },
  });
});
afterAll(() => env.cleanup());

beforeEach(async () => {
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await uploadBytes(ref(ctx.storage(), FILE), new Uint8Array(64), pdf);
  });
});

describe.each([
  ['a signed-in user', () => env.authenticatedContext('someone')],
  ['a signed-out visitor', () => env.unauthenticatedContext()],
])('%s', (_who, context) => {
  test('cannot read, write or delete a prototype PDF', async () => {
    const storage = context().storage();
    await assertFails(getBytes(ref(storage, FILE)));
    await assertFails(uploadBytes(ref(storage, FILE), new Uint8Array(64), pdf));
    await assertFails(uploadBytes(ref(storage, 'pdfPrototype/new.pdf'), new Uint8Array(64), pdf));
    await assertFails(deleteObject(ref(storage, FILE)));
  });
});
