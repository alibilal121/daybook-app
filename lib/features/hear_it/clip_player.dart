import '../../core/i18n/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../widgets/db/db.dart';
import 'clip_models.dart';
import 'clips_api.dart';

/// Lets a parent replay the clip or change speed.
class ClipPlayerController {
  _ClipPlayerState? _state;
  void replay() => _state?._playRange();
  void setRate(double r) => _state?._setRate(r);
  void pause() => _state?._pause();
}

/// Plays one [startMs, endMs) moment of a YouTube video (privacy-enhanced
/// embed via youtube_player_iframe) or an uploaded file (video_player),
/// and stops at the end of the line. Mirrors React components/clips/ClipPlayer.jsx.
class ClipPlayer extends StatefulWidget {
  const ClipPlayer({
    super.key,
    required this.video,
    required this.startMs,
    required this.endMs,
    this.controller,
    this.autoPlay = true,
    this.rate = 1.0,
  });

  final ClipVideo video;
  final int startMs;
  final int endMs;
  final ClipPlayerController? controller;
  final bool autoPlay;
  final double rate;

  @override
  State<ClipPlayer> createState() => _ClipPlayerState();
}

class _ClipPlayerState extends State<ClipPlayer> {
  YoutubePlayerController? _yt;
  VideoPlayerController? _file;
  Timer? _stopTimer;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _createPlayer();
  }

  @override
  void didUpdateWidget(ClipPlayer old) {
    super.didUpdateWidget(old);
    widget.controller?._state = this;
    final sameVideo = old.video.id == widget.video.id &&
        old.video.youtubeId == widget.video.youtubeId &&
        old.video.mediaUrl == widget.video.mediaUrl;
    if (!sameVideo) {
      _disposePlayer();
      _createPlayer();
    } else if (old.startMs != widget.startMs || old.endMs != widget.endMs) {
      if (widget.autoPlay) _playRange();
    }
    if (old.rate != widget.rate) _setRate(widget.rate);
  }

  void _createPlayer() {
    _failed = false;
    final v = widget.video;
    if (v.isYouTube && v.youtubeId != null) {
      _yt = YoutubePlayerController(
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: false,
          strictRelatedVideos: true,
          enableCaption: false,
          playsInline: true,
          privacyEnhancedMode: true,
        ),
      );
      final start = widget.startMs / 1000;
      final end = widget.endMs / 1000;
      if (widget.autoPlay) {
        _yt!.loadVideoById(videoId: v.youtubeId!, startSeconds: start, endSeconds: end);
      } else {
        _yt!.cueVideoById(videoId: v.youtubeId!, startSeconds: start, endSeconds: end);
      }
      _setRate(widget.rate);
    } else if (v.mediaUrl != null) {
      final c = VideoPlayerController.networkUrl(Uri.parse(clipMediaUrl(v.mediaUrl!)));
      _file = c;
      c.initialize().then((_) {
        if (!mounted || _file != c) return;
        setState(() {});
        c.setPlaybackSpeed(widget.rate);
        if (widget.autoPlay) _playRange();
      }).catchError((Object _) {
        if (mounted) setState(() => _failed = true);
      });
    }
  }

  Future<void> _playRange() async {
    _stopTimer?.cancel();
    final v = widget.video;
    if (_yt != null && v.youtubeId != null) {
      // endSeconds makes the IFrame player stop exactly at the end of the line.
      await _yt!.loadVideoById(
        videoId: v.youtubeId!,
        startSeconds: widget.startMs / 1000,
        endSeconds: widget.endMs / 1000,
      );
      await _yt!.setPlaybackRate(widget.rate);
    } else if (_file != null && _file!.value.isInitialized) {
      await _file!.seekTo(Duration(milliseconds: widget.startMs));
      await _file!.play();
      _stopTimer = Timer.periodic(const Duration(milliseconds: 80), (t) {
        final pos = _file?.value.position.inMilliseconds ?? 0;
        if (pos >= widget.endMs || !(_file?.value.isPlaying ?? false)) {
          t.cancel();
          _file?.pause();
        }
      });
    }
  }

  void _setRate(double r) {
    _yt?.setPlaybackRate(r);
    if (_file?.value.isInitialized ?? false) _file!.setPlaybackSpeed(r);
  }

  void _pause() {
    _stopTimer?.cancel();
    _yt?.pauseVideo();
    _file?.pause();
  }

  void _disposePlayer() {
    _stopTimer?.cancel();
    _yt?.close();
    _yt = null;
    _file?.dispose();
    _file = null;
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _disposePlayer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_failed) {
      child = Center(
        child: Padding(
          padding: const EdgeInsets.all(DbSpace.x4),
          child: Text(context.t('ui.this_clip_could_not_be_played'),
              textAlign: TextAlign.center, style: DbType.body.copyWith(color: Colors.white)),
        ),
      );
    } else if (_yt != null) {
      child = YoutubePlayer(controller: _yt!, aspectRatio: 16 / 9, autoFullScreen: false);
    } else if (_file != null && _file!.value.isInitialized) {
      child = GestureDetector(
        onTap: _playRange,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: _file!.value.size.width,
            height: _file!.value.size.height,
            child: VideoPlayer(_file!),
          ),
        ),
      );
    } else {
      child = const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return ClipRRect(
      borderRadius: DbRadius.rXl,
      child: ColoredBox(
        color: Colors.black,
        child: AspectRatio(aspectRatio: 16 / 9, child: child),
      ),
    );
  }
}
