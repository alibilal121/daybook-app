import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../core/api/extra_api.dart';
import '../../core/audio/sound_service.dart';
import '../../models/radio.dart';
import '../../providers/radio_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/media/duo_image.dart';

class RadioPlayerScreen extends StatefulWidget {
  final String episodeId;
  const RadioPlayerScreen({super.key, required this.episodeId});

  @override
  State<RadioPlayerScreen> createState() => _RadioPlayerScreenState();
}

class _RadioPlayerScreenState extends State<RadioPlayerScreen> {
  final _player = AudioPlayer();
  int _current = 0;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final d =
          await context.read<RadioProvider>().loadDetail(widget.episodeId);
      if (d != null && mounted) {
        setState(() {
          _current = d.lastLineIndex.clamp(0, d.lines.length - 1);
        });
      }
    });
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _playCurrent(RadioDetail d) async {
    if (d.lines.isEmpty) return;
    final line = d.lines[_current];
    if (line.audioUrl == null || line.audioUrl!.isEmpty) {
      // No audio — simulate
      setState(() => _playing = true);
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) {
        setState(() => _playing = false);
        _next(d);
      }
      return;
    }
    try {
      final full = line.audioUrl!.startsWith('http')
          ? line.audioUrl!
          : 'https://realtime.erydu.com/api${line.audioUrl}';
      await _player.setUrl(full);
      await _player.play();
    } catch (e) {
      debugPrint('play: $e');
    }
  }

  void _next(RadioDetail d) {
    // If we just finished the last line, mark complete
    if (_current >= d.lines.length - 1) {
      try {
        context.read<ExtraApi>().radioComplete(widget.episodeId);
      } catch (_) {}
    }
    if (_current < d.lines.length - 1) {
      setState(() => _current++);
      context.read<RadioProvider>().saveProgress(
            widget.episodeId,
            _current,
          );
    } else {
      _finish(d);
    }
  }

  void _prev() {
    if (_current > 0) setState(() => _current--);
  }

  Future<void> _finish(RadioDetail d) async {
    sfx('finish');
    final xp = await context.read<RadioProvider>().complete(widget.episodeId);
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('🎉 Episode complete!'),
        content: Text(
          xp > 0
              ? 'You earned $xp XP for finishing this episode.'
              : 'You already completed this episode.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<RadioProvider>(
          builder: (context, rp, _) {
            final d = rp.detailFor(widget.episodeId);
            if (d == null) {
              return const LoadingView(message: 'Loading episode…');
            }
            if (d.lines.isEmpty) {
              return Center(
                child: Text('No lines in this episode.',
                    style: AppText.body(p.slate)),
              );
            }

            final progress = (_current + 1) / d.lines.length;
            final line = d.lines[_current];

            return LayoutBuilder(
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
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor: AppColors.neutral200,
                                  valueColor: const AlwaysStoppedAnimation(
                                      AppColors.violet),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${_current + 1}/${d.lines.length}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.slate,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Episode header
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: wide ? 40 : 24),
                      child: Row(
                        children: [
                          DuoImage(
                            src: d.coverImageUrl,
                            width: 56,
                            height: 56,
                            radius: BorderRadius.circular(12),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: AppColors.neutral700,
                                  ),
                                ),
                                Text(
                                  d.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.neutral500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Line display
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? 40 : 24,
                          vertical: 16,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                              children: [
                                // Big avatar + line
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: AppColors.violet
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: AppColors.violet
                                          .withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      if (line.speakerAvatar != null)
                                        Text(
                                          line.speakerAvatar!,
                                          style: const TextStyle(fontSize: 64),
                                        ),
                                      if (line.speaker != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          line.speaker!.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.4,
                                            color: AppColors.violet,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      Text(
                                        line.text,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                          height: 1.35,
                                          color: AppColors.neutral700,
                                        ),
                                      ),
                                      if (line.translation != null) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          line.translation!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontStyle: FontStyle.italic,
                                            color: AppColors.neutral500,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // Play button
                                GestureDetector(
                                  onTap: () => _playCurrent(d),
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: AppColors.violet,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.violet
                                              .withValues(alpha: 0.35),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      _playing
                                          ? Icons.volume_up_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 48,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _playing ? 'Playing…' : 'Tap to play',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.neutral500,
                                  ),
                                ),

                                const SizedBox(height: 32),

                                // Lines list (transcript)
                                ...d.lines.asMap().entries.map((e) {
                                  final i = e.key;
                                  final l = e.value;
                                  final active = i == _current;
                                  final past = i < _current;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: GestureDetector(
                                      onTap: () => setState(() => _current = i),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 150),
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? AppColors.violet
                                                  .withValues(alpha: 0.1)
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: active
                                                ? AppColors.violet
                                                : AppColors.neutral200,
                                            width: 2,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            if (l.speakerAvatar != null)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 10),
                                                child: Text(
                                                  l.speakerAvatar!,
                                                  style: const TextStyle(
                                                      fontSize: 20),
                                                ),
                                              ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  if (l.speaker != null)
                                                    Text(
                                                      l.speaker!,
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        letterSpacing: 1,
                                                        color: past
                                                            ? AppColors
                                                                .neutral400
                                                            : AppColors.violet,
                                                      ),
                                                    ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    l.text,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: past
                                                          ? AppColors.neutral400
                                                          : AppColors
                                                              .neutral700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (past)
                                              const Icon(
                                                  Icons.check_circle_rounded,
                                                  color: AppColors.green,
                                                  size: 18),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom controls
                    Container(
                      padding: EdgeInsets.fromLTRB(
                          wide ? 40 : 24, 12, wide ? 40 : 24, 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top:
                              BorderSide(color: AppColors.neutral200, width: 2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DuoButton(
                              label: 'Previous',
                              onPressed: _current > 0 ? _prev : null,
                              variant: DuoButtonVariant.default_,
                              size: DuoButtonSize.lg,
                              fullWidth: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: DuoButton(
                              label: _current < d.lines.length - 1
                                  ? 'Next'
                                  : 'Finish',
                              onPressed: () => _next(d),
                              variant: DuoButtonVariant.secondary,
                              size: DuoButtonSize.lg,
                              fullWidth: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
