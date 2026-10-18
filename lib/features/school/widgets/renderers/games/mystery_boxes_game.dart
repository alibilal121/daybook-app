import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';

class MysteryBoxesGame extends StatefulWidget {
  const MysteryBoxesGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<MysteryBoxesGame> createState() => _MysteryBoxesGameState();
}

class _MysteryBoxesGameState extends State<MysteryBoxesGame> {
  final Set<int> _opened = {};

  List<String> get _boxes =>
      ((widget.payload['boxes'] as List?) ?? []).map((e) => e.toString()).toList();

  void _open(int i) {
    if (widget.locked || _opened.contains(i)) return;
    setState(() => _opened.add(i));
    if (_opened.length == _boxes.length) {
      widget.onAnswer(isCorrect: true, score: _boxes.length.toDouble(), answerJson: {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('class');

    if (_boxes.isEmpty) {
      return GameShell(
        icon: '🎁', label: context.t('auto.mystery_boxes'), title: '',
        theme: theme, child: Text(context.t('auto.no_boxes_configured')),
      );
    }

    return GameShell(
      icon: '🎁', label: context.t('auto.mystery_boxes'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [GameStat(label: context.t('game.opened'), value: '${_opened.length}/${_boxes.length}')],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: context.t('auto.tap_a_box_to_reveal_its_contents')),
          const SizedBox(height: 6),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: List.generate(_boxes.length, (i) {
              final opened = _opened.contains(i);
              return GestureDetector(
                onTap: () => _open(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: opened ? theme.soft : theme.band,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: opened ? theme.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: opened
                        ? Text(_boxes[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.dark,
                                height: 1.4))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🎁', style: TextStyle(fontSize: 32)),
                              const SizedBox(height: 6),
                              Text(context.t('ui.box', {'v0': (i + 1).toString()}),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
