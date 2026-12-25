import test from 'node:test';
import assert from 'node:assert/strict';
import { createAiServer } from '../src/server.js';
import { GroqProvider } from '../src/groq_provider.js';

const testSettings = {
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'test-public-key',
};

test('chat returns a safe service error when the provider key is missing', async (context) => {
  const server = createAiServer({
    aiProvider: new GroqProvider({ apiKey: '', model: 'test-model' }),
    tokenVerifier: async () => ({ uid: 'test-user' }),
    settings: testSettings,
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  context.after(() => new Promise((resolve, reject) => {
    server.close((error) => error ? reject(error) : resolve());
  }));

  const response = await fetch(`http://127.0.0.1:${server.address().port}/v1/chat`, {
    method: 'POST',
    headers: { authorization: 'Bearer test-token', 'content-type': 'application/json' },
    body: JSON.stringify({ messages: [{ role: 'user', content: 'Selam' }] }),
  });

  assert.equal(response.status, 503);
  assert.deepEqual(await response.json(), { error: 'ai_provider_not_configured' });
});

test('chat streams a safe error when Groq rejects the configured credential', async (context) => {
  const secret = 'invalid-test-credential';
  const server = createAiServer({
    aiProvider: new GroqProvider({
      apiKey: secret,
      model: 'test-model',
      fetchImpl: async () => new Response(null, { status: 401 }),
    }),
    tokenVerifier: async () => ({ uid: 'test-user' }),
    settings: testSettings,
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  context.after(() => new Promise((resolve, reject) => {
    server.close((error) => error ? reject(error) : resolve());
  }));

  const response = await fetch(`http://127.0.0.1:${server.address().port}/v1/chat`, {
    method: 'POST',
    headers: { authorization: 'Bearer test-token', 'content-type': 'application/json' },
    body: JSON.stringify({ messages: [{ role: 'user', content: 'Selam' }] }),
  });
  const body = await response.text();

  assert.equal(response.status, 200);
  assert.match(body, /"error":"ai_provider_auth_failed"/);
  assert.equal(body.includes(secret), false);
});

test('chat rejects invalid Supabase sessions before invoking the provider', async (context) => {
  let providerCalled = false;
  const server = createAiServer({
    aiProvider: {
      isConfigured: true,
      async *streamChat() {
        providerCalled = true;
      },
    },
    tokenVerifier: async () => null,
    settings: testSettings,
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  context.after(() => new Promise((resolve, reject) => {
    server.close((error) => error ? reject(error) : resolve());
  }));

  const response = await fetch(`http://127.0.0.1:${server.address().port}/v1/chat`, {
    method: 'POST',
    headers: { authorization: 'Bearer invalid-session', 'content-type': 'application/json' },
    body: JSON.stringify({ messages: [{ role: 'user', content: 'Selam' }] }),
  });

  assert.equal(response.status, 401);
  assert.deepEqual(await response.json(), { error: 'unauthorized' });
  assert.equal(providerCalled, false);
});
