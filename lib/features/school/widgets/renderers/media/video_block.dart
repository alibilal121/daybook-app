import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:video_player/video_player.dart';
import '../../../../../theme/app_theme.dart';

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

  @override
  void initState() {
    super.initState();
    final url = (widget.payload['url'] ?? widget.payload['src'] ?? '').toString();
    if (url.isNotEmpty) {
      _controller = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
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
    final p = AppPalette.of(context);
    if (_controller == null || !_ready) {
      return Container(
        height: 200,
        color: p.paper,
        child: Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: _controller!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(_controller!),
            VideoProgressIndicator(_controller!,
                allowScrubbing: true,
                colors: VideoProgressColors(playedColor: p.primary)),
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
}
