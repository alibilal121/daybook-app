# Offline replay and backend idempotency assessment

**Date:** 2026-10-17
**Scope:** Read-only inspection of `alibilal121/erydu-api` plus changes in the Flutter `daybook-app` hardening branch. No backend code, database schema, production account or live service was changed.

## Why this matters

A client can time out *after* a POST has succeeded on the server. A naïve automatic retry can award XP twice, claim a quest twice, or spend the same currency again. The Flutter queue records the originating account and original token and stores uncertain outcomes as preserved `failed` rows, not automatically replayed. It **does not** guarantee exactly-once processing at the server.

## Read-only endpoint assessment

| Flutter operation | Backend file / code | Retry decision |
|---|---|---|
| `school/block_answer` | `services/school/studentService.js::saveBlockAnswer` uses `ON DUPLICATE KEY UPDATE` keyed by user+lesson+block | Safe to repeat for the same answer |
| `school/log_attempt` | `services/school/studentService.js::logAttempt` generates a new UUID, inserts a new attempt, updates mastery and SRS | Unsafe without server idempotency |
| `school/finish_lesson` | `routes/school/curriculumPublicRoutes.js` upserts completion but also writes learning events, activity and streak side effects | Hold uncertain results for reconciliation |
| `adventure/avatar_select` | `services/adventure/adventureService.js::Avatars.selectBase` upserts chosen base | Safe to repeat same selection |
| `adventure/avatar_equip` | `services/adventure/adventureService.js::Avatars.equip` updates equipped IDs | Safe to repeat same equipment |
| `adventure/avatar_buy` | `services/adventure/adventureService.js::Avatars.buyCosmetic` performs a prior ownership check, charges XP/gems, then stores ownership | Not transactionally exactly-once; hold uncertain results |
| `adventure/quest_claim` | `services/adventure/questService.js::claimQuest` may grant rewards before persisting the claimed status | Hold uncertain results |
| `adventure/progress_advance` | `services/adventure/adventureService.js::Progress.advance` increments steps and may award gate/unlock XP | Hold uncertain results |
| `learning/submit_answer` | `routes/learningRoutes.js` grades and responds without writing progress | Safe to repeat the same answer |
| `learning/save_attempt:lesson` | `routes/learningRoutes.js` upserts a current attempt row | Safe to repeat the same attempt snapshot |
| `learning/complete_lesson` | `routes/learningRoutes.js` uses a transaction and `alreadyDone` logic, but also has integrations outside the primary row | Conservative: hold uncertain results pending full end-to-end verification |

**The categories above describe the inspected source, not a live-service certification.** The deployed backend may differ. Never assume an HTTP status of 5xx means nothing was committed.

## Flutter safeguards in this branch

- `OfflineWritePolicy.canRetry` is a narrow allowlist grounded in the server code above.
- When a known-offline operation has never been sent, it starts as `pending` and can be replayed once under its originating account.
- If a response is lost after a request was attempted, operations outside the safe list are retained as `failed` with a reconciliation message.
- If the process dies while a request is `syncing`, only safely repeatable operations return to `pending`.
- `expectedSessionToken` prevents older in-flight writes from being queued after logout/account switching.
- Account ownership prevents a different user from draining existing writes; ambiguous legacy rows are retained, not attributed to a guess.
- Adventure cached progress/inventory/avatar data now use `user:<id>:<key>` keys. Old unowned rows are retained but never served across accounts.
- Chat messages use separate `daybook_chat_user_<id>.db` files; old `daybook_chat.db` is kept as a read-only legacy artifact, not auto-assigned.

## How to reconcile (without deleting data)

1. Work on a **backup copy** of the affected phone's app-container data. Do not reset or clear an offline database in production.
2. Identify the account owner and inspect `pending_writes` rows with `status='failed'` or `owner_user_id IS NULL`. Avoid printing the raw answer/chat content unnecessarily.
3. Read the server's authoritative lesson completion, school answer/attempt, avatar ownership, inventory, quest status and reward ledger for the **same account**.
4. If the operation already succeeded, confirm the local row is resolved without re-posting it. If it clearly did not succeed, use an explicitly reviewed recovery action. Do not manually edit reward tables just to hide discrepancies.
5. For old unowned chat data, require an account identity backed by verified device history before exporting/importing unsent messages. An account-independent legacy SQLite file is never safe to attach to the newest login automatically.

## Backend work needed for true end-to-end guarantees

A production-ready long-term design should accept stable per-operation idempotency keys, store a request/result ledger atomically with the business mutation, and return the original result on retries. Purchase, reward, progress and quest operations also need transactional locking/unique constraints. These improvements **require separate backend authorization** and have not been applied.

## Further verification

Before merging for release, compare the deployed backend SHA with the inspected revision and execute integration tests against a **staging** server with disposable accounts. Real-device airplane-mode, timeout, app-kill and account-switch tests should verify both no duplicate rewards and no lost offline progress.
