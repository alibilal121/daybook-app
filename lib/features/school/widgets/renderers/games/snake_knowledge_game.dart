import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';
class SnakeKnowledgeGame extends StatefulWidget {
  const SnakeKnowledgeGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<SnakeKnowledgeGame> createState() => _SnakeKnowledgeGameState();
}

class _SnakeKnowledgeGameState extends State<SnakeKnowledgeGame> {
  int _idx = 0;
  int _correct = 0;
  int _wrong = 0;
  int? _picked;
  GameResult? _result;

  List<Map<String, dynamic>> get _statements =>
      ((widget.payload['statements'] as List?) ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  // Clamp to >=1: a malformed/zero `correctToWin` would otherwise make
  // GameResult's ratio fallback report a false "Perfect!" score.
  int get _goal =>
      max(1, (widget.payload['correctToWin'] as num?)?.toInt() ?? _statements.length);

  void _answer(bool eat) {
    if (widget.locked || _picked != null || _result != null) return;
    final s = _statements[_idx];
    final isTrue = s['ok'] == true;
    // Eating = claiming the statement is true. Not eating = claiming false.
    final ok = (eat && isTrue) || (!eat && !isTrue);
    setState(() {
      _picked = eat ? 1 : 0;
      if (ok) {
        _correct++;
      } else {
        _wrong++;
      }
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      if (_wrong >= 3 || _idx + 1 >= _statements.length) {
        final r = GameResult(
          score: _correct.toDouble(),
          max: _goal.toDouble(),
          note: 'Wrong answers: $_wrong',
        );
        setState(() => _result = r);
        widget.onAnswer(
          isCorrect: _correct >= _goal && _wrong == 0,
          score: r.score,
          answerJson: {},
        );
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

    if (_statements.isEmpty) {
      return GameShell(
        icon: '🐍', label: context.t('auto.snake_knowledge'), title: '',
        theme: theme, child: Text(context.t('auto.no_statements_configured')),
      );
    }
    if (_result != null) {
      return GameShell(
        icon: '🐍', label: context.t('auto.snake_knowledge'),
        title: (widget.payload['title'] ?? '').toString(),
        theme: theme, result: _result,
        child: Center(
          child: Text(context.t('ui.ate_correct_statements', {'v0': (_result!.score.toInt()).toString()}),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final s = _statements[_idx];
    final text = (s['text'] ?? '').toString();
    final isTrue = s['ok'] == true;

    return GameShell(
      icon: '🐍', label: context.t('auto.snake_knowledge'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: 'S', value: '${_idx + 1}/${_statements.length}'),
        GameStat(label: '✓', value: '$_correct'),
        GameStat(label: '✗', value: '$_wrong/3'),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: context.t('auto.eat_the_snake_food_if_the_statement_is_true_skip_if_false')),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _picked == null
                  ? theme.soft
                  : isTrue == (_picked == 1)
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFE4E6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _picked == null ? theme.accent : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                const Text('🐍', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 12),
                Text(text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                        height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: GameTile(
                  state: _picked == 0
                      ? (isTrue ? TileState.bad : TileState.ok)
                      : TileState.idle,
                  theme: theme,
                  disabled: _picked != null || widget.locked,
                  onTap: () => _answer(false),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Text('⏭', style: TextStyle(fontSize: 24)),
                      SizedBox(height: 4),
                      Text(context.t('auto.skip_false'),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GameTile(
                  state: _picked == 1
                      ? (isTrue ? TileState.ok : TileState.bad)
                      : TileState.idle,
                  theme: theme,
                  disabled: _picked != null || widget.locked,
                  onTap: () => _answer(true),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Text('🍎', style: TextStyle(fontSize: 24)),
                      SizedBox(height: 4),
                      Text(context.t('auto.eat_true'),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
