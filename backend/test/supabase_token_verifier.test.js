import test from 'node:test';
import assert from 'node:assert/strict';
import { verifySupabaseAccessToken } from '../src/supabase_token_verifier.js';

const settings = {
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'test-public-key',
};

test('verifies access tokens against Supabase Auth and returns only the user id', async () => {
  let requestedUrl;
  let requestedHeaders;
  const identity = await verifySupabaseAccessToken(
    'test-access-token',
    settings,
    async (url, options) => {
      requestedUrl = url;
      requestedHeaders = options.headers;
      return Response.json({ id: 'user-id', email: 'private@example.test' });
    },
  );

  assert.equal(requestedUrl.href, 'https://example.supabase.co/auth/v1/user');
  assert.equal(requestedHeaders.apikey, settings.supabasePublishableKey);
  assert.equal(requestedHeaders.authorization, 'Bearer test-access-token');
  assert.deepEqual(identity, { uid: 'user-id' });
});

test('rejects an invalid Supabase access token', async () => {
  const identity = await verifySupabaseAccessToken(
    'invalid-access-token',
    settings,
    async () => new Response(null, { status: 401 }),
  );

  assert.equal(identity, null);
});

test('surfaces Supabase Auth outages instead of treating them as invalid sessions', async () => {
  await assert.rejects(
    verifySupabaseAccessToken(
      'test-access-token',
      settings,
      async () => new Response(null, { status: 503 }),
    ),
    { message: 'AUTH_VERIFIER_UNAVAILABLE' },
  );
});
