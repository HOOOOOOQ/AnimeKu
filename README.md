# Animeku

Animeku is a Flutter/Dart 3 client with a TypeScript/Express/MongoDB API. The current implementation establishes working catalog browsing, detail/episode navigation, stream-format-aware playback fallback, Google token verification, rotating sessions, personal favorites/history, XP awards with idempotency, a Socket.IO global chat, and server-enforced moderation/admin endpoints.

> **Implementation status:** This repository started as an empty README. It now contains an executable backend and a Flutter client, but this is not a claim that every feature in the supplied master prompt is complete. No Flutter SDK is installed in the current workspace, so Android/Web builds and Flutter analyzer/tests could not be run here. MongoDB, Google OAuth, the NexaDev source, sockets, and hosting also require user-owned production credentials and were not integration-tested. The current chat UI covers global text chat; private-chat UI, attachments, typing/read receipts, notifications, user blocking, a full profile editor, onboarding, complete admin dashboard UI, and production release signing remain out of scope for this increment. See [implementation notes](docs/IMPLEMENTATION.md).

## Repository layout

- `apps/flutter_app/` — Flutter Material 3 client, responsive home/catalog/search/details/player/schedule views, Google sign-in, favorites/history, and global chat.
- `backend/` — Express REST API, MongoDB models, Google ID-token verification, access/refresh sessions, Socket.IO, XP and admin moderation.
- `.github/workflows/` — Android APK/AAB CI, GitHub Pages deployment, backend CI.
- `.env.example` — placeholders only; never put real credentials in this repository.

## Local development

### Backend

Requirements: Node.js 22+, npm, and a MongoDB database. From `backend/`:

```sh
npm ci
cp ../.env.example .env
# Edit .env locally with real development values. Do not commit it.
npm run dev
```

The API validates required environment configuration at startup. Health check: `GET /health`. API routes are listed in [Backend and deployment guide](docs/DEPLOYMENT.md).

### Flutter client

Requirements: Flutter stable (Dart 3), Android Studio/SDK for Android, and a deployed or local API origin.

```sh
cd apps/flutter_app
flutter create --platforms=android,web --org id.my --project-name animeku /tmp/animeku-runner
cp -R /tmp/animeku-runner/android .
cp -R /tmp/animeku-runner/web .
# Set minSdk to 26 in android/app/build.gradle(.kts), then:
flutter pub get
flutter run --dart-define=API_BASE_URL=https://YOUR_API_HOST/api --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_PUBLIC_GOOGLE_WEB_CLIENT_ID
```

Use the real HTTPS backend origin for browser builds; the client does not call browser `localhost`. The workflow platform bootstrap is automated. Google web client IDs are public identifiers, not client secrets. Configure OAuth authorized origins/package signing fingerprints in Google Cloud Console.

## Deployment

Read [deployment, database, OAuth, secrets, and API setup](docs/DEPLOYMENT.md) before enabling workflows. Set the repository **Actions variable** `BACKEND_URL` to the public HTTPS origin only (for example `https://animeku-api.example.com`) and `GOOGLE_WEB_CLIENT_ID` to the public web OAuth client ID. These are compiled into clients and must not be secrets. Backend credentials belong only in the backend host environment.

GitHub Pages should be enabled with **GitHub Actions** as the source. Web deployment runs on `main`; Android artifacts are built by the Android workflow and retained as Actions artifacts. There is no APK/AAB checked into Git and no release signing key supplied.

## Current quality checks

Verified in this workspace:

```sh
cd backend
npm run build
npm run lint
npm test
npm audit --audit-level=moderate
```

The backend checks passed with 7 level-title unit tests and zero npm audit findings at the time of implementation. Flutter checks are configured in Actions but were not run locally because Flutter/Dart are unavailable here. No production MongoDB/OAuth/upstream API integration has been asserted.
