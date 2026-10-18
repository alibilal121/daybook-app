import 'package:flutter/material.dart';

// ── Legacy short-code renderers ─────────────────────────────────────
import 'multiple_choice_renderer.dart';
import 'fill_blank_renderer.dart';
import 'drag_match_renderer.dart';
import 'sorting_renderer.dart';
import 'sort_order_renderer.dart';
import 'step_solver_renderer.dart';
import 'timed_mock_renderer.dart';

// ── Game-kit answer callback ────────────────────────────────────────
import '../gamekit/game_kit.dart';

// ── Games (React-parity) ────────────────────────────────────────────
import 'games/type_answer_game.dart';
import 'games/mark_words_game.dart';
import 'games/unscramble_game.dart';
import 'games/sentence_builder_game.dart';
import 'games/odd_one_out_game.dart';
import 'games/categorize_game.dart';
import 'games/memory_game.dart';
import 'games/word_search_game.dart';
import 'games/word_guess_game.dart';
import 'games/crossword_game.dart';
import 'games/speed_quiz_game.dart';
import 'games/balloon_pop_game.dart';
import 'games/mystery_boxes_game.dart';
import 'games/spin_wheel_game.dart';
import 'games/answer_cannon_game.dart';
import 'games/answer_catcher_game.dart';
import 'games/snake_knowledge_game.dart';
import 'games/hotspot_game.dart';
import 'games/label_diagram_game.dart';
import 'games/image_choice_game.dart';
import 'games/listen_choose_game.dart';
import 'games/estimate_game.dart';

// ── Media blocks ────────────────────────────────────────────────────
import 'media/audio_block.dart';
import 'media/image_block.dart';
import 'media/video_block.dart';
import 'media/callout_block.dart';
import 'media/paragraph_block.dart';
import 'media/heading_block.dart';
import 'media/divider_block.dart';
import 'games/flashcards_game.dart';

import '../../../../core/i18n/l10n.dart';

typedef AnswerCallback = void Function({
  required bool isCorrect,
  required double score,
  required Map<String, dynamic> answerJson,
  int? distractorIndex,
});

/// Adapts the game-kit callback (no distractor) to the registry callback.
GameAnswerCallback _wrap(AnswerCallback cb) {
  return ({
    required bool isCorrect,
    required double score,
    required Map<String, dynamic> answerJson,
  }) =>
      cb(isCorrect: isCorrect, score: score, answerJson: answerJson);
}

/// Returns the right widget for a block. Dispatches by React `custom.*`
/// name first, then falls back to legacy short codes.
Widget buildRenderer({
  required String templateCode,
  required Map<String, dynamic> payload,
  required String lang,
  required AnswerCallback onAnswer,
  required bool locked,
}) {
  final rtl = lang == 'ar' || lang == 'ku';
  final cb = _wrap(onAnswer);

  // Strip the `custom.` prefix so both forms resolve to the same key.
  final code = templateCode.startsWith('custom.')
      ? templateCode.substring(7)
      : templateCode;

  switch (code) {
    // ── Existing short-code renderers ──────────────────────────────
    case 'quiz':
    case 'mcq':
    case 'multiple_choice':
      return MultipleChoiceRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'fill_blank':
    case 'fillBlanks':
    case 'fill_blanks':
      return FillBlankRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'drag_match':
    case 'dragWords':
    case 'drag_words':
      return DragMatchRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'sorting':
      return SortingRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    // Ordered steps are NOT category-sorting objects. The API stores this
    // activity as a flat list of strings; use its dedicated reorder renderer.
    case 'sortOrder':
    case 'sort_order':
      return SortOrderRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'step_solver':
      return StepSolverRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'timed_mock':
      return TimedMockRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    // ── Games: word / typing ────────────────────────────────────────
    case 'typeAnswer':
    case 'type_answer':
      return TypeAnswerGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'markWords':
    case 'mark_words':
      return MarkWordsGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'unscramble':
      return UnscrambleGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'sentenceBuilder':
    case 'sentence_builder':
      return SentenceBuilderGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    // ── Games: logic ────────────────────────────────────────────────
    case 'oddOneOut':
    case 'odd_one_out':
      return OddOneOutGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'categorize':
      return CategorizeGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'memory':
      return MemoryGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    // ── Games: word puzzles ─────────────────────────────────────────
    case 'wordSearch':
    case 'word_search':
      return WordSearchGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'wordGuess':
    case 'word_guess':
      return WordGuessGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'crossword':
      return CrosswordGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    // ── Games: arcade ───────────────────────────────────────────────
    case 'speedQuiz':
    case 'speed_quiz':
      return SpeedQuizGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'balloonPop':
    case 'balloon_pop':
      return BalloonPopGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'mysteryBoxes':
    case 'mystery_boxes':
      return MysteryBoxesGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'spinWheel':
    case 'spin_wheel':
      return SpinWheelGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'answerCannon':
    case 'answer_cannon':
      return AnswerCannonGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'answerCatcher':
    case 'answer_catcher':
      return AnswerCatcherGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'snakeKnowledge':
    case 'snake_knowledge':
      return SnakeKnowledgeGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    // ── Games: picture / audio ──────────────────────────────────────
    case 'hotspot':
      return HotspotGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'labelDiagram':
    case 'label_diagram':
      return LabelDiagramGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'imageChoice':
    case 'image_choice':
      return ImageChoiceGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'listenChoose':
    case 'listen_choose':
      return ListenChooseGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'estimate':
      return EstimateGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    case 'paragraph':
      return ParagraphBlock(payload: payload, rtl: rtl);

    case 'heading':
      return HeadingBlock(payload: payload, rtl: rtl);

    case 'divider':
      return DividerBlock(payload: payload, rtl: rtl);

    case 'flashcards':
      return FlashcardsGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

    // ── Media blocks ────────────────────────────────────────────────
    case 'audio':
      return AudioBlock(payload: payload, rtl: rtl);

    case 'image':
      return ImageBlock(payload: payload, rtl: rtl);

    case 'video':
      return VideoBlock(payload: payload, rtl: rtl);

    case 'callout':
      return CalloutBlock(payload: payload, rtl: rtl);

    // ── Exercise (school_items) ─────────────────────────────────────
    case 'exercise':
      return StepSolverRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    // ── Interactive legacy blocks that aren't games ─────────────────
    case 'trueFalse':
    case 'true_false':
      return MultipleChoiceRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'matching':
      return DragMatchRenderer(
          payload: payload, rtl: rtl, onAnswer: onAnswer, locked: locked);

    case 'writing':
      return TypeAnswerGame(
          payload: payload, rtl: rtl, onAnswer: cb, locked: locked);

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
          Text(context.t('ui.template_not_yet_built'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              debugPrint('⚠️  Unimplemented renderer: $code');
              onAnswer(isCorrect: false, score: 0, answerJson: {});
            },
            child: Text(context.t('auto.skip_no_credit')),
          ),
        ],
      ),
    );
  }
}
