import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Why [VoiceService.start] didn't end up recording — distinct from a
/// clean permission refusal so the composer can show a message that
/// actually matches the cause instead of blaming "permission denied" for
/// every failure (a disposed recorder, a busy mic, etc. all used to funnel
/// into the same generic message, which made this class of bug look like
/// a permissions issue when it wasn't).
enum VoiceStartResult { ok, permissionDenied, error }

/// Records voice clips to a temp file and returns the path.
class VoiceService {
  VoiceService._();

  static final AudioRecorder _recorder = AudioRecorder();
  static String? _currentPath;
  static DateTime? _startedAt;
  static Timer? _ticker;
  static int _seconds = 0;
  static void Function(int seconds)? _onTick;

  static bool get isRecording => _startedAt != null;
  static int get seconds => _seconds;

  /// Start recording. [onTick] is called every second with the elapsed time.
  static Future<VoiceStartResult> start(
      {void Function(int seconds)? onTick}) async {
    try {
      if (!await _recorder.hasPermission()) {
        return VoiceStartResult.permissionDenied;
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      _currentPath = path;
      _seconds = 0;
      _onTick = onTick;
      _startedAt = DateTime.now();

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 96000,
          sampleRate: 44100,
        ),
        path: path,
      );

      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        _seconds++;
        _onTick?.call(_seconds);
      });
      return VoiceStartResult.ok;
    } catch (e) {
      debugPrint('voice start error: $e');
      _startedAt = null;
      return VoiceStartResult.error;
    }
  }

  /// Stop recording. Returns the path on success, null on failure.
  static Future<String?> stop() async {
    try {
      _ticker?.cancel();
      _ticker = null;
      _startedAt = null;
      final path = await _recorder.stop();
      final result = path ?? _currentPath;
      _currentPath = null;
      return result;
    } catch (e) {
      debugPrint('voice stop error: $e');
      return null;
    }
  }

  /// Cancel and delete the file.
  static Future<void> cancel() async {
    try {
      _ticker?.cancel();
      _ticker = null;
      _startedAt = null;
      await _recorder.stop();
      final path = _currentPath;
      _currentPath = null;
      if (path != null) {
        final f = File(path);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
  }

  static Future<void> dispose() async {
    _ticker?.cancel();
    try {
      await _recorder.dispose();
    } catch (_) {
      // Recorder was never created (or already disposed after a hot
      // reload). Safe to ignore — the platform channel is gone.
    }
  }
}

String formatVoiceDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
