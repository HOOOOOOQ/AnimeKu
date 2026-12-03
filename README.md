# Animeku

Animeku is a Flutter/Dart 3 client with a TypeScript/Express/MongoDB API. The repository contains catalog discovery and playback fallback, Google token verification, rotating sessions, member libraries/profiles/XP, chat, notifications, moderation, and admin tooling. This is an implementation in progress, not a production-readiness claim.

> **Validation boundary:** Backend build/lint/tests/audit have been run on the modified tree. Flutter/Dart are not installed in this workspace, so Flutter dependency resolution, analysis, tests, APK/AAB/Web builds remain unverified. MongoDB, Google OAuth, NexaDev, production Socket.IO, and hosted deployment also need real credentials/services and have not been integration-tested. See [implementation status](docs/IMPLEMENTATION.md) and [deployment guide](docs/DEPLOYMENT.md).

## Repository layout

- `apps/flutter_app/` — Flutter client: responsive home/catalog/search/details/schedule/player, Google sign-in, favorites/history, profile, community, notifications and admin screens.
- `backend/` — Express API, Mongoose models, authentication/session rotation, Socket.IO, XP, community and admin routes.
- `.github/workflows/` — backend CI, Android APK/AAB artifacts, and GitHub Pages build/deployment.
- `.env.example` — configuration placeholders only. Never commit real credentials.

## Local development

### Backend

Requirements: Node.js 22+, npm and MongoDB. From `backend/`:

```sh
npm ci
cp ../.env.example .env
# Fill in local development values; do not commit .env.
npm run dev
```

The API reports status at `GET /health`. See [API and hosting details](docs/DEPLOYMENT.md).

### Flutter app

Requirements: Flutter stable with Dart 3.13 or newer, Android SDK/Studio for Android, and a deployed or local API origin.

```sh
cd apps/flutter_app
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=https://YOUR_API_HOST/api --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_PUBLIC_GOOGLE_WEB_CLIENT_ID
```

`API_BASE_URL` should be an HTTPS backend origin in browser builds; browser-facing code must not call sandbox/local `localhost`. Public Google client IDs are not secrets. The CI workflow bootstraps platform scaffolding for Android and Web builds when needed.

## Deployment

Set repository **Actions variables** `BACKEND_URL` (public HTTPS API origin) and `GOOGLE_WEB_CLIENT_ID` (public OAuth client ID) for a configured deployment; they are optional for CI builds. Configure MongoDB, JWT secrets, OAuth audience and CORS only in the backend host environment. Enable GitHub Pages with **GitHub Actions** as source. Android workflows build release APK and AAB and check that both output files exist before artifact upload; Web builds are also retained as Actions artifacts. No project-owned release signing key is present, so Android outputs are not signed with a private Play Store key. Refer to [deployment guide](docs/DEPLOYMENT.md) for setup, OAuth, admin bootstrap, artifacts, signing boundary, and operational limits.

## Backend verification

Run from `backend/`:

```sh
npm ci
npm run build
npm run lint
npm test
npm audit --audit-level=moderate
```

The current backend test suite includes API request validation, title/reward logic, and session-token behavior. Passing backend checks do not validate Flutter builds or live integrations.
