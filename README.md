# Erydu Flutter application

Flutter client for Erydu's school, language-learning, chat, adventure, and study experiences. This repository is the **client**, not the Node.js backend, React learner site, or admin dashboard.

## Project map

| Area | Responsibility |
|---|---|
| `lib/main.dart` | Application bootstrap and Provider dependency composition |
| `lib/app.dart` | Root app, localization/theme, navigation and authentication gate |
| `lib/core/api/` | Central Dio API client and API error types |
| `lib/core/auth/` | Login, account identity, secure session token storage |
| `lib/core/db/` | Offline SQLite implementations and web stubs |
| `lib/features/school/` | School course models, service/repository, UI and offline sync |
| `lib/features/adventure/` | Adventure UI, state and offline sync |
| `lib/screens/learning/` | Language course screens, lesson exercise flows |
| `lib/providers/` | App-wide Provider/ChangeNotifier state |
| `lib/theme/`, `lib/widgets/` | Theme tokens and shared UI |
| `test/` | Unit, widget, content parity, and offline behavior tests |

See [docs/architecture.md](docs/architecture.md) for lifecycle and security boundaries, [docs/offline-replay-assessment.md](docs/offline-replay-assessment.md) for the backend retry assessment, and [docs/release-verification.md](docs/release-verification.md) for native release gates.

## Local development

Requirements: Flutter 3.47.7 (Dart 3.13.5), Android SDK/Xcode appropriate to the target, and approved Firebase platform configuration supplied separately. Do not commit signing keys or local Firebase configuration.

```bash
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter run
```

Flutter release builds use standard target-specific build commands and code-signing credentials stored **outside the repository**. This project uses the remote Erydu API by default; never use a production account for destructive testing.

## Environment configuration

By default the app communicates with the production Erydu API. Staging builds can set the following compile-time values without changing source:

- `ERYDU_API_BASE_URL`: API origin and path (default `https://realtime.erydu.com/api`)
- `ERYDU_MEDIA_BASE_URL`: media API origin and path (same default)
- `ERYDU_ASSET_ORIGIN`: static media origin (default `https://realtime.erydu.com`)

Example:

```bash
flutter run --dart-define=ERYDU_API_BASE_URL=https://staging.example.org/api
```

The example requires an actual staging API; it does not create one. Never pass API secrets via `--dart-define`: Flutter client constants are extractable from builds.

## Account and offline safeguards

Authenticated bearer tokens are held in platform secure storage, with a one-time migration from older SharedPreferences entries. Other settings may still use SharedPreferences. The offline write queue records an account owner and prevents replay under a different account. Old queued school/adventure writes that cannot be attributed to a user are deliberately left for manual reconciliation, not silently deleted.

See [docs/architecture.md](docs/architecture.md) for release prerequisites, migration behavior, backend-dependent idempotency requirements, and pending verification.

## Continuous integration

`.github/workflows/flutter-quality.yml` runs dependency resolution, static analysis, unit/widget tests, and a release web compilation for changes to Flutter source. Platform-signed iOS/Android releases still require separate signing and device verification.

## Working practices

Consult [AGENTS.md](AGENTS.md) before changing code. Preserve existing visual appearance, authored lessons, translations, assets, account data, and API contracts. Keep secrets out of Git. Use feature branches and review/test changes before merging. Back up the current branch before large changes.

## Limitations

This client repository cannot establish whether the backend enforces idempotency, token revocation, entitlement rules, or push unregister semantics. Verify those server behaviors separately, read-only, before claiming an end-to-end security guarantee. Native-device testing and signed mobile release builds are additional gates.
