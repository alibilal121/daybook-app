import 'dart:async';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class SpeedQuizGame extends StatefulWidget {
  const SpeedQuizGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<SpeedQuizGame> createState() => _SpeedQuizGameState();
}

class _SpeedQuizGameState extends State<SpeedQuizGame> {
  int _idx = 0;
  int _lives = 3;
  int _correct = 0;
  int _secondsLeft = 12;
  Timer? _timer;
  GameResult? _result;
  int? _picked;

  List<Map<String, dynamic>> get _questions =>
      ((widget.payload['questions'] as List?) ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  int get _maxLives => ((widget.payload['lives'] as num?)?.toInt() ?? 3).clamp(1, 9);
  int get _secsPerQ => ((widget.payload['seconds'] as num?)?.toInt() ?? 12).clamp(3, 120);

  @override
  void initState() {
    super.initState();
    _lives = _maxLives;
    if (!widget.locked) _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _secsPerQ;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        _submit(null);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _submit(int? pickedIndex) {
    if (widget.locked || _result != null || _picked != null) return;
    _timer?.cancel();
    final correctIdx = 0; // per schema: first = correct
    final ok = pickedIndex == correctIdx;
    setState(() {
      _picked = pickedIndex;
      if (ok) {
        _correct++;
      } else {
        _lives--;
      }
    });

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      if (_lives <= 0 || _idx + 1 >= _questions.length) {
        final total = _questions.length;
        final r = GameResult(
          score: _correct.toDouble(),
          max: total.toDouble(),
          note: _lives <= 0 ? context.t('auto.out_of_lives') : null,
        );
        setState(() => _result = r);
        widget.onAnswer(isCorrect: _correct == total, score: r.score, answerJson: {});
      } else {
        setState(() {
          _idx++;
          _picked = null;
        });
        _startTimer();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('arcade');

    if (_questions.isEmpty) {
      return GameShell(
        icon: '⚡', label: context.t('auto.speed_quiz'), title: '',
        theme: theme, child: Text(context.t('auto.no_questions_configured')),
      );
    }

    if (_result != null) {
      return GameShell(
        icon: '⚡', label: context.t('auto.speed_quiz'),
        title: (widget.payload['title'] ?? '').toString(),
        theme: theme, result: _result,
        child: Center(
          child: Text(context.t('ui.correct', {'v0': (_correct).toString(), 'v1': (_questions.length).toString()}),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final q = _questions[_idx];
    final question = (q['q'] ?? q['question'] ?? '').toString();
    final options = ((q['options'] as List?) ?? []).map((e) => e.toString()).toList();

    return GameShell(
      icon: '⚡', label: context.t('auto.speed_quiz'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: 'Q', value: '${_idx + 1}/${_questions.length}'),
        GameStat(label: context.t('auto.lives'), value: '❤ $_lives'),
        GameStat(label: context.t('game.time'), value: '${_secondsLeft}s'),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: _secondsLeft / _secsPerQ,
            minHeight: 6,
            backgroundColor: p.line,
            color: _secondsLeft <= 3 ? AppColors.rose : theme.band,
          ),
          const SizedBox(height: 20),
          Text(question,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: p.ink, height: 1.4)),
          const SizedBox(height: 24),
          for (final opt in options) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                child: GameTile(
                  state: _picked == null
                      ? TileState.idle
                      : (_picked == options.indexOf(opt)
                          ? (options.indexOf(opt) == 0 ? TileState.ok : TileState.bad)
                          : (options.indexOf(opt) == 0 ? TileState.miss : TileState.idle)),
                  theme: theme,
                  disabled: _picked != null || widget.locked,
                  onTap: () => _submit(options.indexOf(opt)),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  child: Text(opt, style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
