import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../../theme/app_theme.dart';

class AudioBlock extends StatefulWidget {
  const AudioBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;
  @override
  State<AudioBlock> createState() => _AudioBlockState();
}

class _AudioBlockState extends State<AudioBlock> {
  late final AudioPlayer _player;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    final url = (widget.payload['url'] ?? widget.payload['src'] ?? '').toString();
    if (url.isNotEmpty) {
      // Downloaded-for-offline audio is rewritten to a `file://` URL —
      // play it straight off disk instead of hitting the network.
      final ready = Uri.parse(url).scheme == 'file'
          ? _player.setFilePath(Uri.parse(url).toFilePath())
          : _player.setUrl(url);
      ready.then((_) {
        if (mounted) setState(() => _ready = true);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final title = (widget.payload['title'] ?? widget.payload['caption'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 15, color: p.ink)),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              IconButton(
                iconSize: 44,
                icon: Icon(_player.playing
                    ? LucideIcons.circlePause
                    : LucideIcons.circlePlay),
                color: p.primary,
                onPressed: _ready
                    ? () => _player.playing ? _player.pause() : _player.play()
                    : null,
              ),
              Expanded(
                child: StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (_, snap) {
                    final pos = snap.data ?? Duration.zero;
                    final total = _player.duration ?? Duration.zero;
                    return Column(
                      children: [
                        LinearProgressIndicator(
                          value: total.inMilliseconds > 0
                              ? pos.inMilliseconds / total.inMilliseconds
                              : 0,
                          backgroundColor: p.line,
                          color: p.primary,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${pos.inSeconds}s',
                                style: TextStyle(fontSize: 11, color: p.slate)),
                            Text('${total.inSeconds}s',
                                style: TextStyle(fontSize: 11, color: p.slate)),
                          ],
                        ),
                      ],
                    );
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
