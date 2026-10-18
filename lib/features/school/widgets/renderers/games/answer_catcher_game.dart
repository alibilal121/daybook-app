import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';
class AnswerCatcherGame extends StatefulWidget {
  const AnswerCatcherGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<AnswerCatcherGame> createState() => _AnswerCatcherGameState();
}

class _AnswerCatcherGameState extends State<AnswerCatcherGame> {
  double _basketX = 0.5;
  final List<_FallingItem> _items = [];
  int _correct = 0;
  int _wrong = 0;
  bool _running = true;
  GameResult? _result;
  Timer? _spawnTimer;
  Timer? _tickTimer;
  final _rng = Random();

  List<Map<String, dynamic>> get _statements =>
      ((widget.payload['statements'] as List?) ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  // Clamp to >=1 so a malformed/zero `correctToWin` can never (a) satisfy
  // `_correct >= _goal` before any catch happens, or (b) make GameResult's
  // ratio divide-by-zero fallback ("max <= 0 => ratio 1.0") show a false
  // "Perfect!" result.
  int get _goal =>
      max(1, (widget.payload['correctToWin'] as num?)?.toInt() ?? _statements.length);

  @override
  void initState() {
    super.initState();
    if (widget.locked) return; // Review mode: static board, no game loop.
    _spawnTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted || !_running || widget.locked) return;
      _spawn();
    });
    _tickTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || !_running || widget.locked) return;
      setState(() {
        for (final it in _items) {
          it.y += 0.008;
        }
        _checkCatch();
        _items.removeWhere((it) => it.y > 1.1);
      });
    });
    _spawn();
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _tickTimer?.cancel();
    super.dispose();
  }

  void _spawn() {
    if (_statements.isEmpty) return;
    final s = _statements[_rng.nextInt(_statements.length)];
    final text = (s['text'] ?? '').toString();
    if (text.isEmpty) return;
    _items.add(_FallingItem(
      id: DateTime.now().microsecondsSinceEpoch,
      text: text.length > 60 ? '${text.substring(0, 58)}…' : text,
      x: 0.1 + _rng.nextDouble() * 0.8,
      y: -0.1,
      isCorrect: s['ok'] == true,
    ));
  }

  void _checkCatch() {
    final toRemove = <_FallingItem>[];
    for (final it in _items) {
      // If item reaches bottom (y ~0.88) and basket is nearby
      if (it.y >= 0.85 && it.y <= 0.95 && !it.caught) {
        final dx = (it.x - _basketX).abs();
        if (dx < 0.15) {
          it.caught = true;
          if (it.isCorrect) {
            _correct++;
          } else {
            _wrong++;
          }
          toRemove.add(it);
        }
      }
      // Missed correct → doesn't count against
    }
    for (final it in toRemove) {
      _items.remove(it);
    }
    if (_correct >= _goal && _result == null) {
      _finish();
    } else if (_wrong >= 3 && _result == null) {
      _finish();
    }
  }

  void _finish() {
    _running = false;
    _spawnTimer?.cancel();
    _tickTimer?.cancel();
    final r = GameResult(
      score: _correct.toDouble(),
      max: _goal.toDouble(),
      note: 'Correct: $_correct · Wrong: $_wrong',
    );
    setState(() => _result = r);
    widget.onAnswer(
      isCorrect: _correct >= _goal && _wrong == 0,
      score: r.score,
      answerJson: {'correct': _correct, 'wrong': _wrong},
    );
  }

  void _moveBasket(DragUpdateDetails d, double width) {
    if (!_running || widget.locked) return;
    setState(() => _basketX = (_basketX + d.delta.dx / width).clamp(0.05, 0.95));
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('arcade');

    if (_statements.isEmpty) {
      return GameShell(
        icon: '⭐', label: context.t('ui.answer_catcher'), title: '',
        theme: theme, child: Text(context.t('auto.no_statements_configured')),
      );
    }

    return GameShell(
      icon: '⭐', label: context.t('ui.answer_catcher'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: '✓', value: '$_correct/$_goal'),
        GameStat(label: '✗', value: '$_wrong/3'),
      ],
      result: _result,
      child: LayoutBuilder(builder: (ctx, c) {
        return GestureDetector(
          onHorizontalDragUpdate: (d) => _moveBasket(d, c.maxWidth),
          child: Container(
            height: 380,
            decoration: BoxDecoration(
              color: theme.soft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.accent.withValues(alpha: 0.2)),
            ),
            clipBehavior: Clip.hardEdge,
            child: Stack(
              children: [
                ..._items.map((it) => Positioned(
                      left: it.x * max(0.0, c.maxWidth - 140),
                      top: it.y * (c.maxHeight - 40),
                      width: 140,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: it.isCorrect
                              ? theme.band
                              : AppColors.rose.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          it.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    )),
                // Basket
                Positioned(
                  left: _basketX * max(0.0, c.maxWidth - 100),
                  top: c.maxHeight - 60,
                  width: 100,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: theme.band,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                        bottom: Radius.circular(20),
                      ),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    alignment: Alignment.center,
                    child: const Text('⭐',
                        style: TextStyle(fontSize: 24)),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _FallingItem {
  _FallingItem({
    required this.id,
    required this.text,
    required this.x,
    required this.y,
    required this.isCorrect,
  });
  final int id;
  final String text;
  final double x;
  double y;
  final bool isCorrect;
  bool caught = false;
}
