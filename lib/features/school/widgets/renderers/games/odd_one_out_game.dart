import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

class OddOneOutGame extends StatefulWidget {
  const OddOneOutGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<OddOneOutGame> createState() => _OddOneOutGameState();
}

class _OddOneOutGameState extends State<OddOneOutGame> {
  int _idx = 0;
  int? _picked;
  GameResult? _result;
  bool _reveal = false;

  List<Map<String, dynamic>> get _rounds => ((widget.payload['rounds'] as List?) ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  void _pick(int i) {
    if (widget.locked || _picked != null) return;
    setState(() => _picked = i);
  }

  void _next() {
    if (_idx + 1 < _rounds.length) {
      setState(() { _idx++; _picked = null; _reveal = false; });
    } else {
      final correct = _picked == 0 ? _rounds.length : _idx;
      final r = GameResult(score: correct.toDouble(), max: _rounds.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(isCorrect: correct == _rounds.length, score: correct.toDouble(), answerJson: {});
    }
  }

  void _retry() => setState(() { _idx = 0; _picked = null; _result = null; _reveal = false; });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('logic');
    final rounds = _rounds;
    if (rounds.isEmpty) {
      return GameShell(icon: '🕵️', label: 'Odd One Out', title: '',
          theme: theme, child: const Text('No rounds configured'));
    }
    final round = rounds[_idx];
    final items = ((round['items'] as List?) ?? []).map((e) => e.toString()).toList();
    final why = (round['why'] ?? '').toString();

    return GameShell(
      icon: '🕵️', label: 'Odd One Out',
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: 'Round', value: '${_idx + 1} / ${rounds.length}')],
      result: _result,
      onRetry: widget.locked ? null : _retry,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Which one doesn\'t belong?',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.slate)),
          const SizedBox(height: 16),
          ...List.generate(items.length, (i) {
            final isCorrect = i == 0; // first is always odd per schema
            TileState state = TileState.idle;
            if (_picked != null) {
              if (i == _picked) {
                state = isCorrect ? TileState.ok : TileState.bad;
              } else if (isCorrect && _reveal) {
                state = TileState.miss;
              }
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: GameTile(
                  state: state, theme: theme,
                  onTap: () => _pick(i),
                  disabled: _picked != null || widget.locked,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: Text(items[i], style: const TextStyle(fontSize: 16)),
                ),
              ),
            );
          }),
          if (_picked != null && why.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('✓ $why',
                style: TextStyle(fontSize: 13, color: p.slate, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
      footer: _picked != null && _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_idx + 1 < rounds.length ? 'Next' : 'Finish',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
    );
  }
}
