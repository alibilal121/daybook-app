import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({
    super.key,
    required this.lessonId,
    this.lessonTitle,
    this.cards,
  });
  final String lessonId;
  final String? lessonTitle;
  final List<Map<String, dynamic>>? cards;

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  int _index = 0;
  bool _flipped = false;

  final List<Map<String, dynamic>> _defaultCards = [
    {'front': '你好', 'back': 'Hello'},
    {'front': '谢谢', 'back': 'Thank you'},
    {'front': '再见', 'back': 'Goodbye'},
  ];

  List<Map<String, dynamic>> get _cards => widget.cards ?? _defaultCards;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final card = _cards[_index];

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? DbSpace.x10 : DbSpace.x6,
                vertical: wide ? DbSpace.x8 : DbSpace.x6,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(LucideIcons.x),
                            splashRadius: 22,
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: DbRadius.rPill,
                              child: LinearProgressIndicator(
                                value: (_index + 1) / _cards.length,
                                minHeight: 8,
                                backgroundColor: c.border,
                                valueColor: AlwaysStoppedAnimation(c.primary),
                              ),
                            ),
                          ),
                          const SizedBox(width: DbSpace.x4),
                          Text(
                            '${_index + 1}/${_cards.length}',
                            style: DbType.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x3),
                      Text(context.t('admin.auto.flashcards').toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
                      const SizedBox(height: DbSpace.x6),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: AnimatedSwitcher(
                            duration: DbMotion.base,
                            child: Container(
                              key: ValueKey(_flipped),
                              width: double.infinity,
                              padding: const EdgeInsets.all(DbSpace.x6),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: DbRadius.rXxl,
                                border: Border.all(
                                  color: _flipped ? c.primary : c.border,
                                  width: _flipped ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _flipped ? context.t('chat.back').toUpperCase() : context.t('admin.auto.front').toUpperCase(),
                                      style: DbType.label.copyWith(color: c.textMuted),
                                    ),
                                    const SizedBox(height: DbSpace.x5),
                                    Text(
                                      _flipped ? card['back'] : card['front'],
                                      textAlign: TextAlign.center,
                                      style: DbType.display.copyWith(
                                        fontSize: _flipped ? 28 : 36,
                                        color: c.text,
                                      ),
                                    ),
                                    const SizedBox(height: DbSpace.x5),
                                    Text(
                                      _flipped ? context.t('auto.tap_to_flip_back') : context.t('auto.tap_to_reveal'),
                                      style: DbType.caption.copyWith(color: c.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: DbSpace.x5),
                      Row(
                        children: [
                          Expanded(
                            child: DbButton(
                              label: context.t('auto.previous'),
                              variant: DbButtonVariant.secondary,
                              onPressed: _index > 0
                                  ? () => setState(() {
                                        _index--;
                                        _flipped = false;
                                      })
                                  : null,
                            ),
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: DbButton(
                              label: _index < _cards.length - 1
                                  ? context.t('learn.next')
                                  : context.t('common.done'),
                              onPressed: () {
                                if (_index < _cards.length - 1) {
                                  setState(() {
                                    _index++;
                                    _flipped = false;
                                  });
                                } else {
                                  Navigator.pop(context);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
