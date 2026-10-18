import '../../../../../widgets/media/content_image.dart';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class LabelDiagramGame extends StatefulWidget {
  const LabelDiagramGame(
      {super.key,
      required this.payload,
      required this.rtl,
      required this.onAnswer,
      this.locked = false});
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<LabelDiagramGame> createState() => _LabelDiagramGameState();
}

class _LabelDiagramGameState extends State<LabelDiagramGame> {
  List<String> _bank = [];
  final Map<int, String> _placed = {};
  String? _selected;
  GameResult? _result;

  List<Map<String, dynamic>> get _pins =>
      ((widget.payload['pins'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  @override
  void initState() {
    super.initState();
    final labels = _pins.map((p) => (p['label'] ?? '').toString()).toList();
    _bank = shuffleWithSeed(labels, hashStr(labels.join('|')));
  }

  void _pickBank(String l) {
    if (widget.locked || _result != null) return;
    setState(() => _selected = _selected == l ? null : l);
  }

  void _dropPin(int i) {
    if (widget.locked || _result != null || _selected == null) return;
    setState(() {
      _bank.remove(_selected);
      final existing = _placed.remove(i);
      if (existing != null) _bank.add(existing);
      _placed[i] = _selected!;
      _selected = null;
    });
  }

  void _check() {
    if (widget.locked || _result != null) return;
    var correct = 0;
    for (var i = 0; i < _pins.length; i++) {
      if (_placed[i] == _pins[i]['label']) correct++;
    }
    final r =
        GameResult(score: correct.toDouble(), max: _pins.length.toDouble());
    setState(() => _result = r);
    widget.onAnswer(
        isCorrect: correct == _pins.length, score: r.score, answerJson: {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('visual');
    final p = AppPalette.of(context);
    final img = (widget.payload['imageUrl'] ?? '').toString();
    if (img.isEmpty || _pins.isEmpty) {
      return GameShell(
          icon: '📍',
          label: context.t('auto.label_the_diagram'),
          title: '',
          theme: theme,
          child: Text(context.t('auto.no_image_or_pins_configured')));
    }

    return GameShell(
      icon: '📍',
      label: context.t('auto.label_the_diagram'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      result: _result,
      footer: _placed.length == _pins.length && _result == null
          ? Row(children: [
              Expanded(
                  child: FilledButton(
                onPressed: _check,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('lesson.check'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _bank
                  .map((l) => GameTile(
                        state: _selected == l ? TileState.sel : TileState.idle,
                        theme: theme,
                        onTap: () => _pickBank(l),
                        child: Text(l),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: LayoutBuilder(builder: (ctx, c) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ContentImage(img,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: p.paper)),
                    ),
                  ),
                  for (var i = 0; i < _pins.length; i++)
                    Positioned(
                      left:
                          (((_pins[i]['x'] as num?)?.toDouble() ?? 50) / 100) *
                                  c.maxWidth -
                              40,
                      top: (((_pins[i]['y'] as num?)?.toDouble() ?? 50) / 100) *
                              c.maxHeight -
                          14,
                      child: GestureDetector(
                        onTap: () => _dropPin(i),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 80),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _placed[i] != null
                                ? (_result == null
                                    ? theme.band
                                    : (_placed[i] == _pins[i]['label']
                                        ? Colors.green
                                        : AppColors.rose))
                                : Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            _placed[i] ?? '---',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color:
                                  _placed[i] != null ? Colors.white : p.slate,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
