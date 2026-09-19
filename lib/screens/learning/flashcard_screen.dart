import 'package:flutter/material.dart';
import '../../theme/daybook_theme.dart';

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
    final p = DaybookPalette.of(context);
    final card = _cards[_index];

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 40 : 24,
                vertical: wide ? 32 : 24,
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
                            icon: Icon(Icons.close_rounded, color: p.ink),
                            splashRadius: 22,
                          ),
                          Expanded(
                            child: DaybookProgressBar(
                              value: (_index + 1) / _cards.length,
                              color: DaybookTracks.learn,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '${_index + 1}/${_cards.length}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.slate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('FLASHCARDS', style: DaybookText.dateLine(p.slate)),
                      const SizedBox(height: 24),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _flipped = !_flipped),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Container(
                              key: ValueKey(_flipped),
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _flipped
                                      ? DaybookTracks.learn
                                          .withValues(alpha: 0.4)
                                      : p.line,
                                  width: _flipped ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _flipped ? 'BACK' : 'FRONT',
                                      style: DaybookText.dateLine(p.slate),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      _flipped ? card['back'] : card['front'],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: _flipped ? 28 : 36,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.8,
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      _flipped
                                          ? 'Tap to flip back'
                                          : 'Tap to reveal',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.slate,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _index > 0
                                  ? () => setState(() {
                                        _index--;
                                        _flipped = false;
                                      })
                                  : null,
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                side: BorderSide(color: p.line),
                                foregroundColor: p.ink,
                              ),
                              child: const Text('Previous',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DaybookPrimaryButton(
                              label:
                                  _index < _cards.length - 1 ? 'Next' : 'Done',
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
                              color: DaybookTracks.learn,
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
