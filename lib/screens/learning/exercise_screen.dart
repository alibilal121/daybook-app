import 'package:flutter/material.dart';
import '../../core/lesson/option_visuals.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/audio/sound_service.dart';
import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../models/exercise.dart';
import '../../providers/learning_provider.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/lesson/challenge.dart';
import '../../widgets/lesson/lesson_footer.dart';
import '../../widgets/lesson/lesson_header.dart';
import '../../widgets/lesson/question_bubble.dart';
import '../../widgets/lesson/slow_audio_button.dart';
import '../../widgets/lesson/word_bank.dart';
import '../../widgets/lesson/out_of_hearts_screen.dart';
import 'exercises/fill_blank.dart';
import 'exercises/listening.dart';
import 'exercises/matching.dart';
import 'exercises/speak.dart';
import '../../features/hear_it/clip_models.dart';
import '../../features/hear_it/clip_player.dart';
import '../../features/hear_it/hear_it_button.dart';
import 'exercises/true_false.dart';
import '../pro/daily_limit_screen.dart';

/// Exercise runner — matches React pages/learning/Lesson.jsx flow.
class ExerciseScreen extends StatefulWidget {
  final String lessonId;
  final String? lessonTitle;
  final String? unitTitle;
  final bool legendary;

  const ExerciseScreen({
    super.key,
    required this.lessonId,
    this.lessonTitle,
    this.unitTitle,
    this.legendary = false,
  });

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  List<Exercise> _exercises = [];
  int _index = 0;
  int _correct = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _hearts = 5;
  int _heartsMax = 5;
  String? _selected;
  List<int> _wordBankAnswer = [];
  bool? _lastCorrect;
  bool _loading = true;
  bool _limitReached = false; // free plan: today's lesson is used up
  bool _submitting = false;
  bool _error = false;
  final AudioPlayer _audio = AudioPlayer();

