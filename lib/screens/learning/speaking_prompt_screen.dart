import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import '../../core/api/api_client.dart';
import '../../models/speaking.dart';
import '../../providers/speaking_provider.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/api/extra_api.dart';
import '../../core/upload/upload_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daybook_app/widgets/db/db.dart';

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

      final res = await api.dio.post('/media/upload', data: formData);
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
    final c = DbColors.of(context);

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 4, showAvatar: false),
        ),
      );
    }
    if (_prompt == null) {
      return Scaffold(
        backgroundColor: c.bg,
        body: DbEmptyState(icon: LucideIcons.micOff, title: 'Prompt not found.'),
      );
    }

    final pr = _prompt!;
    final seconds = (_recordedMs / 1000).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(LucideIcons.x, color: c.text),
                        splashRadius: 22,
                      ),
                      const Spacer(),
                      DbPill(
                        label: '${pr.xpReward} XP',
                        icon: LucideIcons.star,
                        color: c.warning,
                      ),
                    ],
                  ),
                ),

                // Prompt
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                      vertical: DbSpace.x4,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          children: [
                            if (pr.imageUrl != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: DbSpace.x5),
                                child: DuoImage(
                                  src: pr.imageUrl,
                                  width: 200,
                                  height: 200,
                                  radius: DbRadius.rXxl,
                                ),
                              ),

                            Text(
                              'SAY THIS OUT LOUD',
                              style: DbType.label.copyWith(color: c.primary),
                            ),
                            const SizedBox(height: DbSpace.x4),
                            Text(
                              pr.targetText,
                              textAlign: TextAlign.center,
                              style: DbType.display.copyWith(color: c.text, fontSize: 36),
                            ),
                            const SizedBox(height: DbSpace.x2),
                            Text(
                              pr.translation,
                              textAlign: TextAlign.center,
                              style: DbType.bodyLg.copyWith(color: c.textMuted),
                            ),
                            if (pr.pronunciationHint != null) ...[
                              const SizedBox(height: DbSpace.x3),
                              DbPill(label: pr.pronunciationHint!, color: c.primary),
                            ],

                            const SizedBox(height: DbSpace.x8),

                            // Big mic / stop button
                            if (_recording)
                              GestureDetector(
                                onTap: _stopRecording,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: c.danger,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: c.danger.withValues(alpha: 0.4),
                                        blurRadius: 28,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(LucideIcons.square, color: Colors.white, size: 64),
                                ),
                              )
                            else if (!_hasRecording)
                              GestureDetector(
                                onTap: _startRecording,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    color: c.primary,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: c.primary.withValues(alpha: 0.4),
                                        blurRadius: 28,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(LucideIcons.mic, color: Colors.white, size: 64),
                                ),
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _circleAction(
                                    context,
                                    icon: _playingBack ? LucideIcons.pause : LucideIcons.play,
                                    color: c.info,
                                    onTap: _playback,
                                  ),
                                  const SizedBox(width: DbSpace.x5),
                                  _circleAction(
                                    context,
                                    icon: LucideIcons.trash2,
                                    color: c.danger,
                                    onTap: _discard,
                                  ),
                                ],
                              ),

                            const SizedBox(height: DbSpace.x5),

                            if (_recording) ...[
                              Text(
                                'Recording…',
                                style: DbType.title.copyWith(color: c.danger),
                              ),
                              const SizedBox(height: DbSpace.x1),
                              Text(
                                '${seconds}s / 10.0s',
                                style: DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ] else if (_hasRecording) ...[
                              Text(
                                'Recording ready',
                                style: DbType.title.copyWith(color: c.success),
                              ),
                              const SizedBox(height: DbSpace.x1),
                              Text(
                                '${seconds}s',
                                style: DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ] else ...[
                              Text(
                                'Tap to record',
                                style: DbType.title.copyWith(color: c.textMuted),
                              ),
                              const SizedBox(height: DbSpace.x1),
                              Text(
                                'Max 10 seconds',
                                style: DbType.caption.copyWith(color: c.textFaint),
                              ),
                            ],

                            if (pr.exampleAudioUrl != null) ...[
                              const SizedBox(height: DbSpace.x6),
                              GestureDetector(
                                onTap: _playExample,
                                child: DbPill(
                                  icon: LucideIcons.volume2,
                                  label: 'HEAR EXAMPLE',
                                  color: c.info,
                                ),
                              ),
                            ],

                            const SizedBox(height: DbSpace.x10),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom button
                Container(
                  padding: EdgeInsets.fromLTRB(
                    wide ? DbSpace.x10 : DbSpace.x5,
                    DbSpace.x3,
                    wide ? DbSpace.x10 : DbSpace.x5,
                    DbSpace.x5,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.border)),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: DbButton(
                        label: _uploading ? 'Submitting…' : 'Submit',
                        onPressed: (_hasRecording && !_uploading) ? _submit : null,
                        variant: DbButtonVariant.primary,
                        size: DbButtonSize.lg,
                        expand: true,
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

  Widget _circleAction(
    BuildContext context, {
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
