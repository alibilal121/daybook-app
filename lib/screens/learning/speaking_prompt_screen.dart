import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import '../../core/api/api_client.dart';
import '../../models/speaking.dart';
import '../../providers/speaking_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/api/extra_api.dart';
import '../../core/upload/upload_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SpeakingPromptScreen extends StatefulWidget {
  final String promptId;
  const SpeakingPromptScreen({super.key, required this.promptId});

  @override
  State<SpeakingPromptScreen> createState() => _SpeakingPromptScreenState();
}

class _SpeakingPromptScreenState extends State<SpeakingPromptScreen> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  SpeakingPrompt? _prompt;
  bool _loading = true;
  bool _recording = false;
  bool _hasRecording = false;
  bool _playingBack = false;
  bool _uploading = false;
  bool _submitting = false;
  String? _recordedPath;
  int _recordedMs = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playingBack = s.playing);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await context.read<SpeakingProvider>().getPrompt(widget.promptId);
    if (!mounted) return;
    setState(() {
      _prompt = p;
      _loading = false;
    });
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        _snack('Microphone permission denied');
        return;
      }

      String path;
      if (kIsWeb) {
        // Web: record returns a blob URL, path is unused
        path = 'web-recording';
      } else {
        final dir = await getTemporaryDirectory();
        path =
            '${dir.path}/speaking_${DateTime.now().millisecondsSinceEpoch}.m4a';
      }

      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );

      _recordedMs = 0;
      setState(() {
        _recording = true;
        _hasRecording = false;
      });

      _recordTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) setState(() => _recordedMs += 100);
        if (_recordedMs >= 10000) _stopRecording(); // 10s max
      });
    } catch (e) {
      debugPrint('startRecording: $e');
      _snack('Could not start recording');
    }
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    try {
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _hasRecording = path != null;
        _recordedPath = path;
      });
    } catch (e) {
      debugPrint('stopRecording: $e');
      setState(() => _recording = false);
    }
  }

  Future<void> _playback() async {
    if (_recordedPath == null) return;
    try {
      if (kIsWeb) {
        await _player.setUrl(_recordedPath!);
      } else {
        await _player.setFilePath(_recordedPath!);
      }
      await _player.play();
    } catch (e) {
      debugPrint('playback: $e');
      _snack('Could not play recording');
    }
  }

  Future<void> _playExample() async {
    final url = _prompt?.exampleAudioUrl;
    if (url == null || url.isEmpty) return;
    try {
      final full =
          url.startsWith('http') ? url : 'https://realtime.erydu.com/api$url';
      await _player.setUrl(full);
      await _player.play();
    } catch (e) {
      debugPrint('example: $e');
    }
  }

  Future<void> _discard() async {
    await _player.stop();
    setState(() {
      _hasRecording = false;
      _recordedPath = null;
      _recordedMs = 0;
    });
  }

  Future<void> _submit() async {
    if (_recordedPath == null || _submitting) return;
    setState(() => _submitting = true);

    try {
      // 1. Upload the audio file
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) throw Exception('Not signed in');

      final up = await UploadService.upload(
        path: _recordedPath!,
        token: token,
      );
      if (!up.ok || up.url == null) {
        throw Exception(up.error ?? 'Upload failed');
      }

      // 2. Submit to the prompt
      final res = await context.read<ExtraApi>().speakingSubmit(
            promptId: widget.promptId,
            audioUrl: up.url!,
            durationSeconds: (_recordedMs / 1000).round(),
          );

      if (!mounted) return;
      if (res != null) {
        _snack('Submitted!');
        Navigator.pushNamed(context, '/speaking/submitted');
      } else {
        _snack('Submit failed — try again');
      }
    } catch (e) {
      if (mounted) _snack('Failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<String?> _uploadRecording(ApiClient api) async {
    try {
      final formData = FormData.fromMap({
        'file': kIsWeb
            ? await MultipartFile.fromBytes(
                await _blobToBytes(_recordedPath!),
                filename: 'recording.webm',
              )
            : await MultipartFile.fromFile(
                _recordedPath!,
                filename: 'recording.m4a',
              ),
      });

      final res = await api.dio.post('/admin/media/upload', data: formData);
      return res.data['url']?.toString();
    } catch (e) {
      debugPrint('upload: $e');
      return null;
    }
  }

  Future<List<int>> _blobToBytes(String blobUrl) async {
    // On web, _recorder.stop() may return a data URL or blob URL.
    // We use http_client to fetch bytes. Simpler: if the recorded path
    // is already a local file, read it. Otherwise return empty.
    if (blobUrl.startsWith('blob:') || blobUrl.startsWith('data:')) {
      // Simplest: return empty — real impl uses http.get
      return <int>[];
    }
    final file = File(blobUrl);
    if (await file.exists()) return await file.readAsBytes();
    return <int>[];
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.violet),
        ),
      );
    }
    if (_prompt == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Text('Prompt not found.', style: AppText.body(p.slate)),
        ),
      );
    }

    final pr = _prompt!;
    final seconds = (_recordedMs / 1000).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close_rounded, color: p.ink),
                        splashRadius: 22,
                      ),
                      const Spacer(),
                      Text(
                        '${pr.xpReward} XP',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ),

                // Prompt
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 40 : 24,
                      vertical: 16,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          children: [
                            if (pr.imageUrl != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: DuoImage(
                                  src: pr.imageUrl,
                                  width: 200,
                                  height: 200,
                                  radius: BorderRadius.circular(20),
                                ),
                              ),

                            Text(
                              'SAY THIS IN CHINESE',
                              style: AppText.dateLine(AppColors.violet),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              pr.targetText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: p.ink,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              pr.translation,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.neutral500,
                              ),
                            ),
                            if (pr.pronunciationHint != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.violet.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  pr.pronunciationHint!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.violet,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 32),

                            // Big mic / stop button
                            if (_recording)
                              GestureDetector(
                                onTap: _stopRecording,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: AppColors.rose,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.rose
                                            .withValues(alpha: 0.4),
                                        blurRadius: 28,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.stop_rounded,
                                    color: Colors.white,
                                    size: 64,
                                  ),
                                ),
                              )
                            else if (!_hasRecording)
                              GestureDetector(
                                onTap: _startRecording,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: AppColors.violet,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.violet
                                            .withValues(alpha: 0.4),
                                        blurRadius: 28,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.mic_rounded,
                                    color: Colors.white,
                                    size: 64,
                                  ),
                                ),
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _circleAction(
                                    icon: _playingBack
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: AppColors.sky,
                                    onTap: _playback,
                                  ),
                                  const SizedBox(width: 20),
                                  _circleAction(
                                    icon: Icons.delete_outline_rounded,
                                    color: AppColors.rose,
                                    onTap: _discard,
                                  ),
                                ],
                              ),

                            const SizedBox(height: 20),

                            if (_recording) ...[
                              Text(
                                'Recording…',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.rose,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${seconds}s / 10.0s',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.neutral500,
                                ),
                              ),
                            ] else if (_hasRecording) ...[
                              Text(
                                'Recording ready',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.green,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${seconds}s',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.neutral500,
                                ),
                              ),
                            ] else ...[
                              Text(
                                'Tap to record',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.slate,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Max 10 seconds',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.neutral400,
                                ),
                              ),
                            ],

                            if (pr.exampleAudioUrl != null) ...[
                              const SizedBox(height: 24),
                              GestureDetector(
                                onTap: _playExample,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.sky.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.volume_up_rounded,
                                          size: 16, color: AppColors.sky),
                                      SizedBox(width: 6),
                                      Text(
                                        'HEAR EXAMPLE',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                          color: AppColors.sky,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom button
                Container(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 40 : 24,
                    12,
                    wide ? 40 : 24,
                    20,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: AppColors.neutral200, width: 2),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: DuoButton(
                        label: _uploading ? 'Submitting…' : 'Submit',
                        onPressed:
                            (_hasRecording && !_uploading) ? _submit : null,
                        variant: _hasRecording
                            ? DuoButtonVariant.super_
                            : DuoButtonVariant.locked,
                        size: DuoButtonSize.lg,
                        fullWidth: true,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _circleAction({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
        child: Icon(icon, color: color, size: 34),
      ),
    );
  }
}
