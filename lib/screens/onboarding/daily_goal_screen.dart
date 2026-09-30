import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/audio/sound_service.dart';
import '../../providers/locale_provider.dart';
import '../../providers/prefs_provider.dart';
import '../../widgets/db/db.dart';
import 'onboarding_steps.dart';

/// Last onboarding step: pick a daily goal. Saving it also marks onboarding as
/// complete (`PrefsProvider.setDailyGoal`), which is what lets the app leave the
/// onboarding flow.
class DailyGoalScreen extends StatefulWidget {
  const DailyGoalScreen({
    super.key,
    this.onComplete,
    this.stepIndex,
    this.stepCount,
    this.onBack,
  });

  final VoidCallback? onComplete;
  final int? stepIndex;
  final int? stepCount;
  final VoidCallback? onBack;

  @override
  State<DailyGoalScreen> createState() => _DailyGoalScreenState();
}

class _DailyGoalScreenState extends State<DailyGoalScreen> {
  int _selected = 10;
  bool _saving = false;

  // minutes -> label, emoji, XP (matches UserPrefs.targetXp)
  static const _goals = <_GoalOption>[
    _GoalOption(5, '🌱', 'Casual', 'خفيف', 30),
    _GoalOption(10, '📚', 'Regular', 'منتظم', 50),
    _GoalOption(15, '🎯', 'Serious', 'جاد', 80),
    _GoalOption(20, '🔥', 'Intense', 'مكثّف', 100),
    _GoalOption(30, '⚡', 'Insane', 'استثنائي', 150),
  ];

  Future<void> _save() async {
    setState(() => _saving = true);
    sfx('tap');
    final ok = await context.read<PrefsProvider>().setDailyGoal(_selected);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      sfx('finish');
      widget.onComplete?.call();
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } else {
      final isAr = context.read<LocaleProvider>().locale.languageCode == 'ar';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr
              ? 'تعذّر الحفظ، حاول مرة أخرى'
              : 'Could not save. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';

    return OnboardingStepScaffold(
      stepIndex: widget.stepIndex,
      stepCount: widget.stepCount,
      title: isAr ? 'كم تريد أن تتعلم كل يوم؟' : 'How much do you want to learn?',
      subtitle: isAr
          ? 'سنذكّرك يوميًا. يمكنك تغيير الهدف في أي وقت.'
          : "We'll remind you daily. You can change this any time.",
      primaryLabel: isAr ? 'ابدأ التعلم' : "Let's go",
      onPrimary: _saving ? null : _save,
      loading: _saving,
      onBack: _saving ? null : widget.onBack,
      child: Column(
        children: [
          for (final g in _goals)
            OnboardingOption(
              leading: Text(g.emoji, style: const TextStyle(fontSize: 30)),
              title: isAr ? g.labelAr : g.labelEn,
              subtitle: isAr
                  ? '${g.minutes} دقائق يوميًا · ${g.xp} نقطة خبرة'
                  : '${g.minutes} min / day · ${g.xp} XP',
              selected: _selected == g.minutes,
              onTap: () {
                sfx('tap');
                setState(() => _selected = g.minutes);
              },
            ),
        ],
      ),
    );
  }
}

class _GoalOption {
  const _GoalOption(
      this.minutes, this.emoji, this.labelEn, this.labelAr, this.xp);
  final int minutes;
  final String emoji;
  final String labelEn;
  final String labelAr;
  final int xp;
}
