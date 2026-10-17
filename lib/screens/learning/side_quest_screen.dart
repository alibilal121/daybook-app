import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/audio/sound_service.dart';
import '../../models/side_quest.dart';
import '../../widgets/brand/erydu_icons.dart';
import '../../providers/locale_provider.dart';
import '../../providers/side_quest_provider.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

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
  bool _finished = false;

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
    if (session.exercises.isNotEmpty) _startTimer();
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
    if (_session == null || _finished) return;
    _finished = true;

    sfx('finish');
    final result = await context.read<SideQuestProvider>().submitQuest(
          questId: widget.questId,
          correctCount: _correct,
          totalCount: _session!.exercises.length,
          timeLeftMs: _timeLeftMs,
        );
    if (!mounted) return;

    if (result == null) {
      _finished = false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.read<SideQuestProvider>().submitError ??
            context.t('common.error')),
      ));
      return;
    }
    Navigator.pushReplacementNamed(context, '/side-quest/result', arguments: {
      'result': result,
      'quest': _session!.quest,
      'correct': _correct,
      'total': _session!.exercises.length,
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 6),
        ),
      );
    }

    if (_session == null || _session!.exercises.isEmpty) {
      return Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(DbSpace.x4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(LucideIcons.x, color: c.text),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: DbEmptyState(
                  icon: LucideIcons.zap,
                  title: context.t('auto.no_exercises_available'),
                  body: context.read<SideQuestProvider>().startError,
                  actionLabel: context.t('common.retry'),
                  onAction: () {
                    setState(() => _loading = true);
                    _start();
                  },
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
        ? c.success
        : timeRatio > 0.2
            ? c.warning
            : c.danger;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Column(
              children: [
                // Top bar with timer
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(LucideIcons.x, color: c.text),
                        splashRadius: 22,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: DbSpace.x2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 10,
                              backgroundColor: c.surfaceAlt,
                              valueColor: AlwaysStoppedAnimation(c.warning),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: DbSpace.x3),
                      // Timer
                      DbPill(
                        icon: LucideIcons.timer,
                        label: '${seconds}s',
                        color: timeColor,
                        filled: false,
                      ),
                    ],
                  ),
                ),

                // Time bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: timeRatio.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: c.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation(timeColor),
                    ),
                  ),
                ),

                // Exercise
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                      vertical: DbSpace.x5,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                EryduBadgeIcon(session.quest.icon,
                                    size: 20, color: c.warning),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    session.quest.localizedTitle(context
                                        .watch<LocaleProvider>()
                                        .locale
                                        .languageCode),
                                    style:
                                        DbType.label.copyWith(color: c.warning),
                                    maxLines: 2,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: DbSpace.x5),
                            Text(
                              ex.question,
                              style: DbType.heading
                                  .copyWith(color: c.text, fontSize: 22),
                            ),
                            if (ex.imageUrl != null) ...[
                              const SizedBox(height: DbSpace.x4),
                              Center(
                                child: DuoImage(
                                  src: ex.imageUrl,
                                  width: 200,
                                  height: 200,
                                  radius: DbRadius.rLg,
                                ),
                              ),
                            ],
                            const SizedBox(height: DbSpace.x6),
                            ...ex.options.map((opt) {
                              final selected = _selected == opt;
                              final isCorrect = opt == ex.correctAnswer;
                              final showFeedback = _lastCorrect != null;

                              Color bg = c.surface;
                              Color border = c.border;
                              if (showFeedback && isCorrect) {
                                bg = c.success.withValues(alpha: 0.1);
                                border = c.success;
                              } else if (showFeedback &&
                                  selected &&
                                  !isCorrect) {
                                bg = c.danger.withValues(alpha: 0.1);
                                border = c.danger;
                              } else if (selected) {
                                bg = c.warning.withValues(alpha: 0.12);
                                border = c.warning;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(
                                    bottom: DbSpace.x2 + 2),
                                child: DbCard(
                                  color: bg,
                                  borderColor: border,
                                  onTap: showFeedback
                                      ? null
                                      : () {
                                          sfx('tap');
                                          setState(() => _selected = opt);
                                        },
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          opt,
                                          style: DbType.bodyLg.copyWith(
                                            color: c.text,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (showFeedback && isCorrect)
                                        Icon(LucideIcons.checkCircle,
                                            color: c.success, size: 20),
                                      if (showFeedback &&
                                          selected &&
                                          !isCorrect)
                                        Icon(LucideIcons.x,
                                            color: c.danger, size: 20),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: DbSpace.x5),
                            DbButton(
                              label: context.t('common.confirm'),
                              onPressed: _selected != null ? _submit : null,
                              variant: DbButtonVariant.primary,
                              size: DbButtonSize.lg,
                              expand: true,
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
