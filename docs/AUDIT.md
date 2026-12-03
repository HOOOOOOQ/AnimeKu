# Repository audit checklist — 2026-12-03

Audit performed before implementation changes on branch `arena/8d8e5b9b-animeku`, based on `fb0817e73bbfe75c4b96eed18e9f4721b809e13a` (`main`). Working tree was clean at audit start.

Legend: **Working foundation** = source and offline tests support it; **Partial** = there is code but important UI, integration, or verification is absent; **Missing** = no implementation found; **Blocked** = cannot verify in this environment.

## Baseline feature checklist

| Area | Audit result | Evidence / gap |
|---|---|---|
| Repository preservation | Working foundation | Existing Flutter/backend/docs/workflows and `.env.example` are present; no rewrite needed. |
| NexaDev proxy | Partial | Search/details/stream/list/schedule proxy routes exist. Upstream response was never queried in this environment; parser/API shape and schedule cache cases need hardening. |
| Flutter browse/search/details/schedule | Partial | Pages, debounced search/local history, paged list, details/player/schedule source exist. Flutter SDK unavailable; compilation and tests cannot be verified. |
| Favorites/watch history/continue watching | Partial | Favorites and history endpoints/screens exist; no continue-watching home shelf, watch progress is not wired from the player, no history pagination UI. |
| Google authentication/sessions | Partial | Backend verifies Google ID tokens and rotates/revokes hashed refresh tokens; client can sign in and refresh library calls. No live OAuth config, app-wide session state, or end-to-end test. |
| Member profile/editor/level | Partial | Public profile API and transactional XP ledger/title calculation exist; profile UI/editor, badge animations, XP history UI, and watched-progress validation are missing. Client-reported progress is not proof of playback. |
| Chat | Partial | Authenticated global text chat, persisted history, socket message creation and access-checked private-conversation primitives exist. No private-chat UI, user block, notification flow, typing/read UI, or attachment storage. |
| Admin | Partial | DB-backed RBAC, bootstrap CLI, moderation/user/report/audit REST endpoints exist. No admin dashboard UI, action confirmation UI, active-user definition lacks presence semantics, and endpoint tests are absent. |
| MongoDB | Partial | User/anime/history/favorites/message/conversation/notification/report/audit/XP models and indexes exist. No live MongoDB connection tested; notification routes absent. |
| GitHub Actions | Partial | Backend CI and web/release build workflows exist. Android workflow has release APK/AAB only (no debug APK); Pages deploy only runs from `main`; platform runner files are generated at workflow time. No Actions run was inspected. |
| Documentation | Partial | Setup and limitations are documented. README's claimed **7** passing backend tests is stale: actual baseline is **13**. |
| Test evidence | Working foundation / blocked | `npm ci`, build, typecheck-based `lint`, 13 Vitest tests, and moderate npm audit pass locally. Flutter commands stop immediately because `flutter` is not installed. MongoDB/Google/upstream/socket/deployment are not integration-tested. |

## Correctness and security issues found for follow-up

- Flutter player does not report progress/history to the authenticated backend; therefore continue watching and XP are not connected to playback.
- Socket handlers do not re-check account suspension after the handshake; async read/typing handlers do not have consistent error acknowledgement/logging.
- Conversation creation can race into duplicate two-member conversations; no deterministic unique conversation key exists.
- User block, notification, attachment, member editing, and app-facing admin routes are missing or not wired to Flutter.
- GitHub Actions does not build an Android debug APK, and README baseline test count is inaccurate.
- No Flutter analyzer/test/build result, provider integration result, APK/AAB/Web artifact, or deployment result exists. Do not describe those as passed.

This checklist captures the pre-change baseline; later work has added many of the missing client/backend paths described above. It is intentionally not a current feature-status assertion. See [implementation status and validation](IMPLEMENTATION.md) for the post-audit status. Items should only be marked complete after relevant tests or a clearly documented external integration check.
