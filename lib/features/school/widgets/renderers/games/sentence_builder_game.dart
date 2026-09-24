import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class SentenceBuilderGame extends StatefulWidget {
  const SentenceBuilderGame({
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
  State<SentenceBuilderGame> createState() => _SentenceBuilderGameState();
}

class _SentenceBuilderGameState extends State<SentenceBuilderGame> {
  int _idx = 0;
  List<String> _bank = [];
  List<String> _built = [];
  GameResult? _result;

  List<Map<String, dynamic>> get _sentences => ((widget.payload['sentences'] as List?) ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  @override
  void initState() {
    super.initState();
    _shuffleCurrent();
  }

  void _shuffleCurrent() {
    final s = _sentences;
    if (_idx >= s.length) return;
    final target = (s[_idx]['text'] ?? '').toString();
    final words = target.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final seed = hashStr('$_idx:$target');
    _bank = shuffleWithSeed(words, seed);
    _built = [];
  }

  String get _target {
    final s = _sentences;
    if (_idx >= s.length) return '';
    return (s[_idx]['text'] ?? '').toString();
  }

  void _pick(String word) {
    if (widget.locked) return;
    setState(() {
      _bank.remove(word);
      _built.add(word);
    });
  }

  void _unpick(String word) {
    if (widget.locked) return;
    setState(() {
      _built.remove(word);
      _bank.add(word);
    });
  }

  void _check() {
    final attempt = _built.join(' ');
    final ok = norm(attempt) == norm(_target);
    if (ok && _idx + 1 < _sentences.length) {
      setState(() {
        _idx++;
        _shuffleCurrent();
      });
      return;
    }
    if (ok) {
      final r = GameResult(score: _sentences.length.toDouble(), max: _sentences.length.toDouble());
      setState(() => _result = r);
      widget.onAnswer(isCorrect: true, score: r.score, answerJson: {});
      return;
    }
    // Not ok — shuffle and show error via result state
    final r = GameResult(score: _idx.toDouble(), max: _sentences.length.toDouble(), note: context.t('auto.check_the_word_order'));
    setState(() => _result = r);
    widget.onAnswer(isCorrect: false, score: r.score, answerJson: {'attempt': attempt});
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('words');
    final sentences = _sentences;
    if (sentences.isEmpty) {
      return GameShell(icon: '🧱', label: context.t('auto.sentence_builder'), title: '',
          theme: theme, child: Text(context.t('auto.no_sentences_configured')));
    }

    final hint = (sentences[_idx]['hint'] ?? '').toString();

    return GameShell(
      icon: '🧱',
      label: context.t('auto.sentence_builder'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: context.t('auto.sentence'), value: '${_idx + 1} / ${sentences.length}')],
      result: _result,
      onRetry: widget.locked ? null : () => setState(() { _result = null; _shuffleCurrent(); }),
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: _built.isEmpty || _result != null ? null : _check,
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
          if (hint.isNotEmpty) GameHint(text: '💡 $hint'),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(minHeight: 70),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line, width: 2),
            ),
            child: Wrap(
              spacing: 6, runSpacing: 6,
              children: _built.map((w) => GameTile(
                state: TileState.sel, theme: theme,
                onTap: () => _unpick(w),
                child: Text(w),
              )).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6, runSpacing: 6,
            children: _bank.map((w) => GameTile(
              state: TileState.idle, theme: theme,
              onTap: () => _pick(w),
              child: Text(w),
            )).toList(),
          ),
        ],
      ),
    );
  }
}
