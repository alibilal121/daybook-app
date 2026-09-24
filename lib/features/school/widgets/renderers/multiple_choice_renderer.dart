import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
import 'renderer_registry.dart';

class MultipleChoiceRenderer extends StatefulWidget {
  const MultipleChoiceRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<MultipleChoiceRenderer> createState() => _MultipleChoiceRendererState();
}

class _MultipleChoiceRendererState extends State<MultipleChoiceRenderer> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final p = widget.payload;
    final question = p['question'] as String? ?? '';
    final options = (p['options'] as List?)?.cast<dynamic>() ?? [];
    final correct = (p['correct_index'] as num?)?.toInt() ?? -1;
    final locked = widget.locked;

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.4)),
          ),
          ...options.asMap().entries.map((e) {
            final i = e.key;
            final label = e.value.toString();
            final isSelected = _selected == i;
            final isCorrect = locked && i == correct;
            final isWrong = locked && isSelected && i != correct;

            Color borderColor = c.border;
            Color bg = c.surface;
            if (isCorrect) { borderColor = c.success; bg = c.success.withValues(alpha: 0.12); }
            else if (isWrong) { borderColor = c.danger; bg = c.danger.withValues(alpha: 0.12); }
            else if (isSelected) { borderColor = c.primary; bg = c.primarySubtle; }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: locked ? null : () => setState(() => _selected = i),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: bg,
                    border: Border.all(color: borderColor, width: 2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(String.fromCharCode(65 + i),
                          style: TextStyle(fontWeight: FontWeight.bold, color: c.textMuted)),
                      ),
                      Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
                      if (isCorrect) const Text('✅', style: TextStyle(fontSize: 18)),
                      if (isWrong) const Text('❌', style: TextStyle(fontSize: 18)),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (!locked) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _selected == null ? null : () {
                  final correct = (p['correct_index'] as num?)?.toInt() ?? -1;
                  widget.onAnswer(
                    isCorrect: _selected == correct,
                    score: _selected == correct ? 1 : 0,
                    answerJson: {'selected_index': _selected},
                    distractorIndex: _selected,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.success,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('lesson.check'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
          if (locked && p['explanation'] != null) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('💡 ${p['explanation']}', style: const TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}
