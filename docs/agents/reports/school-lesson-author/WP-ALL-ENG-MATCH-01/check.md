# Mobile matching identity repair

WP: WP-ALL-ENG-MATCH-01; API issue #244.
Base: daybook-app main ddc775f6bd563011cc4d8e6e66faac9fe446cdfe.
Author: school-lesson-author; 2026-10-04.

## Problem and fix
The old widget compared the index of a left string in the original bank with the index of a right string in the shuffled bank. A shuffled position is not the original pair identity. Correct translations could be rejected; unrelated pairs at the same position could be accepted.

The widget now shuffles pair objects while retaining original numeric IDs. Selection, grading and matched state use IDs, so duplicate display strings stay separate. Changing exercises clears previous progress. A delayed wrong-answer callback from a previous exercise cannot clear a selection in the new exercise.

No exercise rows, canonical options, answers, audio or images changed. The web MatchingExercise already uses original pair IDs; source parity was checked.

## Checks actually run
A scoped local Flutter project used the unchanged production Exercise model, app_theme.dart and sound_service.dart with cached production-compatible dependencies (audioplayers 6.8.1, shared_preferences 2.5.5, lucide_icons_flutter 3.1.20). Only the widget, new identity model and regression test are proposed for the actual app repository; the harness pubspec is not committed.
- flutter pub get --offline: passed.
- flutter analyze in the scoped project: passed, no issues.
- flutter --no-version-check --suppress-analytics test --no-pub --reporter expanded test/matching_identity_test.dart: five tests passed.
- dart format on the three changed Dart files: passed.
- Tests cover reordered identities, duplicate strings, odd/empty banks, all correct pairs, rejected incorrect pairs, completion once, and exercise changes with a pending rejection.

An initial test invocation was interrupted during native dependency compilation; it was rerun successfully with cached dependencies and update checks disabled. A sandboxed Dart invocation failed before formatting because of restricted CPU inspection; the approved unsandboxed formatter succeeded.

## Not verified / not run
- Full application flutter analyze and entire existing test suite: not run; only the scoped project was reconstructed.
- Android/iOS build, device gameplay, store release: not run.
- Authenticated web gameplay and native/independent language review: not verified.
- This PR is not a mobile store deployment and has not been merged.
