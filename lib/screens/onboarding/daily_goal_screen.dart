import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/audio/sound_service.dart';
import '../../providers/prefs_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../core/i18n/l10n.dart';

class DailyGoalScreen extends StatefulWidget {
  final VoidCallback? onComplete;
  const DailyGoalScreen({super.key, this.onComplete});

  @override
  State<DailyGoalScreen> createState() => _DailyGoalScreenState();
}

class _DailyGoalScreenState extends State<DailyGoalScreen> {
  int _selected = 10;
  bool _saving = false;

  List<_GoalOption> get _goals => [
    _GoalOption(
        minutes: 5,
        label: context.t('ui.casual'),
        subtitle: context.t('ui.5_min_day'),
        icon: '🌱',
        xp: 30),
    _GoalOption(
        minutes: 10,
        label: context.t('setup.goal50'),
        subtitle: context.t('ui.10_min_day'),
        icon: '📚',
        xp: 50),
    _GoalOption(
        minutes: 15,
        label: context.t('setup.goal100'),
        subtitle: context.t('ui.15_min_day'),
        icon: '🎯',
        xp: 80),
    _GoalOption(
        minutes: 20,
        label: context.t('setup.goal200'),
        subtitle: context.t('ui.20_min_day'),
        icon: '🔥',
        xp: 100),
    _GoalOption(
        minutes: 30,
        label: context.t('ui.insane'),
        subtitle: context.t('ui.30_min_day'),
        icon: '⚡',
        xp: 150),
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
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.could_not_save_try_again'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: wide ? 60 : 24, vertical: 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),
                            const Center(
                                child: EryduArt('target',
                                    size: 95, fallback: '🎯')),
                            const SizedBox(height: 16),
                            Text(
                              context.t('ui.how_much_do_you_want_to_learn'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                height: 1.15,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.t(
                                  'auto.well_remind_you_daily_change_anytime'),
                              textAlign: TextAlign.center,
                              style: AppText.body(p.slate),
                            ),
                            const SizedBox(height: 32),
                            ..._goals.map((g) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _GoalCard(
                                    option: g,
                                    selected: _selected == g.minutes,
                                    onTap: () {
                                      sfx('tap');
                                      setState(() => _selected = g.minutes);
                                    },
                                  ),
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                      wide ? 60 : 24, 12, wide ? 60 : 24, 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                        top: BorderSide(color: AppColors.neutral200, width: 2)),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: DuoButton(
                        label: _saving
                            ? context.t('settings.saving')
                            : context.t('common.continue'),
                        onPressed: _saving ? null : _save,
                        variant: DuoButtonVariant.secondary,
                        size: DuoButtonSize.lg,
                        fullWidth: true,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GoalOption {
  final int minutes;
  final String label;
  final String subtitle;
  final String icon;
  final int xp;
  const _GoalOption({
    required this.minutes,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.xp,
  });
}

class _GoalCard extends StatelessWidget {
  final _GoalOption option;
  final bool selected;
  final VoidCallback onTap;
  const _GoalCard(
      {required this.option, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final border = selected ? AppColors.green : AppColors.neutral200;
    final bg =
        selected ? AppColors.green.withValues(alpha: 0.08) : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            top: BorderSide(color: border, width: 2),
            left: BorderSide(color: border, width: 2),
            right: BorderSide(color: border, width: 2),
            bottom: BorderSide(color: border, width: 4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: EryduBadgeIcon(option.icon, size: 41)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: AppColors.neutral700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('ui.xp_113fda', {'v0': (option.subtitle).toString(), 'v1': (option.xp).toString()}),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.neutral500),
                  ),
                ],
              ),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? AppColors.green : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: border, width: 2),
              ),
              child: selected
                  ? const Icon(LucideIcons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
