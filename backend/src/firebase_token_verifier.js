import { createPublicKey, verify as verifySignature } from 'node:crypto';

const jwksUrl = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';
let cachedKeys;
let cacheExpiry = 0;

async function getSigningKeys(fetchImpl = fetch) {
  if (cachedKeys && Date.now() < cacheExpiry) return cachedKeys;
  const response = await fetchImpl(jwksUrl, { signal: AbortSignal.timeout(5000) });
  if (!response.ok) throw new Error('Auth verifier unavailable');
  const body = await response.json();
  cachedKeys = new Map(body.keys.map((key) => [key.kid, key]));
  const maxAge = response.headers.get('cache-control')?.match(/max-age=(\d+)/)?.[1];
  cacheExpiry = Date.now() + Math.min(Number(maxAge || 3600), 86400) * 1000;
  return cachedKeys;
}

export async function verifyFirebaseIdToken(token, projectId, fetchImpl = fetch) {
  if (!projectId || typeof token !== 'string' || token.length > 8192) return null;
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  try {
    const header = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
    const claims = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
    if (header.alg !== 'RS256' || typeof header.kid !== 'string') return null;
    const keys = await getSigningKeys(fetchImpl);
    const jwk = keys.get(header.kid);
    if (!jwk) return null;
    const key = createPublicKey({ key: jwk, format: 'jwk' });
    const signatureValid = verifySignature(
      'RSA-SHA256', Buffer.from(`${parts[0]}.${parts[1]}`), key,
      Buffer.from(parts[2], 'base64url'),
    );
    const now = Math.floor(Date.now() / 1000);
    if (!signatureValid || claims.aud !== projectId ||
        claims.iss !== `https://securetoken.google.com/${projectId}` ||
        typeof claims.sub !== 'string' || claims.sub.length === 0 ||
        claims.sub.length > 128 || !Number.isFinite(claims.exp) ||
        claims.exp <= now || !Number.isFinite(claims.iat) || claims.iat > now + 60 ||
        !Number.isFinite(claims.auth_time) || claims.auth_time > now + 60) return null;
    return { uid: claims.sub };
  } catch {
    return null;
  }
}
