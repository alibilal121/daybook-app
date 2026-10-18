import '../../../../../widgets/media/content_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class HotspotGame extends StatefulWidget {
  const HotspotGame(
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
  State<HotspotGame> createState() => _HotspotGameState();
}

class _HotspotGameState extends State<HotspotGame> {
  final Set<int> _found = {};
  GameResult? _result;

  List<Map<String, dynamic>> get _targets =>
      ((widget.payload['targets'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  void _tap(double x, double y) {
    if (widget.locked || _result != null) return;
    for (var i = 0; i < _targets.length; i++) {
      if (_found.contains(i)) continue;
      final t = _targets[i];
      final tx = ((t['x'] as num?)?.toDouble() ?? 50) / 100;
      final ty = ((t['y'] as num?)?.toDouble() ?? 50) / 100;
      final r = ((t['r'] as num?)?.toDouble() ?? 10) / 100;
      final dist = ((x - tx) * (x - tx) + (y - ty) * (y - ty));
      if (dist < r * r) {
        setState(() => _found.add(i));
        if (_found.length == _targets.length) {
          final res = GameResult(
              score: _targets.length.toDouble(),
              max: _targets.length.toDouble());
          setState(() => _result = res);
          widget.onAnswer(isCorrect: true, score: res.score, answerJson: {});
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('visual');
    final p = AppPalette.of(context);
    final img = (widget.payload['imageUrl'] ?? '').toString();
    if (img.isEmpty || _targets.isEmpty) {
      return GameShell(
          icon: '🎯',
          label: context.t('auto.find_on_the_picture'),
          title: '',
          theme: theme,
          child: Text(context.t('auto.no_image_or_targets_configured')));
    }

    return GameShell(
      icon: '🎯',
      label: context.t('auto.find_on_the_picture'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      stats: [
        GameStat(
            label: context.t('game.found'),
            value: '${_found.length}/${_targets.length}')
      ],
      result: _result,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              context.t('ui.tap', {
                'v0': (_targets.map((t) => t['label']).join(", ")).toString()
              }),
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: p.slate)),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: LayoutBuilder(builder: (ctx, c) {
              return GestureDetector(
                onTapUp: (d) {
                  final local = d.localPosition;
                  _tap(local.dx / c.maxWidth, local.dy / c.maxHeight);
                },
                child: Stack(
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
                    for (var i = 0; i < _targets.length; i++)
                      if (_found.contains(i))
                        Positioned(
                          left:
                              (((_targets[i]['x'] as num?)?.toDouble() ?? 50) /
                                          100) *
                                      c.maxWidth -
                                  18,
                          top: (((_targets[i]['y'] as num?)?.toDouble() ?? 50) /
                                      100) *
                                  c.maxHeight -
                              18,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: theme.band,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(LucideIcons.check,
                                color: Colors.white, size: 20),
                          ),
                        ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
