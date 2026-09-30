import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/screens/onboarding/onboarding_choices.dart';

void main() {
  test('purpose decides which steps are shown', () {
    expect(OnboardingPurpose.languages.wantsLanguages, isTrue);
    expect(OnboardingPurpose.languages.wantsSchool, isFalse);
    expect(OnboardingPurpose.school.wantsLanguages, isFalse);
    expect(OnboardingPurpose.school.wantsSchool, isTrue);
    expect(OnboardingPurpose.both.wantsLanguages, isTrue);
    expect(OnboardingPurpose.both.wantsSchool, isTrue);
  });

  test('levels are unique, ordered, and have English and Arabic text', () {
    final ids = LearnLevel.all.map((l) => l.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids, ['beginner', 'elementary', 'intermediate', 'advanced']);
    for (final l in LearnLevel.all) {
      expect(l.courseLevels, isNotEmpty);
      expect(l.titleEn, isNotEmpty);
      expect(RegExp(r'[؀-ۿ]').hasMatch(l.titleAr), isTrue);
      expect(RegExp(r'[؀-ۿ]').hasMatch(l.subAr), isTrue);
    }
  });

  test('every language with a flag has an Arabic name', () {
    for (final k in onboardingFlags.keys) {
      expect(onboardingLanguageAr.containsKey(k), isTrue, reason: k);
    }
  });
}
