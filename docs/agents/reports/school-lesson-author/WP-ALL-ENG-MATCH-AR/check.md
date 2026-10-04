# Arabic matching presentation and pair identity

WP: WP-ALL-ENG-MATCH-AR; API issue #247.
Author: school-lesson-author; 2026-10-04.
Base: daybook-app main ddc775f6bd563011cc4d8e6e66faac9fe446cdfe.

## Result
In an Arabic interface, the matching widget can display the existing metadata.ar.options meanings. English uses canonical meanings. Target-language text, original options, correct answers and numeric pair IDs remain unchanged. Switching interface language preserves matched progress.

An entire translation bank is accepted only when it has the correct even length, nonempty string labels, unchanged target strings at even indices and distinct right-hand labels after trimming/case folding. Invalid, incomplete or ambiguous banks fall back as a whole. This helper applies only to matching, never word-order tiles or multiple-choice answers.

This branch also copies the stable pair-ID repair and its tests from my released PR #20. Original IDs survive shuffling, duplicate display strings stay separate, changing an exercise resets progress and stale rejection callbacks cannot clear a new selection. This combined PR supersedes #20; only one matching implementation needs merging.

## Checks actually run
- Scoped Flutter offline dependency resolution passed.
- Scoped flutter analyze: no issues.
- Scoped flutter test --no-pub --reporter expanded: 10 tests passed.
- Dart formatting passed for the changed files.
- Arabic widget tests used Flutter's real global localization delegates and verified RTL direction, Arabic meanings, unchanged target text and original-ID completion.
- An English/Arabic switch test verified progress was preserved.
- Pure helper tests reject incomplete/empty/changed-target/duplicate-label banks and prevent other exercise types from using these translations.
- Existing five matching identity/widget regressions remain passing.

The harness uses unchanged production Exercise, theme and sound service sources and cached production-compatible dependencies. Its reduced pubspec is not committed. The actual application already declares flutter_localizations.

## Not verified / not run
- Full application analyze and complete existing test suite: not run.
- Physical device gameplay, Android/iOS build and store release: not run.
- Authenticated API-to-widget loading and offline-cache propagation: not verified.
- Independent pronunciation, language and Arabic content review: not verified. The helper uses authored metadata; it does not certify its translation quality.
- Existing matching progress/mistake status captions remain their previous English strings; this change covers matching meanings, not complete interface translation.
- Other interface languages and nonmatching translated answer labels remain separate work.
- No course database, audio, images, learner progress or server runtime was edited.
