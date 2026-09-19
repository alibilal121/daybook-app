import 'package:flutter/material.dart';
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
          Text(locked ? 'Result:' : 'Tap a left item, then its match on the right.',
            style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(
                children: left.asMap().entries.map((e) {
                  final i = e.key;
                  final linked = _matches.containsKey(i);
                  final isRight = locked && pairs.any((pair) => pair[0] == i && pair[1] == _matches[i]);
                  Color bg = Colors.white, border = const Color(0xFFE4E4E7);
                  if (locked) {
                    bg = isRight ? const Color(0xFFECFDF5) : (linked ? const Color(0xFFFEF2F2) : Colors.white);
                    border = isRight ? const Color(0xFF10B981) : (linked ? const Color(0xFFF43F5E) : const Color(0xFFE4E4E7));
                  } else if (_pickLeft == i) { bg = const Color(0xFFF0F9FF); border = const Color(0xFF0EA5E9); }
                  else if (linked) { bg = const Color(0xFFECFDF5); border = const Color(0xFF10B981); }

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
                              child: Text('→ ${right[_matches[i]!]}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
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
                          color: used ? const Color(0xFFF4F4F5) : Colors.white,
                          border: Border.all(color: const Color(0xFFE4E4E7), width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(e.value, style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500,
                          color: used ? Colors.grey : null,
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
