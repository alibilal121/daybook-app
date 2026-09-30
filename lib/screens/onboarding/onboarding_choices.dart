import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// What the new user wants to do with the app. Drives which onboarding steps
/// are shown (language + level, school grade, or both).
enum OnboardingPurpose { languages, school, both }

extension OnboardingPurposeX on OnboardingPurpose {
  bool get wantsLanguages => this != OnboardingPurpose.school;
  bool get wantsSchool => this != OnboardingPurpose.languages;
}

/// A self-assessed level for the chosen language. The ids are stored locally
/// (`learning_level`) and used to pick the first course that fits.
class LearnLevel {
  const LearnLevel({
    required this.id,
    required this.emoji,
    required this.cefr,
    required this.courseLevels,
    required this.titleEn,
    required this.titleAr,
    required this.subEn,
    required this.subAr,
  });

  final String id;
  final String emoji;

  /// Shown as a small badge, e.g. "A1".
  final String cefr;

  /// Lower-case `Course.level` values that match this level, best first.
  final List<String> courseLevels;
  final String titleEn;
  final String titleAr;
  final String subEn;
  final String subAr;

  static const beginner = LearnLevel(
    id: 'beginner',
    emoji: '🌱',
    cefr: 'A1',
    courseLevels: ['beginner', 'a1'],
    titleEn: "I'm brand new",
    titleAr: 'أنا مبتدئ تمامًا',
    subEn: 'I know nothing yet. Start from zero.',
    subAr: 'لا أعرف شيئًا بعد. ابدأ معي من الصفر.',
  );
  static const elementary = LearnLevel(
    id: 'elementary',
    emoji: '📗',
    cefr: 'A2',
    courseLevels: ['elementary', 'a2', 'beginner'],
    titleEn: 'I know a few words',
    titleAr: 'أعرف بعض الكلمات',
    subEn: 'I can say hello and use simple phrases.',
    subAr: 'أستطيع إلقاء التحية واستخدام جمل بسيطة.',
  );
  static const intermediate = LearnLevel(
    id: 'intermediate',
    emoji: '📘',
    cefr: 'B1',
    courseLevels: ['intermediate', 'b1', 'elementary'],
    titleEn: 'I can have a conversation',
    titleAr: 'أستطيع إجراء محادثة',
    subEn: 'I talk about everyday things, with some mistakes.',
    subAr: 'أتحدث عن أمور الحياة اليومية مع بعض الأخطاء.',
  );
  static const advanced = LearnLevel(
    id: 'advanced',
    emoji: '🚀',
    cefr: 'B2+',
    courseLevels: ['advanced', 'b2', 'c1', 'intermediate'],
    titleEn: 'I am quite fluent',
    titleAr: 'أتقن اللغة تقريبًا',
    subEn: 'I want to polish and go further.',
    subAr: 'أريد أن أصقل لغتي وأتقدم أكثر.',
  );

  static const all = <LearnLevel>[beginner, elementary, intermediate, advanced];
}

/// Everything the new user picked during onboarding. Kept in memory only;
/// it is saved step by step (language/level/school) and the final
/// `onboardingComplete` flag is still written by `DailyGoalScreen`.
class OnboardingChoices {
  OnboardingPurpose? purpose;
  String? language;
  LearnLevel? level;
  bool schoolSaved = false;
}

/// Flag emoji per language name, as used by the course list.
const onboardingFlags = <String, String>{
  'Chinese': '🇨🇳',
  'Mandarin': '🇨🇳',
  'Spanish': '🇪🇸',
  'French': '🇫🇷',
  'German': '🇩🇪',
  'Italian': '🇮🇹',
  'Japanese': '🇯🇵',
  'Korean': '🇰🇷',
  'Arabic': '🇸🇦',
  'Turkish': '🇹🇷',
  'English': '🇬🇧',
  'Russian': '🇷🇺',
  'Portuguese': '🇵🇹',
  'Hindi': '🇮🇳',
};

/// Arabic names for the language list (falls back to the English name).
const onboardingLanguageAr = <String, String>{
  'Chinese': 'الصينية',
  'Mandarin': 'الصينية',
  'Spanish': 'الإسبانية',
  'French': 'الفرنسية',
  'German': 'الألمانية',
  'Italian': 'الإيطالية',
  'Japanese': 'اليابانية',
  'Korean': 'الكورية',
  'Arabic': 'العربية',
  'Turkish': 'التركية',
  'English': 'الإنجليزية',
  'Russian': 'الروسية',
  'Portuguese': 'البرتغالية',
  'Hindi': 'الهندية',
};

/// Icon used on the "what do you want to do" cards.
const onboardingPurposeIcons = <OnboardingPurpose, IconData>{
  OnboardingPurpose.languages: LucideIcons.languages,
  OnboardingPurpose.school: LucideIcons.graduationCap,
  OnboardingPurpose.both: LucideIcons.sparkles,
};
