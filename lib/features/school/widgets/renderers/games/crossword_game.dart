import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

class CrosswordGame extends StatefulWidget {
  const CrosswordGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<CrosswordGame> createState() => _CrosswordGameState();
}

class _CrosswordGameState extends State<CrosswordGame> {
  late List<Map<String, dynamic>> _entries;
  final Map<int, String> _answers = {};
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    _entries = ((widget.payload['entries'] as List?) ?? [])
        .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  bool _checkWord(int i) {
    final entry = _entries[i];
    final answer = (entry['answer'] ?? '').toString().toUpperCase();
    final attempt = (_answers[i] ?? '').toUpperCase();
    return attempt == answer;
  }

  void _check() {
    final correct = List.generate(_entries.length, (i) => _checkWord(i) ? 1 : 0)
        .fold<int>(0, (a, b) => a + b);
    final r = GameResult(score: correct.toDouble(), max: _entries.length.toDouble());
    setState(() => _result = r);
    widget.onAnswer(isCorrect: correct == _entries.length, score: correct.toDouble(), answerJson: {});
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    final title = (widget.payload['title'] ?? '').toString();
    if (_entries.isEmpty) {
      return GameShell(icon: '✖️', label: 'Crossword', title: '',
          theme: theme, child: const Text('No entries configured'));
    }

    return GameShell(
      icon: '✖️', label: 'Crossword', title: title, theme: theme,
      result: _result,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...List.generate(_entries.length, (i) {
            final e = _entries[i];
            final clue = (e['clue'] ?? '').toString();
            final answer = (e['answer'] ?? '').toString();
            final value = _answers[i] ?? '';
            final correct = _result != null && _checkWord(i);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}. $clue',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
                  const SizedBox(height: 6),
                  TextField(
                    enabled: widget.locked || _result == null,
                    maxLength: answer.length,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (v) => setState(() => _answers[i] = v),
                    style: TextStyle(
                      letterSpacing: 6, fontSize: 18, fontWeight: FontWeight.w900,
                      color: correct ? const Color(0xFF10B981) : p.ink,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '_' * answer.length,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      errorText: _result != null && !correct ? 'Correct: ${answer.toUpperCase()}' : null,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      footer: _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _answers.values.every((v) => v.trim().isNotEmpty) ? _check : null,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Check', style: TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
    );
  }
}
