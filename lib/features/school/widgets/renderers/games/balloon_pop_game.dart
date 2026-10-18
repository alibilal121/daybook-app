import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class BalloonPopGame extends StatefulWidget {
  const BalloonPopGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<BalloonPopGame> createState() => _BalloonPopGameState();
}

class _BalloonPopGameState extends State<BalloonPopGame> {
  final List<_Balloon> _balloons = [];
  int _secondsLeft = 30;
  int _popped = 0;
  int _missed = 0;
  Timer? _timer;
  Timer? _respawnTimer;
  Timer? _floatTimer;
  GameResult? _result;

  List<String> get _correct => ((widget.payload['correct'] as List?) ?? []).map((e) => e.toString()).toList();
  List<String> get _wrong => ((widget.payload['wrong'] as List?) ?? []).map((e) => e.toString()).toList();
  int get _totalSeconds => ((widget.payload['seconds'] as num?)?.toInt() ?? 30).clamp(10, 180);

  @override
  void initState() {
    super.initState();
    if (widget.locked) return;
    _secondsLeft = _totalSeconds;
    _spawnInitial();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || widget.locked) { t.cancel(); return; }
      if (_secondsLeft <= 1) {
        t.cancel();
        _finish();
      } else {
        setState(() => _secondsLeft--);
      }
    });
    // Respawn loop
    _respawnTimer = Timer.periodic(const Duration(milliseconds: 900), (t) {
      if (!mounted || widget.locked || _result != null) { t.cancel(); return; }
      setState(() => _addBalloon());
    });
    // Float loop
    _floatTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (!mounted || widget.locked || _result != null) { t.cancel(); return; }
      setState(() {
        for (final b in _balloons) {
          b.y -= b.speed;
        }
        _balloons.removeWhere((b) => b.y < -0.1);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _respawnTimer?.cancel();
    _floatTimer?.cancel();
    super.dispose();
  }

  void _spawnInitial() {
    for (var i = 0; i < 5; i++) {
      _addBalloon();
    }
  }

  void _addBalloon() {
    if (_correct.isEmpty && _wrong.isEmpty) return;
    final rnd = Random();
    final isCorrect = rnd.nextBool();
    final pool = isCorrect ? _correct : _wrong;
    if (pool.isEmpty) return;
    final label = pool[rnd.nextInt(pool.length)];
    _balloons.add(_Balloon(
      id: DateTime.now().microsecondsSinceEpoch + rnd.nextInt(1000),
      label: label,
      x: rnd.nextDouble(),
      y: 1.05,
      speed: 0.003 + rnd.nextDouble() * 0.003,
      isCorrect: isCorrect,
    ));
  }

  void _pop(_Balloon b) {
    if (widget.locked || _result != null) return;
    setState(() {
      if (b.isCorrect) {
        _popped++;
      } else {
        _missed++;
      }
      _balloons.removeWhere((x) => x.id == b.id);
    });
  }

  void _finish() {
    if (widget.locked || _result != null) return;
    final total = _popped + _missed;
    final r = GameResult(
      score: _popped.toDouble(),
      max: (_popped + _missed).toDouble(),
      note: total > 0 ? 'Popped $_popped of $total' : 'No balloons popped',
    );
    setState(() => _result = r);
    widget.onAnswer(
      isCorrect: _missed == 0 && _popped > 0,
      score: r.score,
      answerJson: {'popped': _popped, 'missed': _missed},
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('arcade');

    return GameShell(
      icon: '🎈', label: context.t('ui.balloon_pop'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: context.t('game.time'), value: '${_secondsLeft}s'),
        GameStat(label: '✓', value: '$_popped'),
        GameStat(label: '✗', value: '$_missed'),
      ],
      result: _result,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: (widget.payload['prompt'] ?? 'Pop only the correct balloons!').toString()),
          const SizedBox(height: 4),
          Container(
            height: 320,
            decoration: BoxDecoration(
              color: theme.soft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.accent.withValues(alpha: 0.2)),
            ),
            clipBehavior: Clip.hardEdge,
            child: LayoutBuilder(builder: (ctx, c) {
              return Stack(
                children: _balloons.map((b) {
                  return Positioned(
                    left: b.x * (c.maxWidth - 80),
                    top: b.y * (c.maxHeight - 60),
                    child: GestureDetector(
                      onTap: () => _pop(b),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: b.isCorrect
                              ? theme.band
                              : AppColors.rose.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(b.label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Balloon {
  _Balloon({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    required this.speed,
    required this.isCorrect,
  });
  final int id;
  final String label;
  final double x;
  double y;
  final double speed;
  final bool isCorrect;
}
