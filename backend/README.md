# SanAİ360 AI backend

The Flutter app calls only this backend. Groq credentials remain in the backend environment and are never returned by an endpoint.

## Local setup

1. Copy the repository-root `.env.example` to `.env` and set `GROQ_API_KEY`, `SUPABASE_URL`, and `SUPABASE_PUBLISHABLE_KEY` there. `AI_PROVIDER` defaults to `groq`; `GROQ_MODEL` defaults to `llama-3.3-70b-versatile`. Keep `.env` private; it is ignored by Git.
2. Run `npm start` from this directory. The service binds to `0.0.0.0:8080` for a trusted local network. Do not expose this development server directly to the public internet.
3. Create an ignored `supabase.local.json` containing only the local Supabase URL, local publishable key, and AI backend URL, then run `flutter run --dart-define-from-file=supabase.local.json`. Use a disposable local Supabase instance, never a production URL, for schema and RLS testing. On an Android emulator the host backend is `http://10.0.2.2:8080`; on a physical phone use the computer's Wi-Fi IPv4 address. The Groq key is never a Dart define.

4. Add `sanai360://auth-callback/auth/callback` and `sanai360://auth-callback/auth/update-password` to the Supabase Auth redirect allowlist. Configure the Google provider in the Supabase dashboard before using Google sign-in. Android registers the `sanai360://auth-callback` URI scheme.

Requests require a valid Supabase Auth access token. The backend sends the token to the configured Supabase Auth `/auth/v1/user` endpoint using the public publishable key, then uses the returned Supabase user ID for rate limiting. No Firebase UID mapping or client-supplied business identity is trusted. Conversation history is held in app memory and sent as a bounded request; it is not persisted. The provider returns deltas as server-sent events, leaving room for a future self-hosted provider and realtime voice transport.

Run `npm test` from this directory to test the provider stream and safe configuration errors. `node scripts/smoke_groq.js` makes a real provider request when `GROQ_API_KEY` is configured; it suppresses response content and credential values.

Deployments should use their secret manager for `GROQ_API_KEY`; configure the Supabase URL and publishable key as server environment variables, terminate TLS, add a persistent rate limiter, and apply production abuse controls before public exposure. Never configure a service-role key in the app or AI gateway.
