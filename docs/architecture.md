# Architecture, security and offline synchronization

Review date: October 17, 2026. This document describes the Flutter client code and changes on the hardening branch, not a security certification of the backend or production deployments.

## System boundary

Flutter UI and Provider state -> Dio and Socket.IO adapters -> Erydu API.

The client owns interface state, cached content, login credential storage, device push registration, and offline operation persistence. The backend remains authoritative for identities, roles, entitlements, progress, XP, answers, notifications and purchases.

### Source layout

- `lib/main.dart`: boot, Firebase setup, secure-session migration, root dependencies, cleanup hooks
- `lib/app.dart`: UI root, navigation, localization and authentication gate
- `lib/core/auth/session_token_store.dart`: secure bearer credentials
- `lib/core/api/api_client.dart`: HTTP transport, headers and centralized 401 treatment
- `lib/providers/chat_provider.dart`: WebSocket lifecycle and local chat message state
- `lib/providers/push_provider.dart`: device notification registration
- `lib/core/db/offline_local_db_native.dart`: SQLite schema v3 and queued writes
- `lib/features/school/services/school_sync_runner.dart`, `lib/features/adventure/services/adventure_sync_runner.dart`, `lib/screens/learning/services/learning_sync_runner.dart`: per-feature queue replay
- `lib/features/school/widgets/lesson_layout/`: HTML content and JavaScript-to-Flutter bridge

## Session lifecycle and secure tokens

On boot the session token store reads native secure storage. Older tokens in SharedPreferences migrate only once a secure write succeeds; the legacy preference is then deleted. API interceptors and Socket.IO read the current token from memory, not from ordinary preferences. On explicit logout, the app best-effort unregisters push while the old bearer token remains valid, deletes the token, and resets chat and other account-bound UI providers. On a 401, the rejected token is compared to the active token before invalidation.

Native storage relies on platform implementation of `flutter_secure_storage`. On macOS the legacy Keychain mode avoids forcing a shared-Keychain entitlement. Browser storage uses the plugin's WebCrypto implementation, which is experimental and does not match native threat guarantees. Test web behavior independently before relying on it for sensitive uses.

User profile JSON, course choices, and preferences still reside in SharedPreferences. Avoid placing credentials or recovery secrets in them.

## Route construction and screen decomposition

`app.dart` retains the app theme, authentication gate, startup lifecycle and navigation key. Its former inline route-switch is now in `app_route_factory.part.dart`; `generateAppRoute` preserves the exact routing branches and screen builders. The route body was compared to the previous commit with whitespace-normalized source: identical. `test/app_route_generation_test.dart` guards dashboard, login, legacy aliases and school lesson paths.

`chat_thread_screen.dart` keeps its existing `State`, its `build` method and widget composition. Its composer, attachments, message actions, conversation menu and small display helpers are split into Dart library parts. The full original `build` body is source-identical after whitespace normalization. The existing protected `State.setState` entry point is delegated through `_updateState` so library-part helpers keep normal Flutter lifecycle requirements.

## Per-account chat storage

Chat now opens `daybook_chat_user_<accountId>.db` rather than the former device-wide `daybook_chat.db`. The historic shared file is **preserved, not deleted**, because no reliable account-ownership metadata existed for it. Previously delivered chat messages can be downloaded again after login; any *unsent* messages in the legacy database require deliberate manual reconciliation rather than unsafe attribution to a different account. Subsequent offline messages remain in their respective account files when users switch accounts.

## Account-owned chat drafts

New draft keys use `chat_draft_user_<accountId>_conversation_<conversationId>`. Chat thread restore, draft persistence and chat-list preview use the authenticated account, and a draft debounce from an older session cannot write under a new session. Historic `chat_draft_<conversationId>` SharedPreferences entries are **preserved but not automatically imported**, because their owner cannot be reliably inferred from the old key format. This is a data-protection change only; message composer and list visual styling were not altered.

## Offline data and migrations

SQLite v3 adds `pending_writes.owner_user_id`, an account/status index, and a migration of older *learning* operations only when their JSON payload already identifies an account. Existing school/adventure operations without reliable owner identity keep a NULL owner and cannot be auto-replayed under any logged-in account.

New operations require an active token and a resolvable account ID. Coalescing of pending operations is scoped to their owner. Each sync runner filters by active account and ignores rejected operations; interrupted `syncing` operations are evaluated under the same owner. Only confirmed repeatable operations (avatar selection/equipment, school block-answer upserts, language answer grading and lesson-attempt snapshots) may be requeued. Uncertain non-repeatable progress, rewards, purchases and completions are marked failed with a reconciliation reason, not deleted. Online requests that time out are flagged as ambiguous at the time of queuing; an original-session-token check prevents enqueuing after an account switch.

**Important**: crash recovery is not equivalent to exactly-once semantics. An HTTP request may succeed just before the app crashes, leaving a queued write to replay. The current client stores an idempotency key locally, but the backend must enforce idempotency (or provide a reconciliation endpoint) for non-idempotent operations such as cosmetic purchase and some XP events. Do not claim duplicate-prevention for those flows until the server code is verified.

Adventure caches now also use user-scoped keys, isolating avatar, inventory and progress across account switches while retaining historical unowned cache rows. For safety, reconcile ambiguously owned historical entries manually. Do not delete user-progress databases merely because the app was upgraded. See [offline replay assessment](offline-replay-assessment.md) for the read-only backend evidence.

## Trust boundaries

- The server, not the client, decides permissions, purchases, progress awards and answer correctness.
- Local school HTML/JS requires a WebView; navigation is restricted and JavaScript main-frame redirects are blocked. The Flutter bridge is still a trusted-content boundary. Review content sanitization and origin restrictions server-side.
- Only HTTPS URLs from approved media locations should be cached as school content.
- Do not log session tokens, chat message bodies or personally identifying information in production.
- Device push registration can persist server-side when the device is offline at logout; server-side token revocation and account association must be verified.

## Quality gates

Run `flutter pub get`, `flutter analyze --no-pub`, `flutter test --no-pub`, and `flutter build web --release --no-pub` before merging. CI enforces these checks for relevant PRs. A complete native QA matrix is in [release verification](release-verification.md). Native QA must additionally exercise:

1. Password, Google and Apple login; registration; 2FA; expired sessions
2. Logout and account switching while chats and push connections are active
3. Offline lesson answers, completions, crash/restart, and reconnection
4. Multi-account database migration and cache authorization
5. Signed iOS/Android builds and real-device notification behavior
6. Arabic/English screens, RTL, accessibility sizes and WebView lessons

## Deferred decisions requiring backend read-only verification

- Are `finish_lesson`, `log_attempt`, `avatar_buy`, `quest_claim` and `progress_advance` idempotent under replay?
- Can a client safely unregister a push token while logged in, and does token revocation deactivate an older registration?
- Does the API independently verify entitlement to downloaded paid lessons?
- Are generated lesson HTML and JavaScript sanitized/trusted before being loaded into the WebView?

These questions do not authorize backend changes. Test against staging or inspect backend source before proposing an API change.

## Maintainability and remaining work

The dashboard, Today tab/extras, adventure world overlays and shared loading skeletons have been decomposed into focused Dart library parts without changing public widget types or routes. Some large stateful widgets, especially `chat_thread_screen.dart` and `app.dart`, remain candidates for incremental responsibility-based extraction with manual screenshot verification. Strict Dart inference/cast/raw-type rules are enabled for the auth and navigation modules, not flipped on globally. Add non-destructive device integration tests and signed release workflows when CI credentials and a safe test-device setup are available.
