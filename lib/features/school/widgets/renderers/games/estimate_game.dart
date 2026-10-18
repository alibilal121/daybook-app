import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';
class EstimateGame extends StatefulWidget {
  const EstimateGame({super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false});
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<EstimateGame> createState() => _EstimateGameState();
}

class _EstimateGameState extends State<EstimateGame> {
  late double _value;
  GameResult? _result;
  bool _reveal = false;

  double get _min => (widget.payload['min'] as num?)?.toDouble() ?? 0;
  double get _max {
    final raw = (widget.payload['max'] as num?)?.toDouble() ?? 100;
    return raw > _min ? raw : _min + 1;
  }
  double get _step {
    final raw = (widget.payload['step'] as num?)?.toDouble() ?? 1;
    return raw > 0 ? raw : 1;
  }
  double get _answer => (widget.payload['answer'] as num?)?.toDouble() ?? 50;
  double get _tolerance => (widget.payload['tolerance'] as num?)?.toDouble() ?? 5;

  @override
  void initState() {
    super.initState();
    _value = (_min + _max) / 2;
  }

  void _check() {
    if (widget.locked || _result != null) return;
    final diff = (_value - _answer).abs();
    final ok = diff <= _tolerance;
    final r = GameResult(
      score: ok ? 1 : 0,
      max: 1,
      note: ok
          ? 'Within ${_tolerance.toStringAsFixed(0)} of the answer'
          : 'Off by ${diff.toStringAsFixed(0)}',
    );
    setState(() => _result = r);
    widget.onAnswer(isCorrect: ok, score: r.score, answerJson: {'value': _value});
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('check');
    final p = AppPalette.of(context);
    final question = (widget.payload['question'] ?? '').toString();
    final unit = (widget.payload['unit'] ?? '').toString();

    return GameShell(
      icon: '🎚️', label: context.t('auto.guess_the_number'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      result: _result,
      onReveal: _result != null && _result!.ratio < 1 && !_reveal
          ? () => setState(() => _reveal = true)
          : null,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: (_result != null || widget.locked) ? null : _check,
              style: FilledButton.styleFrom(
                backgroundColor: theme.band,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(context.t('auto.submit_guess'), style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(question,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink, height: 1.4)),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${_value.toStringAsFixed(0)}${unit.isNotEmpty ? " $unit" : ""}',
              style: TextStyle(
                fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: -1.5,
                color: _result == null
                    ? p.ink
                    : (_result!.ratio > 0 ? Colors.green : AppColors.rose),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Slider(
            value: _value.clamp(_min, _max),
            min: _min,
            max: _max,
            divisions: ((_max - _min) / _step).round().clamp(1, 100),
            activeColor: theme.band,
            onChanged: (_result == null && !widget.locked)
                ? (v) => setState(() => _value = v)
                : null,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$_min', style: TextStyle(fontSize: 11, color: p.slate)),
              Text('$_max', style: TextStyle(fontSize: 11, color: p.slate)),
            ],
          ),
          if (_reveal) ...[
            const SizedBox(height: 16),
            Text(context.t('ui.answer', {'v0': (_answer).toString()}),
                style: TextStyle(fontSize: 13, color: p.slate, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }
}
