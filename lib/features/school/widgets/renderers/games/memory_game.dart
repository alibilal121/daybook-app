import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class MemoryGame extends StatefulWidget {
  const MemoryGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  late List<Map<String, dynamic>> _cards;
  final Set<int> _flipped = {};
  final Set<int> _matched = {};
  int? _firstIdx;
  bool _checking = false;
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    final pairs = ((widget.payload['pairs'] as List?) ?? [])
        .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final cards = <Map<String, dynamic>>[];
    for (var i = 0; i < pairs.length; i++) {
      final a = (pairs[i]['a'] ?? '').toString();
      final b = (pairs[i]['b'] ?? '').toString();
      cards.add({'pair': i, 'label': a});
      cards.add({'pair': i, 'label': b});
    }
    _cards = shuffleWithSeed(cards, hashStr(pairs.map((p) => '${p['a']}-${p['b']}').join('|')));
  }

  void _flip(int i) {
    if (widget.locked || _result != null) return;
    if (_checking || _flipped.contains(i) || _matched.contains(i)) return;
    setState(() {
      _flipped.add(i);
      if (_firstIdx == null) {
        _firstIdx = i;
      } else {
        final a = _firstIdx!;
        final b = i;
        if (_cards[a]['pair'] == _cards[b]['pair']) {
          _matched.addAll([a, b]);
          _firstIdx = null;
          _flipped.removeAll([a, b]);
          if (_matched.length == _cards.length) {
            final r = GameResult(score: (_cards.length ~/ 2).toDouble(), max: (_cards.length ~/ 2).toDouble());
            setState(() => _result = r);
            widget.onAnswer(isCorrect: true, score: r.score, answerJson: {});
          }
        } else {
          _checking = true;
          Future.delayed(const Duration(milliseconds: 800), () {
            if (!mounted) return;
            setState(() {
              _flipped.removeAll([a, b]);
              _firstIdx = null;
              _checking = false;
            });
          });
        }
      }
    });
  }

  void _retry() {
    final pairs = ((widget.payload['pairs'] as List?) ?? [])
        .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final cards = <Map<String, dynamic>>[];
    for (var i = 0; i < pairs.length; i++) {
      cards.add({'pair': i, 'label': (pairs[i]['a'] ?? '').toString()});
      cards.add({'pair': i, 'label': (pairs[i]['b'] ?? '').toString()});
    }
    setState(() {
      _cards = shuffleWithSeed(cards, hashStr('retry:${DateTime.now().millisecondsSinceEpoch}'));
      _flipped.clear();
      _matched.clear();
      _firstIdx = null;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('logic');
    final title = (widget.payload['title'] ?? '').toString();
    if (_cards.isEmpty) {
      return GameShell(icon: '🃏', label: context.t('auto.memory_match'), title: '',
          theme: theme, child: Text(context.t('auto.no_pairs_configured')));
    }

    return GameShell(
      icon: '🃏', label: context.t('auto.memory_match'), title: title, theme: theme,
      stats: [GameStat(label: context.t('game.pairs'), value: '${_matched.length ~/ 2} / ${_cards.length ~/ 2}')],
      result: _result,
      onRetry: widget.locked ? null : _retry,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.0,
        ),
        itemCount: _cards.length,
        itemBuilder: (_, i) {
          final isOpen = _flipped.contains(i) || _matched.contains(i);
          final isMatched = _matched.contains(i);
          return GestureDetector(
            onTap: () => _flip(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: isMatched ? theme.soft : (isOpen ? Colors.white : theme.band),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isMatched ? theme.accent : Colors.transparent, width: 2),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(8),
              child: isOpen
                  ? Text((_cards[i]['label'] ?? '').toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700,
                          color: isMatched ? theme.dark : p.ink))
                  : const Text('?', style: TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.w900)),
            ),
          );
        },
      ),
    );
  }
}
