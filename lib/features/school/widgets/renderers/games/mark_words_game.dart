import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';

class MarkWordsGame extends StatefulWidget {
  const MarkWordsGame({
    super.key,
    required this.payload,
    required this.rtl,
    required this.onAnswer,
    this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;

  @override
  State<MarkWordsGame> createState() => _MarkWordsGameState();
}

class _MarkWordsGameState extends State<MarkWordsGame> {
  final Set<int> _picked = {};
  GameResult? _result;
  bool _reveal = false;

  void _toggle(int i) {
    if (widget.locked || _result != null) return;
    setState(() {
      if (_picked.contains(i)) {
        _picked.remove(i);
      } else {
        _picked.add(i);
      }
    });
  }

  void _check() {
    final tokens = tokenizeMarks(widget.payload['text']?.toString());
    final targets = <int>{};
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i].isTarget) targets.add(i);
    }
    final correct = _picked.intersection(targets).length;
    final wrong = _picked.difference(targets).length;
    final score = (correct - wrong).clamp(0, targets.length);
    final ok = correct == targets.length && wrong == 0;
    final r = GameResult(score: score.toDouble(), max: targets.length.toDouble());
    setState(() => _result = r);
    widget.onAnswer(isCorrect: ok, score: score.toDouble(), answerJson: {'picked': _picked.toList()});
  }

  void _retry() => setState(() { _picked.clear(); _result = null; _reveal = false; });

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('words');
    final title = (widget.payload['title'] ?? '').toString();
    final instruction = (widget.payload['instruction'] ?? 'Tap the correct words').toString();
    final tokens = tokenizeMarks(widget.payload['text']?.toString());
    final frozen = widget.locked || _result != null;

    return GameShell(
      icon: '👆',
      label: context.t('auto.tap_the_words'),
      title: title,
      theme: theme,
      result: _result,
      onRetry: widget.locked ? null : _retry,
      onReveal: _result != null && _result!.ratio < 1 && !_reveal
          ? () => setState(() => _reveal = true)
          : null,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: _picked.isEmpty || frozen ? null : _check,
              style: FilledButton.styleFrom(
                backgroundColor: theme.band,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(context.t('lesson.check'), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: instruction),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4, runSpacing: 4,
            children: List.generate(tokens.length, (i) {
              final tk = tokens[i];
              if (tk.isSpace) return const SizedBox(width: 4);
              if (tk.isPunct) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(tk.word, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                );
              }
              final isPicked = _picked.contains(i);
              final isTarget = tk.isTarget;
              TileState state = isPicked ? TileState.sel : TileState.idle;
              if (_reveal) {
                if (isTarget) {
                  state = TileState.ok;
                } else if (isPicked) {
                  state = TileState.bad;
                }
              } else if (_result != null) {
                if (isTarget && isPicked) {
                  state = TileState.ok;
                } else if (isPicked) {
                  state = TileState.bad;
                } else if (isTarget) {
                  state = TileState.miss;
                }
              }
              return GameTile(
                state: state, theme: theme,
                onTap: () => _toggle(i),
                disabled: frozen,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(tk.word, style: const TextStyle(fontSize: 17)),
              );
            }),
          ),
        ],
      ),
    );
  }
}
