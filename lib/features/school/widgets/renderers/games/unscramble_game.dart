import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

class UnscrambleGame extends StatefulWidget {
  const UnscrambleGame({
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
  State<UnscrambleGame> createState() => _UnscrambleGameState();
}

class _UnscrambleGameState extends State<UnscrambleGame> {
  int _idx = 0;
  List<int> _order = [];
  GameResult? _result;
  bool _reveal = false;
  bool _wordSolved = false;

  List<Map<String, dynamic>> get _words => ((widget.payload['words'] as List?) ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  @override
  void initState() {
    super.initState();
    _shuffleCurrent();
  }

  void _shuffleCurrent() {
    final words = _words;
    if (_idx >= words.length) return;
    final letters = (words[_idx]['word'] ?? '').toString().split('');
    final seed = hashStr('${_idx}:${words[_idx]['word']}');
    _order = List.generate(letters.length, (i) => i);
    _order = shuffleWithSeed(_order, seed);
    _wordSolved = false;
    _reveal = false;
  }

  String get _currentWord {
    final words = _words;
    if (_idx >= words.length) return '';
    return (words[_idx]['word'] ?? '').toString();
  }

  void _swap(int a, int b) {
    if (widget.locked || _wordSolved) return;
    setState(() {
      final tmp = _order[a];
      _order[a] = _order[b];
      _order[b] = tmp;
    });
  }

  void _checkWord() {
    final letters = _currentWord.split('');
    final attempt = _order.map((i) => letters[i]).join();
    if (attempt == _currentWord) {
      setState(() => _wordSolved = true);
    } else {
      setState(() {
        final seed = hashStr('${_idx}:${_currentWord}:${_order.join()}');
        _order = shuffleWithSeed(_order, seed);
      });
    }
  }

  void _next() {
    if (_idx + 1 < _words.length) {
      setState(() { _idx++; _shuffleCurrent(); });
    } else {
      final r = GameResult(score: _words.length.toDouble(), max: _words.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(isCorrect: true, score: _words.length.toDouble(), answerJson: {'solved': _words.length});
    }
  }

  void _skip() {
    if (_idx + 1 < _words.length) {
      setState(() { _idx++; _shuffleCurrent(); });
    } else {
      final r = GameResult(score: (_idx).toDouble(), max: _words.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(isCorrect: false, score: _idx.toDouble(), answerJson: {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    final words = _words;
    if (words.isEmpty) {
      return GameShell(
        icon: '🔤', label: 'Letter Scramble', title: '',
        theme: theme,
        child: const Text('No words configured'),
      );
    }
    if (_result != null) {
      return GameShell(
        icon: '🔤', label: 'Letter Scramble', title: (widget.payload['title'] ?? '').toString(),
        theme: theme, result: _result,
        child: Center(
          child: Text('Solved ${_result!.score.toInt()} of ${words.length}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final letters = _currentWord.split('');
    final attempt = _order.map((i) => letters[i]).join();
    final hint = (words[_idx]['hint'] ?? '').toString();

    return GameShell(
      icon: '🔤',
      label: 'Letter Scramble',
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: 'Word', value: '${_idx + 1} / ${words.length}')],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hint.isNotEmpty) GameHint(text: '💡 $hint'),
          const SizedBox(height: 8),
          Center(
            child: Text(
              attempt.toUpperCase(),
              style: TextStyle(
                fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4,
                color: _wordSolved ? const Color(0xFF10B981) : p.ink,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8, runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(letters.length, (i) {
              return GameTile(
                state: _wordSolved ? TileState.ok : TileState.idle,
                theme: theme,
                onTap: () {
                  // rotate forward: tap swaps letter with next
                  if (i + 1 < letters.length) _swap(i, i + 1);
                },
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(letters[_order[i]].toUpperCase(),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              );
            }),
          ),
        ],
      ),
      footer: Row(
        children: [
          if (!_wordSolved) ...[
            Expanded(
              child: FilledButton(
                onPressed: _checkWord,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Check', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _skip, child: const Text('Skip')),
          ] else ...[
            Expanded(
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_idx + 1 < words.length ? 'Next' : 'Finish',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
