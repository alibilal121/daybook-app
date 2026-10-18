import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';
class AnswerCannonGame extends StatefulWidget {
  const AnswerCannonGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<AnswerCannonGame> createState() => _AnswerCannonGameState();
}

class _AnswerCannonGameState extends State<AnswerCannonGame> {
  int _idx = 0;
  int _correct = 0;
  int? _picked;
  GameResult? _result;

  List<Map<String, dynamic>> get _questions =>
      ((widget.payload['questions'] as List?) ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  // Clamp to >=1: with a malformed/zero `correctToWin`, `_correct >= _goal`
  // would be true (0 >= 0) after the very first pick regardless of whether
  // it was right, falsely ending the game as "Mission complete!" and also
  // making GameResult's ratio fallback report a false "Perfect!" score.
  int get _goal =>
      max(1, (widget.payload['correctToWin'] as num?)?.toInt() ?? _questions.length);

  void _pick(int i, List<String> options, int correctIdx) {
    if (widget.locked || _picked != null || _result != null) return;
    setState(() => _picked = i);
    final ok = i == correctIdx;
    if (ok) _correct++;

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      if (_correct >= _goal || _idx + 1 >= _questions.length) {
        final r = GameResult(
          score: _correct.toDouble(),
          max: _goal.toDouble(),
          note: _correct >= _goal ? 'Mission complete!' : 'Try again for a higher score',
        );
        setState(() => _result = r);
        widget.onAnswer(isCorrect: _correct >= _goal, score: r.score, answerJson: {});
      } else {
        setState(() {
          _idx++;
          _picked = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('arcade');

    if (_questions.isEmpty) {
      return GameShell(
        icon: '💣', label: context.t('ui.answer_cannon'), title: '',
        theme: theme, child: Text(context.t('auto.no_questions_configured')),
      );
    }
    if (_result != null) {
      return GameShell(
        icon: '💣', label: context.t('ui.answer_cannon'),
        title: (widget.payload['title'] ?? '').toString(),
        theme: theme, result: _result,
        child: Center(
          child: Text(context.t('ui.hit_of_targets', {'v0': (_result!.score.toInt()).toString(), 'v1': (_goal).toString()}),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final q = _questions[_idx];
    final question = (q['q'] ?? '').toString();
    final correct = (q['correct'] ?? '').toString();
    final wrong = ((q['wrong'] as List?) ?? []).map((e) => e.toString()).toList();
    final all = [correct, ...wrong];
    final shuffled = shuffleWithSeed(all, hashStr('$_idx:$question'));
    final correctIdx = shuffled.indexOf(correct);

    return GameShell(
      icon: '💣', label: context.t('ui.answer_cannon'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: 'Q', value: '${_idx + 1}/${_questions.length}'),
        GameStat(label: context.t('auto.hits'), value: '$_correct/$_goal'),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text('💣', style: TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(question,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                          height: 1.4)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: List.generate(shuffled.length, (i) {
              TileState state = TileState.idle;
              if (_picked != null) {
                if (i == _picked) {
                  state = i == correctIdx ? TileState.ok : TileState.bad;
                } else if (i == correctIdx) {
                  state = TileState.miss;
                }
              }
              return GameTile(
                state: state,
                theme: theme,
                disabled: _picked != null || widget.locked,
                onTap: () => _pick(i, shuffled, correctIdx),
                padding: const EdgeInsets.all(10),
                child: Text(shuffled[i],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15)),
              );
            }),
          ),
        ],
      ),
    );
  }
}
