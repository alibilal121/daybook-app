import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../core/audio/sound_service.dart';
import '../../widgets/gamification/achievement_toast.dart';
import '../../widgets/gamification/level_up_overlay.dart';
import '../../widgets/chat/share_result_button.dart';
import '../../core/i18n/l10n.dart';

class ResultScreen extends StatefulWidget {
  final String lessonId;
  final int xpEarned;
  final bool offlinePending;
  final int correctCount;
  final int totalCount;
  final String lessonTitle;
  final String? unitTitle;
  final int bestCombo;
  final bool leveledUp;
  final int levelBefore;
  final int levelAfter;
  final List<Map<String, dynamic>> newAchievements;

  const ResultScreen({
    super.key,
    required this.lessonId,
    required this.xpEarned,
    this.offlinePending = false,
    required this.correctCount,
    required this.totalCount,
    required this.lessonTitle,
    this.unitTitle,
    this.bestCombo = 0,
    this.leveledUp = false,
    this.levelBefore = 1,
    this.levelAfter = 1,
    this.newAchievements = const [],
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _showLevelUp = false;
  final List<Map<String, dynamic>> _queue = [];
  Map<String, dynamic>? _currentToast;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LearningProvider>().loadProgress(force: true);
      context.read<LearningProvider>().loadDailyGoal();
      context.read<GamificationProvider>().loadSummary(force: true);
      _startCelebrations();
    });
  }

  void _startCelebrations() {
    if (widget.leveledUp) {
      sfx('level_up');
      setState(() => _showLevelUp = true);
    } else {
      _startAchievements();
    }
  }

  void _startAchievements() {
    _queue.clear();
    _queue.addAll(widget.newAchievements);
    _showNextToast();
  }

  void _showNextToast() {
    if (_queue.isEmpty) return;
    sfx('achievement');
    setState(() => _currentToast = _queue.removeAt(0));
  }

  void _onToastDismiss() {
    setState(() => _currentToast = null);
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) _showNextToast();
    });
  }

  void _onLevelUpContinue() {
    setState(() => _showLevelUp = false);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _startAchievements();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accuracy = widget.totalCount > 0
        ? (widget.correctCount / widget.totalCount * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Stack(
          children: [
            Consumer2<LearningProvider, GamificationProvider>(
              builder: (context, lp, gp, _) {
                final nextLesson = lp.nextLessonAfter(widget.lessonId);
                final goal = lp.dailyGoal;
                final summary = gp.summary;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? DbSpace.x10 : DbSpace.x6,
                        vertical: wide ? DbSpace.x10 : DbSpace.x6,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: DbSpace.x2),
                              const Text('🎉',
                                  style: TextStyle(fontSize: 72),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: DbSpace.x3),
                              Text(
                                context.t('learn.lessonComplete'),
                                textAlign: TextAlign.center,
                                style: DbType.heading.copyWith(color: c.text),
                              ),
                              const SizedBox(height: DbSpace.x2),
                              Text(
                                widget.lessonTitle,
                                textAlign: TextAlign.center,
                                style: DbType.body.copyWith(color: c.textMuted),
                              ),
                              const SizedBox(height: DbSpace.x4),
                              if (widget.offlinePending) ...[
                                DbCard(
                                  color: c.info.withValues(alpha: 0.07),
                                  borderColor: c.info.withValues(alpha: 0.3),
                                  padding: const EdgeInsets.all(DbSpace.x4),
                                  child: Row(children: [
                                    Icon(LucideIcons.cloudOff,
                                        color: c.info, size: 21),
                                    const SizedBox(width: DbSpace.x3),
                                    Expanded(
                                        child: Text(
                                      Localizations.localeOf(context)
                                                  .languageCode ==
                                              'ar'
                                          ? 'حُفظ تقدمك على الجهاز. ستتم مزامنته عند عودة الاتصال، وستظهر نقاط الخبرة بعدها.'
                                          : context.t('ui.saved_on_this_device_progress_will_sync_when_you_reconnect_xp_update'),
                                      style: DbType.caption
                                          .copyWith(color: c.text),
                                    )),
                                  ]),
                                ),
                                const SizedBox(height: DbSpace.x4),
                              ],
                              const SizedBox(height: DbSpace.x4),
                              Row(
                                children: [
                                  Expanded(
                                    child: _StatTile(
                                      icon: '⭐',
                                      value: '+${widget.xpEarned}',
                                      label: context.t('game.xp'),
                                      color: c.warning,
                                    ),
                                  ),
                                  const SizedBox(width: DbSpace.x3),
                                  Expanded(
                                    child: _StatTile(
                                      icon: '🎯',
                                      value: '$accuracy%',
                                      label:
                                          '${widget.correctCount}/${widget.totalCount}',
                                      color: c.success,
                                    ),
                                  ),
                                  const SizedBox(width: DbSpace.x3),
                                  Expanded(
                                    child: _StatTile(
                                      icon: '🔥',
                                      value: 'x${widget.bestCombo}',
                                      label: context.t('game.combo'),
                                      color: c.danger,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: DbSpace.x8),
                              if (summary != null)
                                DbCard(
                                  color: c.primarySubtle,
                                  borderColor: c.primary,
                                  padding: const EdgeInsets.all(DbSpace.x4 + 2),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            context.t('ui.level', {'v0': (summary.level).toString()}),
                                            style: DbType.titleLg.copyWith(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: c.text,
                                            ),
                                          ),
                                          Text(
                                            context.t('ui.xp_a3f5c9', {'v0': (summary.xpInLevel).toString(), 'v1': (summary.xpForLevel).toString()}),
                                            style: DbType.label.copyWith(
                                              color: c.textMuted,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: DbSpace.x3),
                                      ClipRRect(
                                        borderRadius: DbRadius.rPill,
                                        child: LinearProgressIndicator(
                                          value: summary.levelProgress,
                                          minHeight: 10,
                                          backgroundColor: c.surface,
                                          valueColor:
                                              AlwaysStoppedAnimation(c.primary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (goal != null) ...[
                                const SizedBox(height: DbSpace.x3),
                                DbCard(
                                  color: c.warning.withValues(alpha: 0.1),
                                  borderColor: c.warning.withValues(alpha: 0.4),
                                  padding: const EdgeInsets.all(DbSpace.x4 + 2),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            goal.isComplete
                                                ? context.t(
                                                    'auto.daily_goal_complete')
                                                : context.t('auto.daily_goal'),
                                            style: DbType.titleLg.copyWith(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: c.text,
                                            ),
                                          ),
                                          Text(
                                            context.t('ui.xp_a3f5c9', {'v0': (goal.currentXp).toString(), 'v1': (goal.targetXp).toString()}),
                                            style: DbType.label.copyWith(
                                              color: c.textMuted,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: DbSpace.x3),
                                      ClipRRect(
                                        borderRadius: DbRadius.rPill,
                                        child: LinearProgressIndicator(
                                          value: goal.xpProgress,
                                          minHeight: 10,
                                          backgroundColor: c.surface,
                                          valueColor: AlwaysStoppedAnimation(
                                            goal.isComplete
                                                ? c.success
                                                : c.warning,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: DbSpace.x8),
                              ShareResultButton(
                                payload: {
                                  'kind': 'lesson',
                                  'title': widget.lessonTitle,
                                  'score': widget.correctCount,
                                  'total': widget.totalCount,
                                  'lessonId': widget.lessonId,
                                  'url': '/app/learn/lesson/${widget.lessonId}',
                                  'message':
                                      'I scored ${widget.correctCount}/${widget.totalCount} on ${widget.lessonTitle}!',
                                },
                              ),
                              const SizedBox(height: DbSpace.x3),
                              DbButton(
                                label: context.t('learn.continue'),
                                variant: DbButtonVariant.secondary,
                                size: DbButtonSize.lg,
                                expand: true,
                                onPressed: () {
                                  if (nextLesson != null) {
                                    Navigator.pushReplacementNamed(
                                      context,
                                      '/exercise',
                                      arguments: {
                                        'lessonId': nextLesson.id,
                                        'lessonTitle': nextLesson.title,
                                        'unitTitle': widget.unitTitle,
                                      },
                                    );
                                  } else {
                                    Navigator.of(context)
                                        .popUntil((route) => route.isFirst);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            if (_showLevelUp)
              Positioned.fill(
                child: LevelUpOverlay(
                  levelBefore: widget.levelBefore,
                  levelAfter: widget.levelAfter,
                  onContinue: _onLevelUpContinue,
                ),
              ),
            if (_currentToast != null)
              AchievementToast(
                key: ValueKey(_currentToast!['id']),
                icon: _currentToast!['icon'] ?? '🏆',
                name: _currentToast!['name'] ?? context.t('auto.achievement'),
                description: _currentToast!['description'] as String?,
                xpReward: (_currentToast!['xpReward'] as num?)?.toInt() ?? 0,
                onDismiss: _onToastDismiss,
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: DbSpace.x4 + 2, horizontal: DbSpace.x3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: DbRadius.rXl,
        border: Border.all(color: color, width: 1.6),
      ),
      child: Column(
        children: [
          EryduBadgeIcon(icon, size: 32),
          const SizedBox(height: DbSpace.x2),
          Text(
            value,
            style: DbType.titleLg.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DbType.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: c.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
