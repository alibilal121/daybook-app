import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../core/audio/sound_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/gamification/achievement_toast.dart';
import '../../widgets/gamification/level_up_overlay.dart';
import '../../widgets/chat/share_result_button.dart';

class ResultScreen extends StatefulWidget {
  final String lessonId;
  final int xpEarned;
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
    final p = AppPalette.of(context);
    final accuracy = widget.totalCount > 0
        ? (widget.correctCount / widget.totalCount * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Consumer2<LearningProvider, GamificationProvider>(
              builder: (context, lp, gp, _) {
                final progress = lp.progress;
                final goal = lp.dailyGoal;
                final summary = gp.summary;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 40 : 24,
                        vertical: wide ? 40 : 24,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 8),
                              const Text('🎉',
                                  style: TextStyle(fontSize: 72),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              Text(
                                'Lesson complete',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  color: p.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.lessonTitle,
                                textAlign: TextAlign.center,
                                style: AppText.body(p.slate),
                              ),
                              const SizedBox(height: 32),

                              // Stats row
                              Row(
                                children: [
                                  Expanded(
                                    child: _StatTile(
                                      icon: '⭐',
                                      value: '+${widget.xpEarned}',
                                      label: 'XP',
                                      color: AppColors.amber,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _StatTile(
                                      icon: '🎯',
                                      value: '$accuracy%',
                                      label:
                                          '${widget.correctCount}/${widget.totalCount}',
                                      color: AppColors.green,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _StatTile(
                                      icon: '🔥',
                                      value: 'x${widget.bestCombo}',
                                      label: 'Combo',
                                      color: AppColors.rose,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 28),

                              // Level progress
                              if (summary != null)
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: AppColors.skyLight,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.skyBorder,
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Level ${summary.level}',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            '${summary.xpInLevel}/${summary.xpForLevel} XP',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: p.slate,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: LinearProgressIndicator(
                                          value: summary.levelProgress,
                                          minHeight: 10,
                                          backgroundColor: Colors.white,
                                          valueColor:
                                              const AlwaysStoppedAnimation(
                                            AppColors.green,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              // Daily goal
                              if (goal != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.amber.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.amber
                                          .withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                  ),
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
                                                ? '✨ Daily goal complete!'
                                                : '📅 Daily goal',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            '${goal.currentXp}/${goal.targetXp} XP',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: p.slate,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: LinearProgressIndicator(
                                          value: goal.xpProgress,
                                          minHeight: 10,
                                          backgroundColor: Colors.white,
                                          valueColor: AlwaysStoppedAnimation(
                                            goal.isComplete
                                                ? AppColors.green
                                                : AppColors.amber,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 32),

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
                              const SizedBox(height: 10),
                              DuoButton(
                                label: 'Continue',
                                onPressed: () {
                                  Navigator.of(context)
                                      .popUntil((route) => route.isFirst);
                                },
                                variant: DuoButtonVariant.secondary,
                                size: DuoButtonSize.lg,
                                fullWidth: true,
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

            // Level-up overlay
            if (_showLevelUp)
              Positioned.fill(
                child: LevelUpOverlay(
                  levelBefore: widget.levelBefore,
                  levelAfter: widget.levelAfter,
                  onContinue: _onLevelUpContinue,
                ),
              ),

            // Achievement toast
            if (_currentToast != null)
              AchievementToast(
                key: ValueKey(_currentToast!['id']),
                icon: _currentToast!['icon'] ?? '🏆',
                name: _currentToast!['name'] ?? 'Achievement',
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }
}
