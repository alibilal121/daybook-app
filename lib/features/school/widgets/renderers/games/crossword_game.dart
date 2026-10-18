import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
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

class _CrosswordGameState extends State<CrosswordGame>
    with AutomaticKeepAliveClientMixin<CrosswordGame> {
  late List<Map<String, dynamic>> _entries;
  late List<TextEditingController> _ctrls;
  GameResult? _result;

  // Lesson/review screens render blocks in a ListView.builder, which — per
  // Flutter's default SliverChildBuilderDelegate behavior — disposes
  // off-screen list items (and recreates them fresh, losing State) once they
  // scroll outside the cache extent. Without this, scrolling the crossword
  // out of view and back would silently wipe every typed answer. Explicit
  // per-cell controllers (instead of TextField's implicit ones) make the
  // text state ours to keep alive here, rather than tied to Element identity.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _entries = ((widget.payload['entries'] as List?) ?? [])
        .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    _ctrls = List.generate(_entries.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final ctrl in _ctrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  bool _checkWord(int i) {
    final entry = _entries[i];
    final answer = (entry['answer'] ?? '').toString().toUpperCase();
    final attempt = _ctrls[i].text.toUpperCase();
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
    super.build(context); // required by AutomaticKeepAliveClientMixin
    final p = AppPalette.of(context);
    final c = DbColors.of(context);
    final theme = themeForCategory('words');
    final title = (widget.payload['title'] ?? '').toString();
    if (_entries.isEmpty) {
      return GameShell(icon: '✖️', label: context.t('game.crossword'), title: '',
          theme: theme, child: Text(context.t('auto.no_entries_configured')));
    }

    return GameShell(
      icon: '✖️', label: context.t('game.crossword'), title: title, theme: theme,
      result: _result,
      footer: _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _ctrls.every((ctrl) => ctrl.text.trim().isNotEmpty) ? _check : null,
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
          ...List.generate(_entries.length, (i) {
            final e = _entries[i];
            final clue = (e['clue'] ?? '').toString();
            final answer = (e['answer'] ?? '').toString();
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
                    controller: _ctrls[i],
                    enabled: widget.locked || _result == null,
                    maxLength: answer.length,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      letterSpacing: 6, fontSize: 18, fontWeight: FontWeight.w900,
                      color: correct ? c.success : p.ink,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '_' * answer.length,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      errorText: _result != null && !correct ? context.t('ui.correct_06942c', {'v0': (answer.toUpperCase()).toString()}) : null,
                    ),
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
