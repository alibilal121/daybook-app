import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api/extra_api.dart';
import '../../core/audio/sound_service.dart';
import '../../models/side_quest.dart';
import '../../providers/side_quest_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';

class SideQuestScreen extends StatefulWidget {
  final String questId;
  const SideQuestScreen({super.key, required this.questId});

  @override
  State<SideQuestScreen> createState() => _SideQuestScreenState();
}

class _SideQuestScreenState extends State<SideQuestScreen> {
  SideQuestSession? _session;
  int _index = 0;
  int _correct = 0;
  String? _selected;
  bool? _lastCorrect;
  bool _loading = true;
  bool _submitting = false;

  Timer? _timer;
  int _timeLeftMs = 0;
  int _totalMs = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    // Track start on backend (fire-and-forget)
    try {
      context.read<ExtraApi>().sideQuestStart(widget.questId);
    } catch (_) {}
    final session =
        await context.read<SideQuestProvider>().startQuest(widget.questId);
    if (!mounted) return;
    if (session == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _session = session;
      _totalMs = session.quest.timeLimitSeconds * 1000;
      _timeLeftMs = _totalMs;
      _loading = false;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return;
      setState(() {
        _timeLeftMs = (_timeLeftMs - 100).clamp(0, _totalMs);
      });
      if (_timeLeftMs <= 0) {
        t.cancel();
        _finish();
      }
    });
  }

  Future<void> _submit() async {
    if (_selected == null || _submitting || _session == null) return;
    setState(() => _submitting = true);

    // Send to backend side quests endpoint (fire-and-forget)
    try {
      context.read<ExtraApi>().sideQuestSubmit(
        questId: widget.questId,
        answers: {'selected': _selected},
      );
    } catch (_) {}

    final ex = _session!.exercises[_index];
    final correct = _selected == ex.correctAnswer;

    setState(() {
      _lastCorrect = correct;
      if (correct) _correct++;
      _submitting = false;
    });

    if (correct) {
      sfx('correct');
    } else {
      sfx('wrong');
    }

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    if (_index < _session!.exercises.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _lastCorrect = null;
      });
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    _timer?.cancel();
    if (_session == null) return;

    sfx('finish');
    final result = await context.read<SideQuestProvider>().submitQuest(
          questId: widget.questId,
          correctCount: _correct,
          totalCount: _session!.exercises.length,
          timeLeftMs: _timeLeftMs,
        );
    if (!mounted) return;

    Navigator.pushReplacementNamed(context, '/side-quest/result', arguments: {
      'result': result,
      'quest': _session!.quest,
      'correct': _correct,
      'total': _session!.exercises.length,
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }

    if (_session == null || _session!.exercises.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: p.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⚡', style: TextStyle(fontSize: 64)),
                      const SizedBox(height: 16),
                      Text('No exercises available',
                          style: AppText.body(p.slate)),
                      const SizedBox(height: 24),
                      DuoButton(
                        label: 'Back',
                        onPressed: () => Navigator.pop(context),
                        variant: DuoButtonVariant.primary,
                        size: DuoButtonSize.lg,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final session = _session!;
    final ex = session.exercises[_index];
    final progress = (_index + 1) / session.exercises.length;
    final seconds = (_timeLeftMs / 1000).ceil();
    final timeRatio = _timeLeftMs / _totalMs;
    final timeColor = timeRatio > 0.5
        ? AppColors.green
        : timeRatio > 0.2
            ? AppColors.amber
            : AppColors.rose;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Column(
              children: [
                // Top bar with timer
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close_rounded, color: p.ink),
                        splashRadius: 22,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 10,
                              backgroundColor: AppColors.neutral200,
                              valueColor:
                                  const AlwaysStoppedAnimation(AppColors.amber),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Timer
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: timeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: timeColor, width: 2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.timer_rounded,
                                size: 14, color: timeColor),
                            const SizedBox(width: 5),
                            Text(
                              '${seconds}s',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: timeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Time bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: timeRatio.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: AppColors.neutral200,
                      valueColor: AlwaysStoppedAnimation(timeColor),
                    ),
                  ),
                ),

                // Exercise
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 40 : 24,
                      vertical: 24,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${session.quest.icon} ${session.quest.title.toUpperCase()}',
                              style: AppText.dateLine(AppColors.amber),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              ex.question,
                              style: TextStyle(
                                fontSize: 22,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: p.ink,
                              ),
                            ),
                            if (ex.imageUrl != null) ...[
                              const SizedBox(height: 16),
                              Center(
                                child: DuoImage(
                                  src: ex.imageUrl,
                                  width: 200,
                                  height: 200,
                                  radius: BorderRadius.circular(14),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            ...ex.options.map((opt) {
                              final selected = _selected == opt;
                              final isCorrect = opt == ex.correctAnswer;
                              final showFeedback = _lastCorrect != null;

                              Color bg = Colors.white;
                              Color border = AppColors.neutral200;
                              if (showFeedback && isCorrect) {
                                bg = AppColors.green.withValues(alpha: 0.1);
                                border = AppColors.green;
                              } else if (showFeedback &&
                                  selected &&
                                  !isCorrect) {
                                bg = AppColors.rose.withValues(alpha: 0.1);
                                border = AppColors.rose;
                              } else if (selected) {
                                bg = AppColors.amber.withValues(alpha: 0.12);
                                border = AppColors.amber;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GestureDetector(
                                  onTap: showFeedback
                                      ? null
                                      : () {
                                          sfx('tap');
                                          setState(() => _selected = opt);
                                        },
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border(
                                        top:
                                            BorderSide(color: border, width: 2),
                                        left:
                                            BorderSide(color: border, width: 2),
                                        right:
                                            BorderSide(color: border, width: 2),
                                        bottom:
                                            BorderSide(color: border, width: 4),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            opt,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.neutral700,
                                            ),
                                          ),
                                        ),
                                        if (showFeedback && isCorrect)
                                          const Icon(Icons.check_circle_rounded,
                                              color: AppColors.green, size: 20),
                                        if (showFeedback &&
                                            selected &&
                                            !isCorrect)
                                          const Icon(Icons.cancel_rounded,
                                              color: AppColors.rose, size: 20),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 20),
                            DuoButton(
                              label: 'Confirm',
                              onPressed: _selected != null ? _submit : null,
                              variant: _selected != null
                                  ? DuoButtonVariant.super_
                                  : DuoButtonVariant.locked,
                              size: DuoButtonSize.lg,
                              fullWidth: true,
                            ),
                          ],
                        ),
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
