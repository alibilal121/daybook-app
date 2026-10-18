import '../../../../../widgets/media/content_image.dart';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';

class ImageChoiceGame extends StatefulWidget {
  const ImageChoiceGame(
      {super.key,
      required this.payload,
      required this.rtl,
      required this.onAnswer,
      this.locked = false});
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<ImageChoiceGame> createState() => _ImageChoiceGameState();
}

class _ImageChoiceGameState extends State<ImageChoiceGame> {
  int? _picked;
  GameResult? _result;

  List<Map<String, dynamic>> get _options =>
      ((widget.payload['options'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  void _pick(int i) {
    if (widget.locked || _picked != null) return;
    setState(() => _picked = i);
    final ok = i == 0; // first option is correct per schema
    final r = GameResult(score: ok ? 1 : 0, max: 1);
    setState(() => _result = r);
    widget.onAnswer(isCorrect: ok, score: r.score, answerJson: {'picked': i});
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('check');
    final question = (widget.payload['question'] ?? '').toString();
    if (_options.isEmpty) {
      return GameShell(
          icon: '🖼️',
          label: context.t('auto.picture_quiz'),
          title: '',
          theme: theme,
          child: Text(context.t('auto.no_options_configured')));
    }

    return GameShell(
      icon: '🖼️',
      label: context.t('auto.picture_quiz'),
      title: question.isEmpty
          ? (widget.payload['title'] ?? '').toString()
          : question,
      theme: theme,
      result: _result,
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
        children: List.generate(_options.length, (i) {
          final o = _options[i];
          final url = (o['imageUrl'] ?? '').toString();
          final label = (o['label'] ?? '').toString();
          final isPicked = _picked == i;
          final isCorrect = i == 0;
          Color border = theme.accent.withValues(alpha: 0.3);
          if (_picked != null) {
            if (isCorrect) {
              border = Colors.green;
            } else if (isPicked) {
              border = AppColors.rose;
            }
          } else if (isPicked) {
            border = theme.accent;
          }
          return GestureDetector(
            onTap: () => _pick(i),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border, width: 3),
              ),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  Expanded(
                    child: url.isEmpty
                        ? Container(color: theme.soft)
                        : ContentImage(url,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) =>
                                Container(color: theme.soft)),
                  ),
                  if (label.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(label,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
