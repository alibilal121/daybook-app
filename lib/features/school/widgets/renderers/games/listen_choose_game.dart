import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:just_audio/just_audio.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../theme/app_theme.dart';

import '../../../../../core/i18n/l10n.dart';
class ListenChooseGame extends StatefulWidget {
  const ListenChooseGame({super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false});
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<ListenChooseGame> createState() => _ListenChooseGameState();
}

class _ListenChooseGameState extends State<ListenChooseGame> {
  late final AudioPlayer _player;
  bool _ready = false;
  int? _picked;
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    final url = (widget.payload['audioUrl'] ?? '').toString();
    if (url.isNotEmpty) {
      _player.setUrl(url).then((_) {
        if (mounted) setState(() => _ready = true);
      }).catchError((_) {});
    } else {
      _ready = true; // text-only fallback
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _pick(int i) {
    if (widget.locked || _picked != null) return;
    setState(() => _picked = i);
    final ok = i == 0;
    final r = GameResult(score: ok ? 1 : 0, max: 1);
    setState(() => _result = r);
    widget.onAnswer(isCorrect: ok, score: r.score, answerJson: {'picked': i});
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('check');
    final p = AppPalette.of(context);
    final prompt = (widget.payload['prompt'] ?? 'Listen and choose.').toString();
    final speakText = (widget.payload['speakText'] ?? '').toString();
    final options = ((widget.payload['options'] as List?) ?? []).map((e) => e.toString()).toList();
    if (options.isEmpty) {
      return GameShell(icon: '🎧', label: context.t('auto.listen_and_choose'), title: '',
        theme: theme, child: Text(context.t('auto.no_options_configured')));
    }

    return GameShell(
      icon: '🎧', label: context.t('auto.listen_and_choose'),
      title: prompt,
      theme: theme,
      result: _result,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                IconButton(
                  iconSize: 64,
                  icon: Icon(
                    _player.playing ? LucideIcons.circlePause : LucideIcons.circlePlay,
                    color: theme.band,
                  ),
                  onPressed: _ready
                      ? () => _player.playing ? _player.pause() : _player.play()
                      : null,
                ),
                if (speakText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(context.t('ui.text', {'v0': (speakText).toString()}),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: p.slate, fontStyle: FontStyle.italic)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < options.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                child: GameTile(
                  state: _picked == null
                      ? TileState.idle
                      : (i == _picked
                          ? (i == 0 ? TileState.ok : TileState.bad)
                          : (i == 0 ? TileState.miss : TileState.idle)),
                  theme: theme,
                  disabled: _picked != null,
                  onTap: () => _pick(i),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(options[i], style: const TextStyle(fontSize: 15)),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
