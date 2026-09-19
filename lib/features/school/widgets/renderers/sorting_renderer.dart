import 'package:flutter/material.dart';
import 'renderer_registry.dart';

class SortingRenderer extends StatefulWidget {
  const SortingRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<SortingRenderer> createState() => _SortingRendererState();
}

class _SortingRendererState extends State<SortingRenderer> {
  final Map<int, int> _assign = {};
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final cats = (p['categories'] as List?)?.cast<String>() ?? [];
    final items = (p['items'] as List?) ?? [];
    final locked = widget.locked;

    final unassigned = List.generate(items.length, (i) => i)
        .where((i) => !_assign.containsKey(i)).toList();

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(locked ? 'Result:' : 'Tap an item, then a category.',
            style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 10),
          if (unassigned.isNotEmpty && !locked)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE4E4E7), width: 2, style: BorderStyle.solid),
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFFF9FAFB),
              ),
              child: Wrap(
                spacing: 8, runSpacing: 8,
                children: unassigned.map((i) {
                  final isSel = _selected == i;
                  return InkWell(
                    onTap: () => setState(() => _selected = i),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSel ? const Color(0xFF0EA5E9) : Colors.white,
                        border: Border.all(color: isSel ? const Color(0xFF0EA5E9) : const Color(0xFFE4E4E7)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text((items[i] as Map)['text']?.toString() ?? '',
                        style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w500,
                          color: isSel ? Colors.white : null,
                        )),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: cats.asMap().entries.map((e) {
              final ci = e.key;
              final inHere = _assign.entries.where((me) => me.value == ci).map((me) => me.key).toList();
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: ci < cats.length - 1 ? 8 : 0),
                  child: InkWell(
                    onTap: (!locked && _selected != null) ? () {
                      setState(() { _assign[_selected!] = ci; _selected = null; });
                    } : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 110),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (!locked && _selected != null) ? const Color(0xFFF0F9FF) : Colors.white,
                        border: Border.all(
                          color: (!locked && _selected != null) ? const Color(0xFF0EA5E9) : const Color(0xFFE4E4E7),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
                          const SizedBox(height: 8),
                          ...inHere.map((i) {
                            final item = items[i] as Map;
                            final right = locked && item['category_index'] == ci;
                            final wrong = locked && item['category_index'] != ci;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: InkWell(
                                onTap: locked ? null : () => setState(() => _assign.remove(i)),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: right ? const Color(0xFFD1FAE5) : wrong ? const Color(0xFFFEE2E2) : const Color(0xFFF4F4F5),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text('${item['text']}${right ? ' ✅' : wrong ? ' ❌' : ''}',
                                    style: const TextStyle(fontSize: 12)),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (!locked) Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _assign.length != items.length ? null : () {
                  var correct = 0;
                  for (var i = 0; i < items.length; i++) {
                    if (_assign[i] == (items[i] as Map)['category_index']) correct++;
                  }
                  widget.onAnswer(
                    isCorrect: correct == items.length,
                    score: items.isEmpty ? 0 : correct / items.length,
                    answerJson: {'assignments': _assign},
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
        ],
      ),
    );
  }
}
