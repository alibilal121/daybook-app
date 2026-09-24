import 'package:flutter/material.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
import 'renderer_registry.dart';

class FillBlankRenderer extends StatefulWidget {
  const FillBlankRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<FillBlankRenderer> createState() => _FillBlankRendererState();
}

class _FillBlankRendererState extends State<FillBlankRenderer> {
  late List<TextEditingController> _ctrls;

  @override
  void initState() {
    super.initState();
    final blanks = (widget.payload['blanks'] as List?) ?? [];
    _ctrls = List.generate(blanks.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final text = p['text'] as String? ?? '';
    final blanks = (p['blanks'] as List?) ?? [];
    final parts = text.split(RegExp(r'_{2,}'));
    final locked = widget.locked;

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4, runSpacing: 8,
            children: [
              for (var i = 0; i < parts.length; i++) ...[
                Text(parts[i], style: const TextStyle(fontSize: 16, height: 1.6)),
                if (i < blanks.length) SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _ctrls[i],
                    enabled: !locked,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      filled: true,
                      fillColor: locked ? const Color(0xFFF4F4F5) : const Color(0xFFF0F9FF),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (!locked) Padding(
            padding: const EdgeInsets.only(top: 20),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  var correct = 0;
                  for (var i = 0; i < blanks.length; i++) {
                    final b = blanks[i] as Map<String, dynamic>;
                    final accepted = (b['accepted_answers'] as List?)?.cast<String>() ?? [];
                    final cs = b['case_sensitive'] == true;
                    final u = cs ? _ctrls[i].text.trim() : _ctrls[i].text.trim().toLowerCase();
                    if (accepted.any((a) => (cs ? a : a.toLowerCase()) == u)) correct++;
                  }
                  widget.onAnswer(
                    isCorrect: correct == blanks.length,
                    score: blanks.isEmpty ? 0 : correct / blanks.length,
                    answerJson: {'values': _ctrls.map((c) => c.text).toList()},
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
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
              decoration: BoxDecoration(color: const Color(0xFFF4F4F5), borderRadius: BorderRadius.circular(12)),
              child: Text('💡 ${p['explanation']}'),
            ),
          ),
        ],
      ),
    );
  }
}
