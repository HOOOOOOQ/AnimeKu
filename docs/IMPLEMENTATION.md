# Implementation status and feature boundaries

This repository is an active implementation, not a verified production launch. Features below are backed by code. Flutter validation and generated build outputs are verified in GitHub Actions for commit `c3afd72538e81463e8384cc93cf5426f95009842`; Flutter/Dart are not installed in this environment for local runs. Provider services still need real configuration and integration testing.

## Implemented in the repository

- **Catalog and discovery:** Express proxy for NexaDev search, details, stream metadata, ongoing, completed, popular, and schedule query types. Flutter provides home shelves, search/history, paginated catalog views, anime detail/episode navigation, and schedule grouping. The proxy validates supported query types and avoids inventing catalog data on upstream errors.
- **Playback:** Separate player route; direct known media formats are handled by `video_player`, HTTPS embed pages use a restricted WebView, and unsupported/failing sources show a retry/open-source fallback. Playback progress can be saved to member history. Animeku does not download streams or bypass DRM.
- **Authentication and members:** Google ID-token verification on the backend; short-lived access JWTs include a session identifier; hashed refresh tokens rotate within a session; logout revokes that session and disconnects its sockets. Auth middleware and Socket.IO verify the active server-side refresh session. Flutter stores tokens in secure storage and refreshes authenticated requests.
- **Library and XP:** Private watch history/favorites, profile editing, watch continuation and personalized recommendations. An episode earns XP after the configured progress threshold only once; transaction/conditional claim/unique ledger logic prevents duplicate reward claims. XP/level/title calculations are server-side. Client progress is not trusted playback attestation and should not be treated as abuse-proof.
- **Profile and onboarding:** Profile statistics, level progress/title and server-controlled verified badge, profile editor, notifications screen, blocked-member list, and first-run onboarding flow.
- **Community:** Socket.IO global and private conversations, history, member/conversation directory, bounded text and safe image attachments, report and own-message deletion actions, typing/read events, and block/unblock APIs/UI. Private conversation membership and both directions of blocking are checked on REST and socket access. Community features require MongoDB and a running Socket.IO deployment.
- **Administration:** Database-backed admin authorization and one-time CLI bootstrap. Admin dashboard UI and routes expose aggregate counts, user management, reports, message moderation, and audit logs. Server-side role checks protect every admin route; role/verified changes and moderation are audited.
- **Delivery automation:** Backend CI, Android debug/release APK and AAB artifact steps, and Flutter Web build/Pages workflows are defined. No repository signing credentials are included. Pages deployment is restricted to `main`; PR and arena branches can run the web build without deployment.

## Incomplete or unverified

- Flutter/Dart SDK is unavailable in this environment. `flutter pub get`, `flutter analyze`, `flutter test`, debug/release APK, AAB, and Web builds have **not** been validated locally. Their workflow definitions are not evidence that those jobs pass.
- No live MongoDB/Atlas, Google OAuth project, NexaDev service, production sockets, hosting, or GitHub Pages deployment was exercised. Configure actual origins, credentials, and provider settings and test them before launch.
- The external NexaDev response schema has not been checked against a live service. The proxy passes through upstream data; clients defensively normalize expected catalog structures, but provider-side schema changes remain an integration risk.
- Android store signing and publishing are not configured. CI artifacts are unsigned/release-configured build outputs, not store-ready signed releases.
- User uploads are not backed by an object-storage service; chat images are size- and type-limited data URLs in MongoDB and are intentionally limited to small attachments. There is no video hosting or content-rights verification.
- XP is based on client-reported progress, not trusted playback telemetry. Apply abuse controls before attaching value to XP.
- Operational alerting, data retention, moderation staffing, privacy/compliance review, and production scaling have not been completed.

## Validation record

On the current working tree, `npm ci`, `npm run build`, `npm run lint`, `npm test` (4 files, 16 tests), and `npm audit --audit-level=moderate` passed; the audit reported 0 vulnerabilities. `git diff --check` passed. Flutter and Dart executables are absent from this environment, so `flutter pub get`, `flutter analyze`, `flutter test`, debug/release APK, AAB, and Web builds were not run. Never interpret source presence or CI configuration as a successful build/deployment.
