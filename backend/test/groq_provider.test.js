import test from 'node:test';
import assert from 'node:assert/strict';
import { GroqProvider } from '../src/groq_provider.js';

test('Groq provider streams deltas and uses configured model without exposing credentials', async () => {
  let sent;
  const provider = new GroqProvider({
    apiKey: 'test-only-secret', model: 'test-model', timeoutMs: 1000,
    fetchImpl: async (_url, options) => {
      sent = options;
      return new Response('data: {"choices":[{"delta":{"content":"Merhaba"}}]}\n\ndata: [DONE]\n\n', {
        headers: { 'content-type': 'text/event-stream' },
      });
    },
  });
  const deltas = [];
  for await (const delta of provider.streamChat([{ role: 'user', content: 'Selam' }])) deltas.push(delta);
  assert.deepEqual(deltas, ['Merhaba']);
  assert.equal(JSON.parse(sent.body).model, 'test-model');
  assert.equal(sent.headers.authorization, 'Bearer test-only-secret');
});

test('provider reports missing key safely without echoing it', async () => {
  const provider = new GroqProvider({ apiKey: '', model: 'test-model' });
  await assert.rejects(async () => {
    for await (const _chunk of provider.streamChat([{ role: 'user', content: 'Selam' }])) {}
  }, { message: 'AI_PROVIDER_NOT_CONFIGURED' });
});

test('provider maps rejected credentials to a safe error code', async () => {
  const provider = new GroqProvider({
    apiKey: 'invalid-test-credential',
    model: 'test-model',
    fetchImpl: async () => new Response(null, { status: 401 }),
  });
  await assert.rejects(async () => {
    for await (const _chunk of provider.streamChat([{ role: 'user', content: 'Selam' }])) {}
  }, { message: 'AI_PROVIDER_AUTH_FAILED' });
});
