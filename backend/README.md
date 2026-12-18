# SanAİ360 AI backend

The Flutter app calls only this backend. Groq credentials remain in the backend environment and are never returned by an endpoint.

## Local setup

1. Copy the repository-root `.env.example` to `.env` and set `GROQ_API_KEY` there. Set `FIREBASE_PROJECT_ID` to the Firebase project ID used by the existing sign-in configuration. `AI_PROVIDER` defaults to `groq`; `GROQ_MODEL` defaults to `llama-3.3-70b-versatile`. Keep `.env` private; it is ignored by Git.
2. Run `npm start` from this directory. The service binds to `0.0.0.0:8080` for a trusted local network. Do not expose this development server directly to the public internet.
3. Configure the app with `--dart-define=KING_AI_BACKEND_URL=http://<LAN-IP>:8080` in a debug build. On a physical phone, use the computer's Wi-Fi IPv4 address, not `localhost`; Android emulators can use `10.0.2.2` for the host. For a local Supabase instance on the same computer, use `--dart-define=SUPABASE_URL=http://<LAN-IP>:54321` and its local publishable key. The Groq key is never a Dart define.

Requests require a valid Firebase ID token. The backend verifies its RS256 signature and exact configured Firebase audience/issuer before allowing chat. Conversation history is held in app memory and sent as a bounded request; it is not persisted. The provider returns deltas as server-sent events, leaving room for a future self-hosted provider and realtime voice transport.

Run `npm test` from this directory to test the provider stream and safe configuration errors. `node scripts/smoke_groq.js` makes a real provider request when `GROQ_API_KEY` is configured; it suppresses response content and credential values.

Deployments should use their secret manager for `GROQ_API_KEY` and `FIREBASE_PROJECT_ID`, terminate TLS, add a persistent rate limiter, and apply production abuse controls before public exposure.
