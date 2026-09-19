import 'package:flutter/material.dart';
import 'renderer_registry.dart';

class StepSolverRenderer extends StatefulWidget {
  const StepSolverRenderer({super.key, required this.payload, required this.rtl,
    required this.onAnswer, required this.locked});
  final Map<String, dynamic> payload;
  final bool rtl;
  final AnswerCallback onAnswer;
  final bool locked;

  @override
  State<StepSolverRenderer> createState() => _StepSolverRendererState();
}

class _StepSolverRendererState extends State<StepSolverRenderer> {
  late List<TextEditingController> _ctrls;
  late List<String?> _states; // null | 'correct' | 'wrong'

  @override
  void initState() {
    super.initState();
    final steps = (widget.payload['steps'] as List?) ?? [];
    _ctrls = List.generate(steps.length, (_) => TextEditingController());
    _states = List.filled(steps.length, null);
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final prompt = p['prompt'] as String? ?? '';
    final steps = (p['steps'] as List?) ?? [];
    final locked = widget.locked;

    final allCorrect = _states.every((s) => s == 'correct');

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(prompt, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ...steps.asMap().entries.map((e) {
            final i = e.key;
            final s = steps[i] as Map;
            final canEdit = !locked && (i == 0 || _states[i - 1] == 'correct');
            final state = _states[i];

            Color bg = Colors.white, border = const Color(0xFFE4E4E7);
            if (state == 'correct') { bg = const Color(0xFFECFDF5); border = const Color(0xFF10B981); }
            else if (state == 'wrong') { bg = const Color(0xFFFEF2F2); border = const Color(0xFFF43F5E); }
            else if (canEdit) { bg = Colors.white; border = const Color(0xFFBAE6FD); }
            else { bg = const Color(0xFFF9FAFB); border = const Color(0xFFE4E4E7); }

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bg, border: Border.all(color: border, width: 2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 26, height: 26,
                        decoration: const BoxDecoration(color: Color(0xFFE4E4E7), shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s['step_label']?.toString() ?? 'Step ${i + 1}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                      if (state == 'correct') const Text('✅', style: TextStyle(fontSize: 18)),
                      if (state == 'wrong') const Text('❌', style: TextStyle(fontSize: 18)),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _ctrls[i],
                          enabled: canEdit && state != 'correct',
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: canEdit ? 'Type your step…' : 'Complete previous step first',
                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      if (canEdit && state != 'correct') Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ElevatedButton(
                          onPressed: () {
                            final accepted = (s['accepted_answers'] as List?)?.map((x) => _norm(x.toString())).toList() ?? [];
                            final ok = accepted.contains(_norm(_ctrls[i].text));
                            setState(() => _states[i] = ok ? 'correct' : 'wrong');
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                          child: const Text('Check'),
                        ),
                      ),
                    ]),
                    if (state == 'wrong' && s['hint'] != null) Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('💡 Hint: ${s['hint']}', style: const TextStyle(fontSize: 12, color: Color(0xFFBE123C))),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (!locked && allCorrect) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  final correct = _states.where((s) => s == 'correct').length;
                  widget.onAnswer(
                    isCorrect: true,
                    score: steps.isEmpty ? 0 : correct / steps.length,
                    answerJson: {'values': _ctrls.map((c) => c.text).toList()},
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Finish', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
