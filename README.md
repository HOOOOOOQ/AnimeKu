# AnimeKu

AnimeKu is a Flutter/Dart 3 client with a TypeScript/Express/MongoDB API. The repository contains catalog discovery and playback fallback, Google token verification, rotating sessions, member libraries/profiles/XP, chat, notifications, moderation, and admin tooling. This is an implementation in progress, not a production-readiness claim.

> **Integration boundary:** Flutter builds and automated checks run in GitHub Actions. Live API access, browser CORS behavior, Google OAuth, MongoDB/Socket.IO and Cloudflare deployment require the corresponding real hosted services and configuration; CI cannot prove those external integrations. See [implementation status](docs/IMPLEMENTATION.md) and [deployment guide](docs/DEPLOYMENT.md).

## Repository layout

- `apps/flutter_app/` — Flutter client: responsive home/catalog/search/details/schedule/player, Google sign-in, favorites/history, profile, community, notifications and admin screens.
- `backend/` — Express API, Mongoose models, authentication/session rotation, Socket.IO, XP, community and admin routes.
- `.github/workflows/` — backend CI, Android APK/AAB artifacts, GitHub Pages build, and Cloudflare Pages build/deployment.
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

Requirements: Flutter stable with Dart 3.13 or newer, Android SDK/Studio for Android, and internet access for the public NexaDev catalog. Account/chat features require a separate deployed AnimeKu backend.

```sh
cd apps/flutter_app
flutter pub get
flutter analyze
flutter test
flutter run \
  --dart-define=BACKEND_API_BASE_URL=https://YOUR_API_HOST/api \
  --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_PUBLIC_GOOGLE_WEB_CLIENT_ID
```

The public catalog defaults to the absolute HTTPS endpoint `https://api.nexadev.my.id/animasu` and uses Dio `queryParameters`; it does not depend on the AnimeKu backend. Override it with `--dart-define=ANIME_API_BASE_URL=https://.../animasu` only when needed. Set `BACKEND_API_BASE_URL` to the HTTPS backend API root ending in `/api` for Google login, profile, library, chat and admin. Without that value, those account features show a configuration message rather than constructing an invalid relative Dio URL. The Google client ID is public configuration, not a secret. CI bootstraps Android and Web scaffolding when needed.

## Deployment

Set Actions variable `BACKEND_API_BASE_URL` (the full public HTTPS API root ending in `/api`) and `GOOGLE_WEB_CLIENT_ID` for account and OAuth features; Cloudflare Pages uses the same variable names in its build settings. For Cloudflare Pages, choose **Create application → From Git repository** and connect this GitHub repository; configuration steps are in the [deployment guide](docs/DEPLOYMENT.md). Cloudflare Pages builds/deploys from Git using the checked-in Flutter build script. The GitHub Actions Cloudflare workflow validates and uploads a Web artifact but does not deploy or modify the existing `still-rice-a937` Worker. GitHub Pages build/deploy remains available separately. Configure MongoDB, JWT secrets, OAuth audience and CORS only in the backend host environment. Android release APK and AAB are checked and uploaded by Actions. No project-owned release signing key is present, so Android outputs are not signed with a private Play Store key. See [deployment guide](docs/DEPLOYMENT.md) for setup, API configuration, OAuth, admin bootstrap, artifacts, brand assets, signing limits, and operational boundaries.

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
