import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../../../widgets/db/db.dart';

/// Renders `custom.video`.
///
/// YouTube URLs cannot be played by `video_player` — YouTube blocks direct
/// stream requests. Instead we show the poster frame + a play button that
/// opens the URL in the OS player (YouTube app, or Safari). Direct .mp4 /
/// .m3u8 URLs play inline as before.
class VideoBlock extends StatefulWidget {
  const VideoBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;
  @override
  State<VideoBlock> createState() => _VideoBlockState();
}

class _VideoBlockState extends State<VideoBlock> {
  VideoPlayerController? _controller;
  bool _ready = false;
  String _url = '';
  String? _youTubeId;

  @override
  void initState() {
    super.initState();
    _url = (widget.payload['url'] ?? widget.payload['src'] ?? '').toString();
    _youTubeId = _extractYouTubeId(_url);
    if (_url.isNotEmpty && _youTubeId == null) {
      // Downloaded-for-offline media is rewritten to a `file://` URL —
      // play it straight off disk instead of hitting the network.
      _controller = Uri.parse(_url).scheme == 'file'
          ? VideoPlayerController.file(File.fromUri(Uri.parse(_url)))
          : VideoPlayerController.networkUrl(Uri.parse(_url));
      _controller!.initialize().then((_) {
        if (mounted) setState(() => _ready = true);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final caption = (widget.payload['caption'] ?? widget.payload['title'] ?? '')
        .toString()
        .trim();

    // YouTube — poster + open button.
    if (_youTubeId != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: DbRadius.rLg,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://i.ytimg.com/vi/$_youTubeId/hqdefault.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: Colors.black),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _openYouTube,
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.15),
                        child: Center(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              LucideIcons.play,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (caption.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x2),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: DbType.caption.copyWith(
                color: c.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      );
    }

    // Direct video — inline player (unchanged).
    if (_controller == null || !_ready) {
      return DbShimmer(
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: DbRadius.rLg,
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: DbRadius.rLg,
      child: AspectRatio(
        aspectRatio: _controller!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(_controller!),
            VideoProgressIndicator(
              _controller!,
              allowScrubbing: true,
              colors: VideoProgressColors(playedColor: c.primary),
            ),
            Center(
              child: IconButton(
                iconSize: 56,
                icon: Icon(
                  _controller!.value.isPlaying
                      ? LucideIcons.circlePause
                      : LucideIcons.circlePlay,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
                onPressed: () => setState(() {
                  _controller!.value.isPlaying
                      ? _controller!.pause()
                      : _controller!.play();
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openYouTube() async {
    final uri = Uri.parse(_url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Fallback: open with in-app browser.
      try {
        await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {}
    }
  }

  static String? _extractYouTubeId(String url) {
    if (url.isEmpty) return null;
    final m = RegExp(
      r'(?:youtube(?:-nocookie)?\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/|v/)|youtu\.be/)([A-Za-z0-9_-]{11})',
    ).firstMatch(url);
    return m?.group(1);
  }
}