  // The admin Lesson Studio saves some types under older names; render them
  // with the same widgets ('match' = 'matching', 'speaking' = 'speak').
  static const _typeAliases = {'match': 'matching', 'speaking': 'speak'};
  String _typeOf(Exercise ex) {
    final t = ex.type.toLowerCase();
    return _typeAliases[t] ?? t;
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  Future<void> _playExerciseAudio(String url, double rate) async {
    final full = url.startsWith('http') || url.startsWith('file://')
        ? url
        : 'https://realtime.erydu.com/api$url';
    if (full.startsWith('file://')) {
      await _audio.setFilePath(Uri.parse(full).toFilePath());
    } else {
      await _audio.setUrl(full);
    }
    await _audio.setSpeed(rate);
    await _audio.play();
  }

  // The ONE place a wrong answer is recorded (feeds the Mistakes list and
  // pulls the exercise's words forward in the review queue). Fire-and-forget.
  void _recordMistake(Exercise ex, String userAnswer) {
    context.read<PracticeProvider>().recordMistake(
          exerciseId: ex.id,
          lessonId: ex.lessonId.isNotEmpty ? ex.lessonId : widget.lessonId,
          userAnswer: userAnswer,
          correctAnswer: ex.correctAnswer,
        );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final lp = context.read<LearningProvider>();
      await lp.loadProgress();
      if (!mounted) return;

      final list = await lp.loadExercises(widget.lessonId, force: true);
      if (lp.dailyLimitHit) {
        if (mounted) setState(() { _loading = false; _limitReached = true; });
        return;
      }

      // Fetch full hearts state (current + max + refill rules) from backend.
      int heartsMax = 5;
      int heartsNow = lp.progress?.hearts ?? 5;
      if (!mounted) return;
      try {
        final api = context.read<ApiClient>();
        final r = await api.get('/learning/progress/hearts');
        final d = r.data is Map
            ? Map<String, dynamic>.from(r.data as Map)
            : <String, dynamic>{};
        heartsMax = (d['hearts_max'] as num?)?.toInt() ?? heartsMax;
        heartsNow = (d['hearts'] as num?)?.toInt() ?? heartsNow;
        // ignore: avoid_print
        print('>>> [exercise] hearts RAW: $d');
      } catch (e) {
        debugPrint('exercise hearts fetch failed: $e');
      }

      if (!mounted) return;
      // Resume where the learner left off (the server keeps one attempt per lesson).
      int resumeAt = 0;
      int resumeCorrect = 0;
      if (!widget.legendary && list.isNotEmpty) {
        try {
          final api = context.read<ApiClient>();
          final r = await api.get('/learning/progress/attempt/${widget.lessonId}');
          final a = r.data is Map
              ? Map<String, dynamic>.from(r.data as Map)
              : <String, dynamic>{};
          final done = a['completed'] == 1 || a['completed'] == true;
          final at = (a['current_exercise'] as num?)?.toInt() ?? 0;
          if (a['exists'] == true && !done && at > 0 && at < list.length) {
            resumeAt = at;
            resumeCorrect = (a['correct_count'] as num?)?.toInt() ?? 0;
          }
        } catch (e) {
          debugPrint('exercise attempt load failed: $e');
        }
      }

      if (!mounted) return;
      setState(() {
        _exercises = list;
        _loading = false;
        _error = list.isEmpty;
        _hearts = heartsNow;
        _heartsMax = heartsMax;
        _index = resumeAt;
        _correct = resumeCorrect;
      });
    } catch (e) {
      debugPrint('exercise load error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  // ── Submit answer ─────────────────────────────────────────────────────
  Future<void> _submit() async {
    final ex = _exercises[_index];
    final isWordOrder = _typeOf(ex) == 'word-order';

    if (isWordOrder) {
      if (_wordBankAnswer.isEmpty || _submitting) return;
    } else {
      if (_selected == null || _submitting) return;
    }

    setState(() => _submitting = true);

    // Build the string to submit
    final String answer;
    if (isWordOrder) {
      // Space-separated languages (English, Spanish...) keep the spaces; Chinese has none.
      final sep = ex.correctAnswer.contains(' ') ? ' ' : '';
      answer = _wordBankAnswer.map((i) => ex.options![i]).join(sep);
    } else {
      answer = _selected!;
    }

    final lp = context.read<LearningProvider>();
    final res =
        await lp.submitAnswer(ex.id, answer, correctAnswer: ex.correctAnswer);
    if (!mounted) return;

    final correct = res?['correct'] == true;
    if (!correct) _recordMistake(ex, answer);

    setState(() {
      _lastCorrect = correct;
      if (correct) {
        _correct++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _combo = 0;
        if (!widget.legendary) {
          _hearts = (_hearts - 1).clamp(0, _heartsMax);
        }
      }
      _submitting = false;
    });

    if (correct) {
      sfx('correct');
      if (_combo >= 3) {
        await Future.delayed(const Duration(milliseconds: 180));
        sfx('combo');
      }
    } else {
      sfx('wrong');
      if (_hearts <= 0) {
        await Future.delayed(const Duration(milliseconds: 200));
        sfx('heart_lost');
      }
    }
  }

  // ── Self-graded exercises (speak) report here ─────────────────────────
  Future<void> _onSelfGraded(bool correct) async {
    if (!mounted || _lastCorrect != null) return;
    final ex = _exercises[_index];
    if (!correct) _recordMistake(ex, '');
    setState(() {
      _lastCorrect = correct;
      if (correct) {
        _correct++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _combo = 0;
        if (!widget.legendary) _hearts = (_hearts - 1).clamp(0, _heartsMax);
      }
    });
    sfx(correct ? 'correct' : 'wrong');
  }

  // ── Footer tap — Check / Continue / Got it ────────────────────────────
  Future<void> _onFooterTap() async {
    if (_lastCorrect == null) {
      await _submit();
      return;
    }

    if (_lastCorrect == true) {
      // Advance
      if (_hearts <= 0) {
        _showOutOfHeartsDialog();
        return;
      }
      if (_index < _exercises.length - 1) {
        setState(() {
          _index++;
          _selected = null;
          _wordBankAnswer = [];
          _lastCorrect = null;
        });
        _saveAttempt(_index);
      } else {
        await _finish();
      }
      return;
    }

    // Wrong — reset for retry (unless out of hearts)
    if (_hearts <= 0) {
      _showOutOfHeartsDialog();
      return;
    }
    setState(() {
      _selected = null;
      _wordBankAnswer = [];
      _lastCorrect = null;
    });
  }

  Future<void> _showOutOfHeartsDialog() async {
    // ── Fetch the admin-configured rules from the backend ──
    int heartsMax = 5;
    int refillMinutes = 0;
    int refillAmount = 1;
    int refillCostXp = 0;
    DateTime? nextRefillAt;

    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/learning/progress/hearts');
      final d = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      heartsMax = (d['hearts_max'] as num?)?.toInt() ?? 5;
      if (mounted) setState(() => _heartsMax = heartsMax);
      refillMinutes = (d['hearts_refill_minutes'] as num?)?.toInt() ?? 0;
      refillAmount = (d['hearts_refill_amount'] as num?)?.toInt() ?? 1;
      refillCostXp = (d['hearts_refill_cost_xp'] as num?)?.toInt() ?? 0;
      final nra = d['nextRefillAt']?.toString();
      if (nra != null) nextRefillAt = DateTime.tryParse(nra);
      debugPrint('hearts rules: max=$heartsMax cost=$refillCostXp '
          'min=$refillMinutes amount=$refillAmount next=$nextRefillAt');
    } catch (e) {
      debugPrint('hearts state fetch failed: $e');
    }

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OutOfHeartsScreen(
          correctCount: _correct,
          heartsMax: heartsMax,
          refillCostXp: refillCostXp, // 0 = paid refill hidden (admin rule)
          refillMinutes: refillMinutes,
          refillAmount: refillAmount,
          nextRefillAt: nextRefillAt,
          onRefill: () async {
            try {
              final api = context.read<ApiClient>();
              final r = await api.post('/learning/progress/hearts/refill');
              final d = r.data is Map
                  ? Map<String, dynamic>.from(r.data as Map)
                  : <String, dynamic>{};
              if (!mounted) return;

              // Admin disabled instant refill — hearts regen on a timer
              if (d['disabled'] == true) {
                _snack(d['message']?.toString() ??
                    context.t('auto.hearts_refill_automatically_over_time'));
                return;
              }

              // Not enough XP for the admin-set cost
              if (d['insufficientXp'] == true) {
                _snack(d['message']?.toString() ?? context.t('auto.not_enough_xp_to_refill'));
                return;
              }

              // Success — hearts restored
              final newHearts = (d['hearts'] as num?)?.toInt() ?? heartsMax;
              if (!mounted) return;
              setState(() {
                _hearts = newHearts;
                _selected = null;
                _wordBankAnswer = [];
                _lastCorrect = null;
              });
              Navigator.of(context).pop();
            } catch (e) {
              debugPrint('refill error: $e');
              _snack(context.t('auto.could_not_refill'));
            }
          },
          onQuit: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Finish / legendary ────────────────────────────────────────────────
  /// Remembers where the learner is, so leaving and coming back continues
  /// from the same question. Best effort: never blocks or breaks the lesson.
  Future<void> _saveAttempt(int nextIndex, {bool completed = false}) async {
    if (widget.legendary) return;
    try {
      await context.read<ApiClient>().post(
        '/learning/progress/attempt/${widget.lessonId}',
        data: {
          'current_exercise': nextIndex,
          'correct_count': _correct,
          'xp_earned': 0,
          'completed': completed,
        },
      );
    } catch (e) {
      debugPrint('attempt save failed: $e');
    }
  }

  Future<void> _finish() async {
    if (widget.legendary) {
      await _finishLegendary();
      return;
    }
    sfx('finish');
    await _saveAttempt(_exercises.length, completed: true);
    if (!mounted) return;
    final lp = context.read<LearningProvider>();
    final result = await lp.completeLesson(widget.lessonId);
    if (!mounted) return;

    final serverXp = (result?['xpGain'] as num?)?.toInt() ?? 0;
    final leveledUp = result?['leveledUp'] == true;
    final levelBefore = (result?['levelBefore'] as num?)?.toInt() ?? 1;
    final levelAfter = (result?['levelAfter'] as num?)?.toInt() ?? 1;
    final newAchievements =
        (result?['newAchievements'] as List?)?.cast<Map<String, dynamic>>() ??
            [];

    Navigator.pushReplacementNamed(context, '/result', arguments: {
      'lessonId': widget.lessonId,
      'xpEarned': serverXp,
      'correctCount': _correct,
      'totalCount': _exercises.length,
      'lessonTitle': widget.lessonTitle ?? context.t('auto.lesson'),
      'unitTitle': widget.unitTitle,
      'bestCombo': _bestCombo,
      'leveledUp': leveledUp,
      'levelBefore': levelBefore,
      'levelAfter': levelAfter,
      'newAchievements': newAchievements,
    });
  }

  Future<void> _finishLegendary() async {
    final score =
        _exercises.isEmpty ? 0 : ((_correct / _exercises.length) * 100).round();
    final passed = score == 100;

    if (passed) {
      sfx('level_up');
    } else {
      sfx('wrong');
    }

    final pp = context.read<PracticeProvider>();
    await pp.completeLegendary(widget.lessonId, score);
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(passed ? context.t('auto.legendary_2') : context.t('auto.not_quite')),
        content: Text(
          passed
              ? context.t('auto.perfect_score_this_lesson_is_now_legendary')
              : 'You scored $score%. Legendary requires 100%.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(context.t('common.ok')),
          ),
        ],
      ),
    );
  }

  // ── Exercise body — routing per type ──────────────────────────────────
  Widget _buildExerciseBody(Exercise ex) {
    final type = _typeOf(ex);

    switch (type) {
      case 'multiple-choice':
      case 'select':
      case 'choose':
        return _challengeFrom(ex);

      case 'listening':
        return ListeningExercise(
          exercise: ex,
          selected: _selected,
          lastCorrect: _lastCorrect,
          onSelect: (v) => setState(() => _selected = v),
        );

      case 'fill-blank':
        return FillBlankExercise(
          exercise: ex,
          onSelect: (v) => setState(() => _selected = v),
        );

      case 'true-false':
        return TrueFalseExercise(
          exercise: ex,
          selected: _selected,
          lastCorrect: _lastCorrect,
          onSelect: (v) => setState(() => _selected = v),
        );

      case 'matching':
        return MatchingExercise(
          exercise: ex,
          onComplete: (_) {
            Future.delayed(const Duration(milliseconds: 500), _advance);
          },
        );

      case 'speak':
        return SpeakExercise(
          key: ValueKey('speak-${ex.id}-${_lastCorrect == null}'),
          exercise: ex,
          onComplete: _onSelfGraded,
          // "Can't speak now": move on with no XP and no heart lost.
          onSkip: _advance,
          disabled: _lastCorrect != null,
        );

      case 'clip':
        final clip = ex.metadata['clip'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (clip is Map) _ClipExercise(clip: Map<String, dynamic>.from(clip), revealed: _lastCorrect != null),
            const SizedBox(height: DbSpace.x4),
            _challengeFrom(ex),
          ],
        );

      case 'word-order':
        return WordBank(
          options: ex.options ?? const [],
          answer: _wordBankAnswer,
          onChange: (v) => setState(() => _wordBankAnswer = v),
          status: _lastCorrect,
          disabled: _lastCorrect != null || _submitting,
        );

      default:
        return _challengeFrom(ex);
    }
  }

