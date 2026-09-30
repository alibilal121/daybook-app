import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/course.dart';
import '../../providers/learn_path_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/locale_provider.dart';
import 'app_intro_screen.dart';
import 'daily_goal_screen.dart';
import 'onboarding_choices.dart';
import 'onboarding_steps.dart';

/// First-run onboarding flow for brand-new users:
///
///   0. `AppLanguageStep` - the language of the app itself (Arabic / English ...)
///   1. `AppIntroScreen`  - welcome + feature tour
///   2. `PurposeStep`     - learn a language / school / both
///   3. `SchoolStep`      - grade and branch        (if school)
///   4. `LanguageStep`    - which language to learn (if learning)
///   5. `LevelStep`       - how much they know      (if learning)
///   6. `DailyGoalScreen` - daily goal, then done
///
/// Steps 2-5 can each be skipped; nothing is required. The language, level and
/// grade are saved as they are chosen (through the same providers the Learn
/// and Profile screens use). `onboardingComplete` is still persisted exactly
/// once, at the very end, inside `DailyGoalScreen._save()`, so the existing
/// `PrefsProvider.needsOnboarding` gate in `app.dart` stays the single source
/// of truth: a user who leaves the app halfway sees the flow again next launch,
/// and an existing user with `onboardingComplete == true` never reaches this.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

enum _Step { appLanguage, tour, purpose, school, language, level, goal }

class _OnboardingFlowState extends State<OnboardingFlow> {
  late _Step _step;
  final _choices = OnboardingChoices();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Ask for the app language first, so every later screen is in it.
    final languages = context.read<LocaleProvider>().languages;
    _step = languages.length > 1 ? _Step.appLanguage : _Step.tour;
  }

  /// The steps for this user, in order (the tour comes before this list).
  List<_Step> get _plan {
    final p = _choices.purpose;
    return [
      _Step.purpose,
      if (p == null || p.wantsSchool) _Step.school,
      if (p == null || p.wantsLanguages) ...[_Step.language, _Step.level],
      _Step.goal,
    ];
  }

  /// Number of steps in the progress bar (the daily goal is the last one).
  int get _count => _plan.length;
  int get _index => _plan.indexOf(_step).clamp(0, _count - 1);

  void _rebuild() => setState(() {});

  void _goTo(_Step s) => setState(() => _step = s);

  void _next() {
    final plan = _plan;
    final i = plan.indexOf(_step);
    _goTo(i >= 0 && i < plan.length - 1 ? plan[i + 1] : _Step.goal);
  }

  void _back() {
    final plan = _plan;
    final i = plan.indexOf(_step);
    if (i <= 0) {
      _goTo(_Step.tour);
    } else {
      _goTo(plan[i - 1]);
    }
  }

  /// Skipping the purpose question skips every choice step.
  void _skipAll() => _goTo(_Step.goal);

  /// A skipped language also drops the level (the language is the last choice before the goal).
  void _skipLanguage() {
    _choices.language = null;
    _choices.level = null;
    _goTo(_Step.goal);
  }

  /// Skipping the level still saves the chosen language (with the default course).
  void _skipLevel() {
    _choices.level = null;
    _saveLanguageAndLevel();
  }

  Future<void> _saveLanguageAndLevel() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _applyLearningChoices();
    } catch (e) {
      debugPrint('onboarding: saving language/level failed: $e');
      // Not fatal: the user can pick a language later from the Learn tab.
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _next();
  }

  /// Same steps as `LanguagePickerScreen._confirm`, plus the level: choose the
  /// first course of that language that fits the level.
  Future<void> _applyLearningChoices() async {
    final lang = _choices.language;
    if (lang == null) return;
    final lp = context.read<LearningProvider>();
    final pathProvider = context.read<LearnPathProvider>();

    await lp.setLearningLang(lang);

    final sameLanguage =
        lp.courses.where((c) => c.language == lang).toList();
    if (sameLanguage.isNotEmpty) {
      final wanted = _choices.level?.courseLevels ?? const <String>[];
      Course pick = sameLanguage.first;
      for (final level in wanted) {
        final match = sameLanguage
            .where((c) => c.level.toLowerCase() == level)
            .toList();
        if (match.isNotEmpty) {
          pick = match.first;
          break;
        }
      }
      await lp.setLearningCourseId(pick.id);
      try {
        await pathProvider.enroll(pick.id);
      } catch (_) {/* non-fatal, same as the language picker */}
    }

    final level = _choices.level;
    if (level != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('learning_level', level.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.appLanguage:
        return AppLanguageStep(onNext: () => _goTo(_Step.tour));
      case _Step.tour:
        return AppIntroScreen(onFinished: () => _goTo(_Step.purpose));
      case _Step.purpose:
        return PurposeStep(
          stepIndex: _index,
          stepCount: _count,
          choices: _choices,
          onChanged: _rebuild,
          onNext: _next,
          onSkip: _skipAll,
        );
      case _Step.language:
        return LanguageStep(
          stepIndex: _index,
          stepCount: _count,
          choices: _choices,
          onChanged: _rebuild,
          onNext: _next,
          onBack: _back,
          onSkip: _skipLanguage,
        );
      case _Step.level:
        return LevelStep(
          stepIndex: _index,
          stepCount: _count,
          choices: _choices,
          onChanged: _rebuild,
          onNext: _saveLanguageAndLevel,
          onBack: _back,
          onSkip: _skipLevel,
          saving: _saving,
        );
      case _Step.school:
        return SchoolStep(
          stepIndex: _index,
          stepCount: _count,
          choices: _choices,
          onChanged: _rebuild,
          onNext: _next,
          onBack: _back,
          onSkip: _next,
        );
      case _Step.goal:
        return DailyGoalScreen(stepIndex: _index, stepCount: _count, onBack: _back);
    }
  }
}
