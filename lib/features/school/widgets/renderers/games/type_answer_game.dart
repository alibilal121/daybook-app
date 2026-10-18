import '../../../../../widgets/media/content_image.dart';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class TypeAnswerGame extends StatefulWidget {
  const TypeAnswerGame({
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
  State<TypeAnswerGame> createState() => _TypeAnswerGameState();
}

class _TypeAnswerGameState extends State<TypeAnswerGame> {
  final _ctl = TextEditingController();
  GameResult? _result;
  bool _reveal = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _check() {
    final answers = ((widget.payload['answers'] as List?) ?? [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    if (answers.isEmpty) return;
    final strict = widget.payload['caseSensitive'] == true;
    final userNorm = norm(_ctl.text, strict: strict);
    final ok = answers.any((a) => norm(a, strict: strict) == userNorm);
    final r = GameResult(score: ok ? 1 : 0, max: 1);
    setState(() => _result = r);
    widget.onAnswer(
        isCorrect: ok, score: ok ? 1 : 0, answerJson: {'text': _ctl.text});
  }

  void _retry() {
    setState(() {
      _ctl.clear();
      _result = null;
      _reveal = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('check');
    final question =
        (widget.payload['question'] ?? widget.payload['prompt'] ?? '')
            .toString();
    final hint = (widget.payload['hint'] ?? '').toString();
    final imageUrl = (widget.payload['imageUrl'] ?? '').toString();
    final answers = ((widget.payload['answers'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final frozen = widget.locked || _result != null;

    return GameShell(
      icon: '⌨️',
      label: context.t('auto.type_the_answer'),
      title: question,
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
              onPressed: _ctl.text.trim().isEmpty || frozen ? null : _check,
              style: FilledButton.styleFrom(
                backgroundColor: theme.band,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(context.t('lesson.check'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ContentImage(imageUrl,
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox()),
            ),
            const SizedBox(height: 12),
          ],
          Text(question,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                  height: 1.4)),
          if (hint.isNotEmpty) ...[
            const SizedBox(height: 8),
            GameHint(text: '💡 $hint'),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _ctl,
            enabled: !frozen,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => !frozen ? _check() : null,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: context.t('game.yourAnswer'),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              errorText: _result != null && _result!.ratio < 1 && !_reveal
                  ? context.t('auto.not_quite_try_again')
                  : null,
            ),
          ),
          if (_reveal && answers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.t('ui.answer', {'v0': (answers.first).toString()}),
              style: TextStyle(
                  fontSize: 14, color: p.slate, fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}