  Challenge _challengeFrom(Exercise ex) {
    final opts = ex.options ?? const <String>[];
    final challengeOpts = <ChallengeOption>[];
    for (var i = 0; i < opts.length; i++) {
      challengeOpts.add(ChallengeOption(id: '$i', text: opts[i]));
    }

    // Find selected index by text match
    String? selId;
    if (_selected != null) {
      final idx = opts.indexOf(_selected!);
      if (idx >= 0) selId = '$idx';
    }

    return Challenge(
      options: challengeOpts,
      selectedId: selId,
      status: _lastCorrect,
      onSelect: (id) {
        final idx = int.tryParse(id);
        if (idx != null && idx < opts.length) {
          setState(() => _selected = opts[idx]);
        }
      },
      disabled: _lastCorrect != null || _submitting,
      illustrate: lessonIsIllustrated(widget.lessonId),
    );
  }

  void _advance() {
    if (!mounted) return;
    if (_index < _exercises.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _wordBankAnswer = [];
        _lastCorrect = null;
      });
    } else {
      _finish();
    }
  }

  // ── Footer disabled logic ─────────────────────────────────────────────
  bool _footerDisabled(Exercise ex) {
    if (_submitting) return true;
    if (_lastCorrect != null) return false;

    final isWordOrder = _typeOf(ex) == 'word-order';
    if (isWordOrder) return _wordBankAnswer.isEmpty;

    // Matching auto-advances — footer hidden for that type anyway
    if (_typeOf(ex) == 'matching') return true;
    // Speak grades itself; Continue appears once it reports.
    if (_typeOf(ex) == 'speak') return true;

    return _selected == null;
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    if (_limitReached) return const DailyLimitScreen();

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: Column(
            children: [
              SizedBox(height: DbSpace.x8),
              DbCourseCardSkeleton(),
              SizedBox(height: DbSpace.x4),
              DbCourseCardSkeleton(),
            ],
          ),
        ),
      );
    }

    if (_error || _exercises.isEmpty) {
      return Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: DbEmptyState(
            icon: LucideIcons.inbox,
            title: context.t('learn.noExercises'),
            actionLabel: context.t('auto.go_back'),
            onAction: () => Navigator.pop(context),
          ),
        ),
      );
    }

    final ex = _exercises[_index];
    final isMatching = _typeOf(ex) == 'matching';
    final isLast = _index == _exercises.length - 1;
    final percent =
        ((_index + (_lastCorrect == true ? 1 : 0)) / _exercises.length) * 100;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Header ──
            LessonHeader(
              heartsMax: _heartsMax,
              hearts: _hearts,
              percentage: percent,
              onClose: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.t('auto.quit_lesson')),
                    content: Text(
                      context.t('auto.your_progress_in_this_lesson_will_be_lost'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(context.t('auto.stay')),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.pop(context);
                        },
                        child: Text(context.t('auto.quit')),
                      ),
                    ],
                  ),
                );
              },
            ),

            // ── Body ──
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 40 : 20,
                      4,
                      wide ? 40 : 20,
                      24,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Question bubble (hidden for matching + word order)
                            if (!isMatching &&
                                _typeOf(ex) != 'word-order')
                              QuestionBubble(question: ex.question),

                            // Optional audio (Play / Slow)
                            if (ex.audioUrl != null && ex.audioUrl!.isNotEmpty)
                              SlowAudioButton(
                                onPlay: (rate) async {
                                  try {
                                    sfx('tap');
                                    await _playExerciseAudio(ex.audioUrl!, rate);
                                  } catch (e) {
                                    debugPrint('exercise audio failed: $e');
                                  }
                                },
                              ),

                            // Body
                            _buildExerciseBody(ex),

                            // Wrong answer reveal
                            if (_lastCorrect == false &&
                                ex.correctAnswer.isNotEmpty) ...[
                              const SizedBox(height: DbSpace.x5),
                              Container(
                                padding: const EdgeInsets.all(DbSpace.x3 + 2),
                                decoration: BoxDecoration(
                                  color: c.danger.withValues(alpha: 0.08),
                                  borderRadius: DbRadius.rXl,
                                  border: Border.all(color: c.danger, width: 2),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CORRECT ANSWER',
                                      style: DbType.label.copyWith(color: c.danger),
                                    ),
                                    const SizedBox(height: DbSpace.x1),
                                    Text(
                                      ex.correctAnswer,
                                      style: DbType.titleLg.copyWith(color: c.danger, fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // "Hear it" chips for the words this exercise practises.
                            if (_lastCorrect != null && ex.metadata['words'] is List) ...[
                              const SizedBox(height: DbSpace.x4),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: DbSpace.x2,
                                runSpacing: DbSpace.x2,
                                children: [
                                  for (final w in (ex.metadata['words'] as List).take(4))
                                    HearItButton(
                                      word: w.toString(),
                                      lang: (ex.metadata['clip'] is Map ? (ex.metadata['clip'] as Map)['lang']?.toString() : null) ??
                                          context.read<LearningProvider>().learningLang,
                                    ),
                                ],
                              ),
                            ],

                            // Hint
                            if (ex.hint != null &&
                                _lastCorrect == null &&
                                !widget.legendary) ...[
                              const SizedBox(height: DbSpace.x5),
                              Container(
                                padding: const EdgeInsets.all(DbSpace.x3 + 2),
                                decoration: BoxDecoration(
                                  color: c.warning.withValues(alpha: 0.12),
                                  borderRadius: DbRadius.rXl,
                                  border: Border.all(
                                    color: c.warning.withValues(alpha: 0.4),
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Text('💡', style: TextStyle(fontSize: 20)),
                                    const SizedBox(width: DbSpace.x2 + 2),
                                    Expanded(
                                      child: Text(
                                        ex.hint!,
                                        style: DbType.body.copyWith(color: c.text),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Footer ──
            if (!isMatching)
              LessonFooter(
                onCheck: _onFooterTap,
                status: _lastCorrect,
                disabled: _footerDisabled(ex),
                isLast: isLast,
              ),
          ],
        ),
      ),
    );
  }
}


/// "Video clip" exercise body: plays the stored real-speech clip
/// (metadata.clip snapshot); the line is revealed after answering.
class _ClipExercise extends StatefulWidget {
  const _ClipExercise({required this.clip, required this.revealed});
  final Map<String, dynamic> clip;
  final bool revealed;

  @override
  State<_ClipExercise> createState() => _ClipExerciseState();
}

class _ClipExerciseState extends State<_ClipExercise> {
  final _player = ClipPlayerController();
  bool _slow = false;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final hit = ClipHit.fromJson(widget.clip);
    final rtl = rtlLangs.contains(widget.clip['lang']?.toString());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipPlayer(video: hit.video, startMs: hit.startMs, endMs: hit.endMs, controller: _player, rate: _slow ? 0.75 : 1),
        const SizedBox(height: DbSpace.x2),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          OutlinedButton.icon(onPressed: _player.replay, icon: const Icon(LucideIcons.rotateCcw, size: 16), label: const Text('Replay')),
          const SizedBox(width: DbSpace.x2),
          OutlinedButton.icon(
            onPressed: () => setState(() => _slow = !_slow),
            icon: const Icon(LucideIcons.turtle, size: 16),
            label: const Text('0.75×'),
            style: OutlinedButton.styleFrom(backgroundColor: _slow ? c.info.withValues(alpha: 0.1) : null),
          ),
        ]),
        if (widget.revealed) ...[
          const SizedBox(height: DbSpace.x3),
          Text(hit.text, textAlign: TextAlign.center, textDirection: rtl ? TextDirection.rtl : null,
              style: DbType.titleLg.copyWith(color: c.text, fontSize: 18)),
          if (hit.romanization != null)
            Text(hit.romanization!, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.textMuted)),
          if (hit.translation != null)
            Text(hit.translation!, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.primary, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}
