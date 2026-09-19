import 'package:flutter/material.dart';
import 'multiple_choice_renderer.dart';
import 'fill_blank_renderer.dart';
import 'drag_match_renderer.dart';
import 'sorting_renderer.dart';
import 'step_solver_renderer.dart';
import 'timed_mock_renderer.dart';

typedef AnswerCallback = void Function({
  required bool isCorrect,
  required double score,
  required Map<String, dynamic> answerJson,
  int? distractorIndex,
});

/// Returns the right widget for a template code.
Widget buildRenderer({
  required String templateCode,
  required Map<String, dynamic> payload,
  required String lang,
  required AnswerCallback onAnswer,
  required bool locked,
}) {
  final rtl = lang == 'ar' || lang == 'ku';
  switch (templateCode) {
    case 'mcq':
      return MultipleChoiceRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    case 'fill_blank':
      return FillBlankRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    case 'drag_match':
      return DragMatchRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    case 'sorting':
      return SortingRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    case 'step_solver':
      return StepSolverRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    case 'timed_mock':
      return TimedMockRenderer(payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);
    default:
      return _MissingRenderer(code: templateCode, onAnswer: onAnswer);
  }
}

class _MissingRenderer extends StatelessWidget {
  const _MissingRenderer({required this.code, required this.onAnswer});
  final String code;
  final AnswerCallback onAnswer;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎯', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text('Template "$code" not yet built', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              debugPrint('⚠️  Unimplemented renderer: $code — awarding isCorrect:false');
              onAnswer(isCorrect: false, score: 0, answerJson: {});
            },
            child: const Text('Skip (no credit)'),
          ),
        ],
      ),
    );
  }
}
