import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../gamekit/game_kit.dart';

import '../../../../../core/i18n/l10n.dart';
class SortOrderGame extends StatefulWidget {
  const SortOrderGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<SortOrderGame> createState() => _SortOrderGameState();
}

class _SortOrderGameState extends State<SortOrderGame> {
  late List<String> _order;
  late List<String> _correct;
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    _correct = ((widget.payload['items'] as List?) ?? []).map((e) => e.toString()).toList();
    final seed = hashStr(_correct.join('|'));
    _order = shuffleWithSeed(_correct, seed);
  }

  void _move(int from, int to) {
    if (widget.locked || _result != null) return;
    if (to < 0 || to >= _order.length) return;
    setState(() {
      final item = _order.removeAt(from);
      _order.insert(to, item);
    });
  }

  void _check() {
    final ok = _order.join('|') == _correct.join('|');
    final correctCount = List.generate(_order.length, (i) => _order[i] == _correct[i] ? 1 : 0)
        .fold<int>(0, (a, b) => a + b);
    final r = GameResult(score: correctCount.toDouble(), max: _correct.length.toDouble());
    setState(() => _result = r);
    widget.onAnswer(isCorrect: ok, score: correctCount.toDouble(), answerJson: {'order': _order});
  }

  void _retry() {
    final seed = hashStr('retry:${_correct.join('|')}');
    setState(() {
      _order = shuffleWithSeed(_correct, seed);
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('logic');
    final title = (widget.payload['title'] ?? '').toString();
    final instruction = (widget.payload['instruction'] ?? 'Put in the correct order').toString();
    if (_correct.isEmpty) {
      return GameShell(icon: '🔢', label: context.t('auto.put_in_order'), title: '',
          theme: theme, child: Text(context.t('auto.no_items_configured')));
    }

    return GameShell(
      icon: '🔢', label: context.t('auto.put_in_order'), title: title, theme: theme,
      result: _result,
      onRetry: widget.locked ? null : _retry,
      footer: _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _check,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('lesson.check'), style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: instruction),
          const SizedBox(height: 4),
          ...List.generate(_order.length, (i) {
            final w = _order[i];
            TileState state = TileState.idle;
            if (_result != null) {
              state = w == _correct[i] ? TileState.ok : TileState.bad;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.soft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${i + 1}',
                        style: TextStyle(fontWeight: FontWeight.w900, color: theme.dark)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GameTile(
                      state: state, theme: theme,
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(w, style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    children: [
                      IconButton(
                        icon: const Icon(LucideIcons.chevronUp),
                        onPressed: i > 0 ? () => _move(i, i - 1) : null,
                        iconSize: 20, padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.chevronDown),
                        onPressed: i < _order.length - 1 ? () => _move(i, i + 1) : null,
                        iconSize: 20, padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
