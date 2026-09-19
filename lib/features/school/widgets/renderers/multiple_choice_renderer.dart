import 'package:flutter/material.dart';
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

            Color borderColor = const Color(0xFFE4E4E7);
            Color bg = Colors.white;
            if (isCorrect) { borderColor = const Color(0xFF10B981); bg = const Color(0xFFECFDF5); }
            else if (isWrong) { borderColor = const Color(0xFFF43F5E); bg = const Color(0xFFFEF2F2); }
            else if (isSelected) { borderColor = const Color(0xFF0EA5E9); bg = const Color(0xFFF0F9FF); }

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
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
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
                  backgroundColor: const Color(0xFF059669),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Check', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
          if (locked && p['explanation'] != null) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F4F5),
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
