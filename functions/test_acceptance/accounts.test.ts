/**
 * L-06 (Spec #233 Req 12): one person, one account. Someone who signed in
 * with Google and later with an email sign-in link to the same address
 * lands in the same account, not a duplicate. Runs against the Auth
 * emulator, which keeps one account per email address, as the CrewPoint
 * projects do (checked by hand on the release checklist).
 */
const host = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const project = process.env.GCLOUD_PROJECT ?? 'demo-crewpoint';
const api = (path: string) => `http://${host}/identitytoolkit.googleapis.com/v1/${path}?key=fake-key`;

async function post(path: string, body: object) {
  const res = await fetch(api(path), {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
  const json = await res.json() as Record<string, any>;
  if (!res.ok) throw new Error(`${path}: ${JSON.stringify(json)}`);
  return json;
}

beforeEach(async () => {
  await fetch(`http://${host}/emulator/v1/projects/${project}/accounts`, {method: 'DELETE'});
});

test('L-06 Google sign-in, then an email sign-in link to the same address, is the same account', async () => {
  const email = 'savita@example.com';
  const google = await post('accounts:signInWithIdp', {
    postBody: `id_token=${JSON.stringify({sub: 'google-savita', email, email_verified: true})}&providerId=google.com`,
    requestUri: 'http://localhost', returnSecureToken: true,
  });
  await post('accounts:sendOobCode', {requestType: 'EMAIL_SIGNIN', email, continueUrl: 'http://localhost/auth/link'});
  const codes = await (await fetch(`http://${host}/emulator/v1/projects/${project}/oobCodes`)).json() as {oobCodes: {email: string; oobCode: string}[]};
  const {oobCode} = codes.oobCodes.filter((c) => c.email === email).pop()!;
  const link = await post('accounts:signInWithEmailLink', {email, oobCode});
  expect(link.localId).toBe(google.localId);
  const {users} = await post('accounts:lookup', {idToken: link.idToken});
  expect(users).toHaveLength(1);
  expect(users[0].email).toBe(email);
});

export {};
