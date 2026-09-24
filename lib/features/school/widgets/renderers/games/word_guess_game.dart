import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class WordGuessGame extends StatefulWidget {
  const WordGuessGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<WordGuessGame> createState() => _WordGuessGameState();
}

class _WordGuessGameState extends State<WordGuessGame> {
  int _idx = 0;
  late Set<String> _guessed;
  late int _livesLeft;
  GameResult? _result;
  bool _solved = false;
  bool _wordFailed = false;

  List<Map<String, dynamic>> get _words => ((widget.payload['words'] as List?) ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  int get _maxLives => ((widget.payload['lives'] as num?)?.toInt() ?? 6).clamp(1, 12);

  @override
  void initState() {
    super.initState();
    _guessed = {};
    _livesLeft = _maxLives;
  }

  String get _currentWord {
    final w = _words;
    if (_idx >= w.length) return '';
    return (w[_idx]['word'] ?? '').toString().toLowerCase();
  }

  void _guess(String letter) {
    if (widget.locked || _solved || _wordFailed) return;
    if (_guessed.contains(letter)) return;
    setState(() {
      _guessed.add(letter);
      if (!_currentWord.contains(letter)) {
        _livesLeft--;
        if (_livesLeft <= 0) _wordFailed = true;
      } else if (_currentWord.split('').every((c) => _guessed.contains(c) || c == ' ')) {
        _solved = true;
      }
    });
  }

  void _next() {
    if (_idx + 1 < _words.length) {
      setState(() {
        _idx++;
        _guessed = {};
        _livesLeft = _maxLives;
        _solved = false;
        _wordFailed = false;
      });
    } else {
      final passed = _words.length - (_wordFailed ? 1 : 0);
      final r = GameResult(score: passed.toDouble(), max: _words.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(isCorrect: passed == _words.length, score: passed.toDouble(), answerJson: {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    final words = _words;
    if (words.isEmpty) {
      return GameShell(icon: '❤️', label: context.t('auto.word_guess'), title: '',
          theme: theme, child: Text(context.t('auto.no_words_configured')));
    }
    final word = _currentWord;
    final hint = (words[_idx]['hint'] ?? '').toString();

    return GameShell(
      icon: '❤️', label: context.t('auto.word_guess'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(label: context.t('game.word'), value: '${_idx + 1} / ${words.length}'),
        GameStat(label: context.t('auto.lives'), value: '❤ $_livesLeft'),
      ],
      result: _result,
      footer: (_solved || _wordFailed) && _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(_idx + 1 < words.length ? context.t('common.next') : context.t('game.finish'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hint.isNotEmpty) GameHint(text: '💡 $hint'),
          const SizedBox(height: 8),
          Center(
            child: Wrap(
              spacing: 6, runSpacing: 6,
              alignment: WrapAlignment.center,
              children: word.split('').map((c) {
                final show = _guessed.contains(c) || c == ' ' || _solved || _wordFailed;
                return Container(
                  width: 34, height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.ink, width: 3)),
                  ),
                  child: Text(
                    show ? c.toUpperCase() : '',
                    style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w900,
                      color: _solved ? const Color(0xFF10B981) : (_wordFailed ? const Color(0xFFE11D48) : p.ink),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 4, runSpacing: 4,
            alignment: WrapAlignment.center,
            children: 'abcdefghijklmnopqrstuvwxyz'.split('').map((c) {
              final used = _guessed.contains(c);
              final correct = used && word.contains(c);
              return GestureDetector(
                onTap: () => _guess(c),
                child: Container(
                  width: 34, height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: correct ? theme.soft : (used ? p.paper : Colors.white),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: correct ? theme.accent : p.line, width: 1.5,
                    ),
                  ),
                  child: Text(c.toUpperCase(),
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800,
                          color: correct ? theme.dark : (used ? p.slate : p.ink))),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
