import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
import 'renderer_registry.dart';

/// Order a sequence of text steps, e.g. the Chemistry heat calculation.
/// Unlike `sorting` (classifying into categories), the `sortOrder` payload
/// contains a flat list of strings in the correct sequence.
class SortOrderRenderer extends StatefulWidget {
  const SortOrderRenderer({
    super.key,
    required this.payload,
    required this.rtl,
    required this.onAnswer,
    required this.locked,
  });

  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<SortOrderRenderer> createState() => _SortOrderRendererState();
}

class _SortOrderRendererState extends State<SortOrderRenderer> {
  late List<({int originalIndex, String text})> _steps;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final raw = (widget.payload['items'] as List?) ?? [];
    _steps = [
      for (var i = 0; i < raw.length; i++)
        (
          originalIndex: i,
          text: raw[i] is Map
              ? ((raw[i] as Map)['text'] ?? '').toString()
              : raw[i].toString(),
        ),
    ];
    // Never show the pre-solved sequence. Reverse is deterministic and
    // preserves duplicate text entries by their original indices.
    if (_steps.length > 1) _steps = _steps.reversed.toList();
  }

  void _reorder(int from, int to) {
    if (widget.locked) return;
    setState(() {
      final step = _steps.removeAt(from);
      _steps.insert(to, step);
    });
  }

  void _check() {
    if (widget.locked || _steps.isEmpty) return;
    var correct = 0;
    for (var i = 0; i < _steps.length; i++) {
      if (_steps[i].originalIndex == i) correct++;
    }
    widget.onAnswer(
      isCorrect: correct == _steps.length,
      score: correct / _steps.length,
      answerJson: {
        'order': _steps.map((e) => e.originalIndex).toList(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (_steps.isEmpty) {
      return Text(widget.rtl ? 'لا توجد خطوات للترتيب.' : context.t('ui.no_steps_to_order'));
    }

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            (widget.payload['instruction'] ??
                    (widget.rtl
                        ? 'اسحب الخطوات لوضعها بالترتيب الصحيح.'
                        : 'Drag the steps into the correct order.'))
                .toString(),
            style: TextStyle(fontSize: 14, color: c.textMuted),
          ),
          const SizedBox(height: 12),
          ReorderableListView.builder(
            key: const ValueKey('sort-order-steps'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: _steps.length,
            onReorderItem: _reorder,
            itemBuilder: (context, index) {
              final item = _steps[index];
              return Padding(
                key: ValueKey('sort-step-${item.originalIndex}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: c.primarySubtle,
                          child: Text('${index + 1}',
                              style: TextStyle(fontSize: 12, color: c.primary)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(item.text,
                                style: TextStyle(fontSize: 14, color: c.text))),
                        if (!widget.locked)
                          ReorderableDragStartListener(
                            index: index,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (!widget.locked) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _check,
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.success,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('lesson.check'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
