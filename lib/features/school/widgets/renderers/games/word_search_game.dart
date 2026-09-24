import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class WordSearchGame extends StatefulWidget {
  const WordSearchGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<WordSearchGame> createState() => _WordSearchGameState();
}

class _WordSearchGameState extends State<WordSearchGame> {
  late List<List<String>> _grid;
  late int _size;
  late List<String> _words;
  final List<List<int>> _found = [];
  List<int>? _start;
  List<int>? _end;
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    _words = ((widget.payload['words'] as List?) ?? [])
        .map((e) => e.toString().toUpperCase()).where((w) => w.isNotEmpty).toList();
    _size = ((widget.payload['size'] as num?)?.toInt() ?? 10).clamp(6, 16);
    _buildGrid();
  }

  void _buildGrid() {
    final rnd = Random(hashStr(_words.join('|')));
    _grid = List.generate(_size, (_) => List.filled(_size, ''));
    final allowReverse = widget.payload['allowReverse'] == true;

    for (final word in _words) {
      if (word.length > _size) continue;
      var placed = false;
      for (var attempt = 0; attempt < 60 && !placed; attempt++) {
        final dirs = [
          [0, 1], [1, 0], [0, -1], [-1, 0],
          [1, 1], [1, -1], [-1, 1], [-1, -1],
        ];
        if (!allowReverse && rnd.nextBool()) continue;
        final d = dirs[rnd.nextInt(dirs.length)];
        final r0 = rnd.nextInt(_size);
        final c0 = rnd.nextInt(_size);
        final r1 = r0 + d[0] * (word.length - 1);
        final c1 = c0 + d[1] * (word.length - 1);
        if (r1 < 0 || r1 >= _size || c1 < 0 || c1 >= _size) continue;
        var ok = true;
        for (var i = 0; i < word.length; i++) {
          final cell = _grid[r0 + d[0] * i][c0 + d[1] * i];
          if (cell.isNotEmpty && cell != word[i]) { ok = false; break; }
        }
        if (!ok) continue;
        for (var i = 0; i < word.length; i++) {
          _grid[r0 + d[0] * i][c0 + d[1] * i] = word[i];
        }
        placed = true;
      }
    }
    const fill = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    for (var r = 0; r < _size; r++) {
      for (var c = 0; c < _size; c++) {
        if (_grid[r][c].isEmpty) _grid[r][c] = fill[rnd.nextInt(fill.length)];
      }
    }
  }

  void _tapCell(int r, int c) {
    if (widget.locked || _result != null) return;
    setState(() {
      if (_start == null || (_start != null && _end != null)) {
        _start = [r, c];
        _end = null;
      } else {
        _end = [r, c];
        _checkSelection();
      }
    });
  }

  void _checkSelection() {
    if (_start == null || _end == null) return;
    final a = _start!, b = _end!;
    final dr = b[0] - a[0], dc = b[1] - a[1];
    if (dr != 0 && dc != 0 && dr.abs() != dc.abs()) {
      _start = null; _end = null; return;
    }
    final steps = max(dr.abs(), dc.abs());
    final sr = dr == 0 ? 0 : dr ~/ dr.abs();
    final sc = dc == 0 ? 0 : dc ~/ dc.abs();
    final word = List.generate(steps + 1, (i) => _grid[a[0] + sr * i][a[1] + sc * i]).join();
    final rev = word.split('').reversed.join();
    if (_words.contains(word) || _words.contains(rev)) {
      _found.add([a[0], a[1], b[0], b[1]]);
      if (_found.length == _words.length) {
        final r = GameResult(score: _words.length.toDouble(), max: _words.length.toDouble());
        setState(() => _result = r);
        widget.onAnswer(isCorrect: true, score: r.score, answerJson: {});
      }
    }
    _start = null; _end = null;
  }

  bool _isHighlighted(int r, int c) {
    for (final f in _found) {
      final a = [f[0], f[1]], b = [f[2], f[3]];
      final dr = b[0] - a[0], dc = b[1] - a[1];
      final steps = max(dr.abs(), dc.abs());
      final sr = dr == 0 ? 0 : dr ~/ dr.abs();
      final sc = dc == 0 ? 0 : dc ~/ dc.abs();
      for (var i = 0; i <= steps; i++) {
        if (a[0] + sr * i == r && a[1] + sc * i == c) return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    if (_words.isEmpty) {
      return GameShell(icon: '🔎', label: context.t('auto.word_search'), title: '',
          theme: theme, child: Text(context.t('auto.no_words_configured')));
    }

    return GameShell(
      icon: '🔎', label: context.t('auto.word_search'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: context.t('game.found'), value: '${_found.length} / ${_words.length}')],
      result: _result,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 8, runSpacing: 4,
              children: _words.map((w) {
                final done = _found.length == _words.length;
                return Text(w,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13,
                        color: done ? theme.dark : p.slate,
                        decoration: done ? TextDecoration.lineThrough : null));
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _size, mainAxisSpacing: 2, crossAxisSpacing: 2,
              ),
              itemCount: _size * _size,
              itemBuilder: (_, idx) {
                final r = idx ~/ _size, c = idx % _size;
                final hl = _isHighlighted(r, c);
                final isStart = _start != null && _start![0] == r && _start![1] == c;
                return GestureDetector(
                  onTap: () => _tapCell(r, c),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isStart ? theme.accent : (hl ? theme.soft : Colors.white),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: p.line, width: 0.5),
                    ),
                    child: Text(_grid[r][c],
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700,
                            color: isStart ? Colors.white : (hl ? theme.dark : p.ink))),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
