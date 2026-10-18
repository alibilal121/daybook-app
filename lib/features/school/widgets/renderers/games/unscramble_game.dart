import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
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

  bool _wordSolved = false;
  int _solvedCount = 0;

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
    final seed = hashStr('$_idx:${words[_idx]['word']}');
    _order = List.generate(letters.length, (i) => i);
    _order = shuffleWithSeed(_order, seed);
    _wordSolved = false;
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
    if (widget.locked || _wordSolved) return;
    final letters = _currentWord.split('');
    final attempt = _order.map((i) => letters[i]).join();
    if (attempt == _currentWord) {
      setState(() { _wordSolved = true; _solvedCount++; });
    } else {
      setState(() {
        final seed = hashStr('$_idx:$_currentWord:${_order.join()}');
        _order = shuffleWithSeed(_order, seed);
      });
    }
  }

  void _next() {
    if (widget.locked || _result != null) return;
    if (_idx + 1 < _words.length) {
      setState(() { _idx++; _shuffleCurrent(); });
    } else {
      final r = GameResult(score: _solvedCount.toDouble(), max: _words.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(
        isCorrect: _solvedCount == _words.length,
        score: _solvedCount.toDouble(),
        answerJson: {'solved': _solvedCount},
      );
    }
  }

  void _skip() {
    if (widget.locked || _result != null) return;
    if (_idx + 1 < _words.length) {
      setState(() { _idx++; _shuffleCurrent(); });
    } else {
      final r = GameResult(score: _solvedCount.toDouble(), max: _words.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(
        isCorrect: _solvedCount == _words.length,
        score: _solvedCount.toDouble(),
        answerJson: {'solved': _solvedCount},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    final words = _words;
    if (words.isEmpty) {
      return GameShell(
        icon: '🔤', label: context.t('auto.letter_scramble'), title: '',
        theme: theme,
        child: Text(context.t('auto.no_words_configured')),
      );
    }
    if (_result != null) {
      return GameShell(
        icon: '🔤', label: context.t('auto.letter_scramble'), title: (widget.payload['title'] ?? '').toString(),
        theme: theme, result: _result,
        child: Center(
          child: Text(context.t('ui.solved_of', {'v0': (_result!.score.toInt()).toString(), 'v1': (words.length).toString()}),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final letters = _currentWord.split('');
    final attempt = _order.map((i) => letters[i]).join();
    final hint = (words[_idx]['hint'] ?? '').toString();

    return GameShell(
      icon: '🔤',
      label: context.t('auto.letter_scramble'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: context.t('game.word'), value: '${_idx + 1} / ${words.length}')],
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
                child: Text(context.t('lesson.check'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _skip, child: Text(context.t('common.skip'))),
          ] else ...[
            Expanded(
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_idx + 1 < words.length ? context.t('common.next') : context.t('game.finish'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ],
      ),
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
    );
  }
}
