import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
import 'renderer_registry.dart';

class DragMatchRenderer extends StatefulWidget {
  const DragMatchRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<DragMatchRenderer> createState() => _DragMatchRendererState();
}

class _DragMatchRendererState extends State<DragMatchRenderer> {
  final Map<int, int> _matches = {};
  int? _pickLeft;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final p = widget.payload;
    final left = (p['left_items'] as List?)?.cast<String>() ?? [];
    final right = (p['right_items'] as List?)?.cast<String>() ?? [];
    final pairs = (p['correct_pairs'] as List?) ?? [];
    final locked = widget.locked;

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(locked ? context.t('auto.result_2') : context.t('auto.tap_a_left_item_then_its_match_on_the_right'),
            style: TextStyle(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(
                children: left.asMap().entries.map((e) {
                  final i = e.key;
                  final linked = _matches.containsKey(i);
                  final isRight = locked && pairs.any((pair) => pair[0] == i && pair[1] == _matches[i]);
                  Color bg = c.surface, border = c.border;
                  if (locked) {
                    bg = isRight ? c.success.withValues(alpha: 0.12) : (linked ? c.danger.withValues(alpha: 0.12) : c.surface);
                    border = isRight ? c.success : (linked ? c.danger : c.border);
                  } else if (_pickLeft == i) { bg = c.primarySubtle; border = c.primary; }
                  else if (linked) { bg = c.success.withValues(alpha: 0.12); border = c.success; }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: locked ? null : () {
                        if (linked) { setState(() => _matches.remove(i)); }
                        else { setState(() => _pickLeft = i); }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bg, border: Border.all(color: border, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                            if (linked) Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('→ ${right[_matches[i]!]}', style: TextStyle(fontSize: 11, color: c.textMuted)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              )),
              const SizedBox(width: 12),
              Expanded(child: Column(
                children: right.asMap().entries.map((e) {
                  final j = e.key;
                  final used = _matches.containsValue(j);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: (locked || (used && !locked) || _pickLeft == null) ? null : () {
                        setState(() { _matches[_pickLeft!] = j; _pickLeft = null; });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: used ? c.surfaceAlt : c.surface,
                          border: Border.all(color: c.border, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(e.value, style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500,
                          color: used ? c.textMuted : null,
                        )),
                      ),
                    ),
                  );
                }).toList(),
              )),
            ],
          ),
          if (!locked) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _matches.isEmpty ? null : () {
                  var correct = 0;
                  _matches.forEach((li, rj) {
                    if (pairs.any((pair) => pair[0] == li && pair[1] == rj)) correct++;
                  });
                  widget.onAnswer(
                    isCorrect: correct == pairs.length && _matches.length == pairs.length,
                    score: pairs.isEmpty ? 0 : correct / pairs.length,
                    answerJson: {'matches': _matches},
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
        ],
      ),
    );
  }
}
