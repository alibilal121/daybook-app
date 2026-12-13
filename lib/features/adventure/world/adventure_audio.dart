import 'package:daybook_app/core/config/app_config.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'tracks.dart';

/// Background-music player for the Adventure world.
/// Reads the playlist from `tracks.dart` (ported from engine/tracks.js)
/// and streams from the same /audio/*.mp3 paths the web uses.
///
/// One global player, one active track. `audioplayers` handles looping,
/// volume ramp, and mute.
class AdventureAudio {
  AdventureAudio._();
  static final AdventureAudio instance = AdventureAudio._();

  final AudioPlayer _player = AudioPlayer();
  String? _activeId;
  bool _muted = false;
  double _volume = 0.35;

  /// Whether the player is currently muted — read by the world HUD.
  bool get muted => _muted;

  /// Base URL for the audio files. The web serves them from the site root;
  /// the Flutter app defaults to the same origin (realtime.erydu.com).
  static const String _base = AppConfig.websiteOrigin;

  Future<void> _configureSession() async {
    await _player.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.gain,
        ),
      ),
    );
  }

  Future<void> start() async {
    await _configureSession();
    final id = await readStoredTrack();
    await play(id);
  }

  Future<void> play(String trackId) async {
    if (_activeId == trackId && _player.state == PlayerState.playing) return;
    _activeId = trackId;
    final track = trackById(trackId);
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(_muted ? 0 : _volume);
      await _player.play(UrlSource('$_base${track.src}'));
    } catch (e) {
      debugPrint('[adventure-audio] play failed: $e');
    }
  }

  Future<void> stop() async {
    _activeId = null;
    await _player.stop();
  }

  Future<void> setMuted(bool muted) async {
    _muted = muted;
    await _player.setVolume(muted ? 0 : _volume);
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    if (!_muted) await _player.setVolume(_volume);
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
