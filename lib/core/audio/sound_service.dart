import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Central sound service. One-liner API:
///   SoundService.instance.play('correct');
class SoundService {
  static final SoundService instance = SoundService._();
  SoundService._();

  static const _enabledKey = 'sound_enabled';

  // Map of sound name → asset path
  static const Map<String, String> _sounds = {
    'tap': 'sounds/tap.wav',
    'correct': 'sounds/correct.wav',
    'wrong': 'sounds/wrong.wav',
    'level_up': 'sounds/level_up.wav',
    'achievement': 'sounds/achievement.wav',
    'combo': 'sounds/combo.wav',
    'heart_lost': 'sounds/heart_lost.wav',
    'coin': 'sounds/coin.wav',
    'finish': 'sounds/finish.wav',
    'swipe': 'sounds/swipe.wav',
    'error': 'sounds/error.wav',
  };

  // Default volumes per sound (some are naturally louder)
  static const Map<String, double> _volumes = {
    'tap': 0.5,
    'correct': 0.6,
    'wrong': 0.6,
    'level_up': 0.7,
    'achievement': 0.7,
    'combo': 0.55,
    'heart_lost': 0.6,
    'coin': 0.55,
    'finish': 0.7,
    'swipe': 0.4,
    'error': 0.6,
  };

  final Map<String, AudioPlayer> _players = {};
  bool _enabled = true;
  bool _initialized = false;

  bool get enabled => _enabled;

  /// Called once at app startup.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_enabledKey) ?? true;
    } catch (_) {
      _enabled = true;
    }

    for (final name in _sounds.keys) {
      final player = AudioPlayer();
      player.setReleaseMode(ReleaseMode.stop);
      // Pre-set the source so first play is instant
      try {
        await player.setSource(AssetSource(_sounds[name]!));
        await player.setVolume(_volumes[name] ?? 0.6);
      } catch (e) {
        debugPrint('sound preload "$name": $e');
      }
      _players[name] = player;
    }

    debugPrint('🔊 SoundService ready (${_players.length} sounds)');
  }

  /// Play a sound by name. Safe to call rapidly — retriggers from start.
  Future<void> play(String name) async {
    if (!_enabled) return;
    final player = _players[name];
    if (player == null) return;
    try {
      await player.stop();
      await player.resume();
    } catch (e) {
      debugPrint('sound "$name": $e');
    }
  }

  /// Toggle sound on/off.
  Future<void> setEnabled(bool value) async {
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, value);
    } catch (_) {}
  }

  /// For use in main.dart before Provider setup.
  static Future<void> preload() => SoundService.instance.init();
}

/// Convenience top-level function so call sites are short:
///   sfx('correct');
void sfx(String name) => SoundService.instance.play(name);
