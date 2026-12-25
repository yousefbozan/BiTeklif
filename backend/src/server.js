import { createServer } from 'node:http';
import { pathToFileURL } from 'node:url';
import { config } from './config.js';
import {
  SupabaseAuthVerificationError,
  verifySupabaseAccessToken,
} from './supabase_token_verifier.js';
import { createAIProvider } from './provider_factory.js';

const provider = createAIProvider({
  name: config.aiProvider,
  apiKey: config.groqApiKey,
  model: config.groqModel,
  timeoutMs: config.timeoutMs,
});
const maxBodyBytes = 64 * 1024;
const maxMessages = 24;
const maxMessageChars = 4000;

function json(res, status, body) {
  res.writeHead(status, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' });
  res.end(JSON.stringify(body));
}

async function readJson(req) {
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > maxBodyBytes) throw new Error('BODY_TOO_LARGE');
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}

function validateMessages(messages) {
  return Array.isArray(messages) && messages.length > 0 && messages.length <= maxMessages &&
    messages.every((message) => message && ['user', 'assistant'].includes(message.role) &&
      typeof message.content === 'string' && message.content.trim().length > 0 &&
      message.content.length <= maxMessageChars) && messages.at(-1).role === 'user';
}

export function createAiServer({
  aiProvider = provider,
  tokenVerifier = verifySupabaseAccessToken,
  settings = config,
} = {}) {
  const rateBuckets = new Map();

  function withinRateLimit(uid) {
    const now = Date.now();
    const current = rateBuckets.get(uid);
    if (!current || now - current.start >= 60000) {
      rateBuckets.set(uid, { start: now, count: 1 });
      return true;
    }
    current.count += 1;
    return current.count <= 20;
  }

  return createServer(async (req, res) => {
    if (req.method === 'GET' && req.url === '/health') {
      return json(res, 200, {
        status: 'ok',
        providerConfigured: aiProvider.isConfigured,
        authConfigured: Boolean(settings.supabaseUrl && settings.supabasePublishableKey),
      });
    }
    if (req.method !== 'POST' || req.url !== '/v1/chat') return json(res, 404, { error: 'not_found' });

    if (!settings.supabaseUrl || !settings.supabasePublishableKey) {
      return json(res, 503, { error: 'auth_not_configured' });
    }
    const authorization = req.headers.authorization || '';
    const match = authorization.match(/^Bearer (.+)$/i);
    let identity;
    try {
      identity = match && await tokenVerifier(match[1], settings);
    } catch (error) {
      if (error instanceof SupabaseAuthVerificationError) {
        return json(res, 503, { error: 'auth_verifier_unavailable' });
      }
      throw error;
    }
    if (!identity) return json(res, 401, { error: 'unauthorized' });
    if (!withinRateLimit(identity.uid)) return json(res, 429, { error: 'rate_limited' });

    let body;
    try {
      body = await readJson(req);
    } catch (error) {
      return json(res, error.message === 'BODY_TOO_LARGE' ? 413 : 400, { error: 'invalid_request' });
    }
    if (!validateMessages(body?.messages)) return json(res, 400, { error: 'invalid_messages' });
    if (!aiProvider.isConfigured) {
      return json(res, 503, { error: 'ai_provider_not_configured' });
    }

    const abortController = new AbortController();
    res.on('close', () => {
      if (!res.writableEnded) abortController.abort();
    });
    res.writeHead(200, {
      'content-type': 'text/event-stream; charset=utf-8',
      'cache-control': 'no-cache, no-transform',
      connection: 'keep-alive',
      'x-accel-buffering': 'no',
    });
    try {
      for await (const delta of aiProvider.streamChat(body.messages, abortController.signal)) {
        res.write(`data: ${JSON.stringify({ delta })}\n\n`);
      }
      res.write('data: [DONE]\n\n');
      res.end();
    } catch (error) {
      const code = error.message.startsWith('AI_PROVIDER_') ? error.message.toLowerCase() : 'ai_provider_unavailable';
      if (!res.headersSent) return json(res, 503, { error: code });
      res.write(`event: error\ndata: ${JSON.stringify({ error: code })}\n\n`);
      res.end();
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const server = createAiServer();
  server.listen(config.port, '0.0.0.0', () => {
    console.log(`SanAİ360 AI backend listening on 0.0.0.0:${config.port}`);
  });
}
