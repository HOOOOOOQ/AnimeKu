# Backend, database, OAuth, and deployment guide

## 1. MongoDB

1. Create a MongoDB Atlas cluster and database user with least-privilege access to the Animeku database.
2. Restrict Atlas network access to your backend host's egress IPs where possible. Do not use a public `0.0.0.0/0` rule for production unless the hosting platform requires it and compensating controls are in place.
3. Copy the SRV URI into the backend host's `MONGODB_URI`. URL-encode special characters in credentials. Models create the required unique/compound indexes at startup through Mongoose. XP awarding uses a MongoDB transaction, so use Atlas (replica-set enabled) or another transaction-capable MongoDB deployment.
4. Back up the database and configure retention before real users join.

## 2. Google OAuth

1. In Google Cloud Console, configure the OAuth consent screen and create a **Web application** OAuth client.
2. Add the deployed web origins and authorized redirect/origin settings required by the Google Sign-In plugin. For Android, configure the Android OAuth client with `id.my.animeku`, signing certificate SHA fingerprints, and the project/package settings required by your chosen Google configuration.
3. Set the public web client ID as client build configuration `GOOGLE_WEB_CLIENT_ID` (Actions variable) and set the matching audience as backend `GOOGLE_CLIENT_ID`.
4. The mobile/web app sends an ID token; the backend verifies the signature, audience, subject, and verified email with Google's OAuth library. Never put `GOOGLE_CLIENT_SECRET` in Flutter. This repository does not need that secret for ID-token verification.
5. Test sign-in from each deployment origin; OAuth provider configuration cannot be validated without the real project.

## 3. Backend host (Render, Railway, or VPS)

Deploy `backend/` as a Node 22 service:

```sh
npm ci
npm run build
npm start
```

Bind to the platform port (`PORT`) and public interface. Provide backend environment values:

- `NODE_ENV=production`
- `PORT` (if the host does not inject it)
- `MONGODB_URI`
- `JWT_ACCESS_SECRET` (at least 32 characters from a cryptographically secure generator)
- `JWT_REFRESH_SECRET` (different secure value, at least 32 characters)
- `GOOGLE_CLIENT_ID`
- `CORS_ALLOWED_ORIGINS` (comma-separated exact website origins; include the GitHub Pages origin and any custom domain)
- `API_BASE_URL` (defaults to the specified NexaDev endpoint)
- `ADMIN_BOOTSTRAP_SECRET` (only for the one-time bootstrap operation; remove/rotate after bootstrap)

Do not upload `.env` to GitHub. Add HTTPS at the hosting provider, configure health checks against `/health`, set logs/alerts, and restrict CORS to actual production origins. The health endpoint returns degraded/503 until MongoDB connects.

### First administrator

1. Have the intended admin sign in with Google once so their user record exists.
2. On an authorized administrative shell with the normal backend environment and `ADMIN_BOOTSTRAP_SECRET` set, set `BOOTSTRAP_ADMIN_EMAIL` to the exact account email and run `npm run bootstrap-admin` from `backend/`.
3. Type the bootstrap secret at the interactive prompt. The command refuses to run if any admin already exists and writes an audit record.
4. Remove or rotate the bootstrap secret. Never expose a bootstrap endpoint or grant admin based only on a frontend email check.

## 4. API overview

- `GET /health`
- `POST /api/auth/google`, `POST /api/auth/refresh`, `POST /api/auth/logout`, `GET /api/auth/me`
- `GET /api/anime?search=...|details=...|stream=...|ongoing=1&page=N|completed=1&page=N|popular=1&page=N|schedule=1`
- Authenticated `/api/member/watch`, `/history`, `/xp-history`, `/favorites`, `/profile/:username`
- Authenticated `/api/community/messages`, `/conversations`, `/reports`, and own-message delete
- Admin-only `/api/admin/dashboard`, `/users`, `/users/:id`, `/reports`, moderation, and `/audit-logs`
- Socket.IO authenticates the `auth.token` access token; `message:send` validates the user's membership and text limits.

Private endpoints require `Authorization: Bearer <accessToken>`. Refresh tokens are returned once, stored hashed server-side, rotated on use, and revoked on logout. Keep access/refresh secrets separate.

## 5. GitHub Actions variables and secrets

Set repository **Actions variables**:

- `BACKEND_URL` — public HTTPS origin of the API (not a credential). Flutter workflow appends `/api`.
- `GOOGLE_WEB_CLIENT_ID` — public OAuth client ID required by the Flutter Google sign-in client.

Backend hosting environment (not Flutter build args):

- `MONGODB_URI`
- `JWT_ACCESS_SECRET`
- `JWT_REFRESH_SECRET`
- `GOOGLE_CLIENT_ID`
- `CORS_ALLOWED_ORIGINS`
- `API_BASE_URL` only if overriding the default catalog API
- `ADMIN_BOOTSTRAP_SECRET` only while provisioning the first administrator

`BOOTSTRAP_ADMIN_EMAIL` is a one-time protected CLI environment value, not a permanent GitHub Actions build variable. `FIREBASE_*`, `GOOGLE_CLIENT_SECRET`, and `BACKEND_URL` secrets are not used by this code; do not add them to the client bundle. Use a backend provider's secret store for server credentials. `.env.example` contains placeholders only.

## 6. GitHub Pages and Android artifacts

- Enable repository Pages with **GitHub Actions** as source. The web workflow runs on pushes to `main`, creates Flutter platform boilerplate in CI, runs analysis/tests, builds with repository base-href and copies `index.html` to `404.html` for Flutter route fallback.
- `BACKEND_URL` and `GOOGLE_WEB_CLIENT_ID` must be configured before client builds. CORS must permit the resulting `https://OWNER.github.io` origin (and custom domain if applicable).
- Android workflow builds APK and AAB artifacts on pushes, pull requests, and manual dispatch. Artifacts are temporary Actions artifacts (14-day retention), not a store release. Add protected Android signing configuration and Play Console publishing only in a later secured release pipeline.

## 7. Operations and security

- Run `npm ci`, `npm run build`, `npm run lint`, `npm test`, and `npm audit` for backend changes.
- Restrict MongoDB backups/access; rotate JWT and OAuth configuration deliberately; monitor 4xx/5xx and database health.
- The current admin bootstrap requires access to the backend shell and is intentionally not exposed as a public API.
- Audit logs capture admin changes, but this initial release is not a complete moderation/compliance system. Establish retention/report escalation policies before launch.
- Streams are external source links. Do not bypass DRM, scrape private access, or redistribute content without permission.
