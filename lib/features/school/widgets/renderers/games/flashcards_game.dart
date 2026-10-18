import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../widgets/db/db.dart';
import '../../gamekit/game_kit.dart';

/// Renders `custom.flashcards` — a swipeable deck the learner flips through.
/// Expected payload: { cards: [{ front: '...', back: '...' }, ...] }
class FlashcardsGame extends StatefulWidget {
  const FlashcardsGame({
    super.key,
    required this.payload,
    required this.rtl,
    required this.onAnswer,
    required this.locked,
  });

  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;

  @override
  State<FlashcardsGame> createState() => _FlashcardsGameState();
}

class _FlashcardsGameState extends State<FlashcardsGame> {
  int _index = 0;
  bool _flipped = false;
  bool _reported = false;

  List<Map<String, dynamic>> get _cards {
    final raw = widget.payload['cards'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final cards = _cards;
    if (cards.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(DbSpace.x4),
        child: Text(context.t('auto.no_flashcards')),
      );
    }
    final card = cards[_index];
    final front = (card['front'] ?? card['q'] ?? '').toString();
    final back = (card['back'] ?? card['a'] ?? '').toString();

    return Directionality(
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_index + 1} / ${cards.length}',
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ),
              DbPill(
                icon: LucideIcons.layers,
                label: context.t('admin.auto.flashcards').toUpperCase(),
                color: c.primary,
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          GestureDetector(
            onTap: () => setState(() => _flipped = !_flipped),
            child: AnimatedContainer(
              duration: DbMotion.base,
              padding: const EdgeInsets.all(DbSpace.x6),
              decoration: BoxDecoration(
                color: _flipped ? c.primarySubtle : c.surface,
                borderRadius: DbRadius.rXl,
                border: Border.all(
                  color: _flipped ? c.primary : c.border,
                  width: 1.6,
                ),
                boxShadow: DbShadow.soft,
              ),
              constraints: const BoxConstraints(minHeight: 180),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _flipped ? back : front,
                      textAlign: TextAlign.center,
                      style: DbType.titleLg.copyWith(
                        fontSize: 18,
                        color: c.text,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: DbSpace.x3),
                    Text(
                      _flipped
                          ? (widget.rtl ? 'انقر للعودة' : context.t('auto.tap_to_flip_back'))
                          : (widget.rtl ? 'انقر لعرض الإجابة' : context.t('auto.tap_to_reveal')),
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: DbSpace.x4),
          Row(
            children: [
              if (_index > 0)
                Expanded(
                  child: DbButton(
                    label: widget.rtl ? 'السابق' : context.t('auto.previous'),
                    variant: DbButtonVariant.secondary,
                    expand: true,
                    onPressed: () => setState(() {
                      _index--;
                      _flipped = false;
                    }),
                  ),
                ),
              if (_index > 0) const SizedBox(width: DbSpace.x3),
              Expanded(
                child: DbButton(
                  label: _index < cards.length - 1
                      ? (widget.rtl ? 'التالي' : context.t('common.next'))
                      : (widget.rtl ? 'تم' : context.t('common.done')),
                  expand: true,
                  onPressed: () {
                    if (_index < cards.length - 1) {
                      setState(() {
                        _index++;
                        _flipped = false;
                      });
                    } else {
                      if (!_reported && !widget.locked) {
                        _reported = true;
                        widget.onAnswer(
                          isCorrect: true,
                          score: 1.0,
                          answerJson: {'viewed': cards.length},
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
