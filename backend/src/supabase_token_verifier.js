export class SupabaseAuthVerificationError extends Error {
  constructor() {
    super('AUTH_VERIFIER_UNAVAILABLE');
  }
}

export async function verifySupabaseAccessToken(token, settings, fetchImpl = fetch) {
  if (typeof token !== 'string' || token.length === 0 || token.length > 8192) return null;
  if (!settings?.supabaseUrl || !settings?.supabasePublishableKey) {
    throw new SupabaseAuthVerificationError();
  }

  let endpoint;
  try {
    endpoint = new URL('/auth/v1/user', settings.supabaseUrl);
  } catch {
    throw new SupabaseAuthVerificationError();
  }

  let response;
  try {
    response = await fetchImpl(endpoint, {
      headers: {
        apikey: settings.supabasePublishableKey,
        authorization: `Bearer ${token}`,
      },
      signal: AbortSignal.timeout(5000),
    });
  } catch {
    throw new SupabaseAuthVerificationError();
  }
  if (response.status === 401 || response.status === 403) return null;
  if (!response.ok) throw new SupabaseAuthVerificationError();

  let user;
  try {
    user = await response.json();
  } catch {
    throw new SupabaseAuthVerificationError();
  }
  if (typeof user?.id !== 'string' || user.id.length === 0) return null;
  return { uid: user.id };
}
