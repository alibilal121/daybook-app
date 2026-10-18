# Flutter release verification checklist

This checklist is for Erydu's Flutter app. Automated checks and unsigned builds do **not** certify a production release.

## Automated gates

Run on the candidate commit (without changing the live backend):

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub
flutter build ios --simulator --no-codesign
flutter build apk --debug
```

The existing GitHub quality workflow independently runs analysis, all tests, and a web release build. Require a green workflow on the exact review commit. Signing and any distribution are separate actions requiring release credentials and explicit authorization.

## Personal-team iOS Debug signing

The `Runner/Runner.entitlements` file for **Debug** intentionally omits
`aps-environment`: Apple's free/personal development team cannot provision
Push Notifications. Requesting APNs causes `flutter run` to fail codesigning
before login can be tested. Native secure storage still links and can use the
Keychain without APNs. `RunnerRelease.entitlements` for Release/Profile
retains the push entitlement for a properly provisioned distribution team.
Push on a personal-team debug build is not a supported QA signal.

If a new Flutter plugin was added while `flutter run` was already active,
perform a full native rebuild and in-place reinstall, **not only hot restart**,
to avoid `MissingPluginException`. Do not uninstall the user's app, as that
would destroy its sandbox data.

## Safe native-device test setup

A wireless iPhone is detectable from the development Mac. **Do not install over the production app** with bundle ID `com.erydu.book`: this risks altering the user's persisted profile, downloaded lessons and queued work. Use a separately signed testing identifier and a disposable/staging backend account, or a disposable test device with a fully verified backup. Do not expose Firebase keys in Git.

Real-device test matrix (not completed automatically):

| Area | Required test |
|---|---|
| Password + Google/Apple login | Valid credentials, invalid credentials, canceled social login, fresh install |
| Two-factor authentication | Prompt, invalid TOTP, valid TOTP, backup code |
| Secure token migration | Upgrade existing install and confirm legacy preference deleted **after** secure store write |
| Secure storage unavailable | Simulate locked Keychain and confirm no old session gets restored after logout |
| Logout + account switch | Chat socket disconnects, push route/notifications reset, old chat and adventure cache never render |
| Interrupted request | Kill app during safe and unsafe operations; check retry/quarantine and no duplicate reward |
| Offline school lessons | Block answers, attempted finish, downloaded content lease and reauthentication |
| Language learning | Offline attempt save, answer submission, completion, daily limit and streak reconciliation |
| Adventure purchases and quests | Simulate lost response; verify reward ledger is not replayed without server assurance |
| Chat | Queue messages offline under A, switch to B, switch back to A, inspect legacy unowned archive separately |
| Chat drafts | Save a draft under A, sign in as B with the same conversation ID, verify no draft leak; confirm old owner resumes only their draft |
| Arabic/English and RTL | Navigation, dashboard, lesson WebView, accessibility 200% text size, screen readers |
| Push | Register device, logout/unregister, login as another account, notification tap route |
| App resume | Background/foreground, low-memory restart, missed network connection and socket reconnect |
| Apple signed release | Provisioning, Keychain accessibility groups, APNs production entitlement |
| Android release | Release signing, Google services, backup flags and target SDK |

## Historical data and reconciliation

- Do not delete, overwrite, or auto-import the old shared `daybook_chat.db`.
- Do not replay `pending_writes` with NULL owners or `failed` statuses without account-specific server comparison.
- Old global `adventure_cache` rows remain stored but are not associated with any user automatically.
- An ambiguous online timeout is not the same as a known-offline write. The former may already have mutated the server and is retained for reconciliation when the operation is non-repeatable.
- See `docs/offline-replay-assessment.md` for route-level evidence and a non-destructive recovery outline.

## Production release blockers

1. Confirm backend deployment matches the reviewed code and implement/verify idempotency for purchases, quests and reward-affecting mutations.
2. Validate manually with real test devices and accounts; capture test results before approving merge.
3. Reconcile or establish a user-visible resolution path for ambiguous offline writes and unowned legacy chat messages.
4. Obtain approval for merging the Flutter PR; production publishing/deployment is **not** implied by a green CI check.
5. Third-party warning follow-up: Kotlin Gradle plugin compatibility for `app_badge_plus`, `firebase_core`, `pdfx`; WASM warning from `socket_io_common`.

## What a passing result means

Analysis/tests + unsigned iOS simulator/debug Android/web builds prove source compiles and exercised unit/widget cases pass. They do not verify real notification delivery, platform Keychain persistence on physical devices, signed packaging, server-side transaction isolation, or content entitlement behavior.
