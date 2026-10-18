import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:daybook_app/core/i18n/l10n.dart';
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
    final c = DbColors.of(context);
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

            Color bg = c.surface, border = c.border;
            if (state == 'correct') { bg = c.success.withValues(alpha: 0.12); border = c.success; }
            else if (state == 'wrong') { bg = c.danger.withValues(alpha: 0.12); border = c.danger; }
            else if (canEdit) { bg = c.surface; border = c.primary.withValues(alpha: 0.5); }
            else { bg = c.surfaceAlt; border = c.border; }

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
                        decoration: BoxDecoration(color: c.surfaceAlt, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: c.text)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s['step_label']?.toString() ?? context.t('ui.step', {'v0': (i + 1).toString()}),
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
                            hintText: canEdit ? context.t('auto.type_your_step') : context.t('auto.complete_previous_step_first'),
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
                          style: ElevatedButton.styleFrom(backgroundColor: c.primary),
                          child: Text(context.t('lesson.check')),
                        ),
                      ),
                    ]),
                    if (state == 'wrong' && s['hint'] != null) Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(context.t('ui.hint', {'v0': (s['hint']).toString()}), style: TextStyle(fontSize: 12, color: c.danger)),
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
                  backgroundColor: c.success,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('game.finish'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
