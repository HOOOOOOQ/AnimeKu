# Implementation notes and feature boundaries

This is a pragmatic first implementation, not a verified production launch. Its routes are real and fail explicitly when configuration or upstream services are missing; unavailable services are not replaced with fabricated catalog results.

## Implemented in this repository

- NexaDev catalog proxy for search, details, stream metadata, ongoing, completed, popular, and schedule requests. Query values are constrained and forwarded to the configured upstream. Upstream JSON is returned without reshaping. Flutter normalizes the documented anime cards and preserves schedule group names supplied by the API.
- Flutter home shelves, search with debounce and locally persisted search history, paged catalog views, detail/episode lists, schedule grouping, favorite list/history screens, adaptive navigation, and a player that only sends recognized direct media extensions to `video_player`; unknown HTTPS sources use a constrained WebView with an external-open fallback.
- Google ID-token verification on the server, MongoDB-backed users, short-lived access JWTs, hashed one-use rotating refresh tokens, secure client token storage, and refresh retry for member library calls.
- Private MongoDB watch history and favorites. An episode earns XP at 80% progress once; an Atlas transaction, a conditional history claim, and a unique XP-ledger index make retry awards idempotent. Level/title calculation happens on the server.
- Socket.IO global text messages and access-checked private conversation primitives, server-side input limits, simple message rate limiting, message history, self-delete, and report records.
- Database-checked admin authorization, one-time interactive admin bootstrap, user role/verified/ban/level management, report/message moderation endpoints, and audit logging.
- CI definitions and backend unit/build checks.

## Not implemented / not integration-verified

- No live Google OAuth, MongoDB Atlas, NexaDev API, Socket.IO deployment, email deliverability, or Android/Web release build could be verified in this environment. Configure actual origins and credentials and complete the provider setup in the deployment guide.
- Chat UI only exposes global text chat. Attachments, direct-message screens, typing/read receipts, online presence lists, notifications, and user blocking are not delivered. Backend private conversation access checks are available, but this does not constitute a complete private-chat product.
- Admin REST endpoints are present, but a complete admin dashboard UI, operational log viewer, moderation workflow UI, and database/server health diagnostics are not delivered.
- The client does not yet implement a full profile editor, profile cover upload, profile badges/level-up animation, recommendations, continue-watching dashboard, completed/ongoing incremental refresh UX beyond catalog paging, or onboarding/register forms. Registration is intentionally Google sign-in only, rather than a fake password form.
- No CDN/upload provider, media ownership guarantees, or DRM support is included. Only consume streams you are licensed to view; Animeku does not bypass DRM or download media.
- Watch progress is reported by the client and the reward is idempotent, but playback progress is not cryptographically attested by a trusted player. Do not treat this initial XP mechanism as abuse-proof or grant valuable rewards from it without a server-verifiable playback event and per-account abuse limits.
- No production Android signing credentials are supplied. CI can produce unsigned/release-configured APK and AAB artifacts; configure signing separately before store publication.

These boundaries are documented deliberately so build success and provider connectivity are not overstated.
