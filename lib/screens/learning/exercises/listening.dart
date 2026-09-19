import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/audio/sound_service.dart';
import '../../../models/exercise.dart';
import '../../../theme/app_theme.dart';

class ListeningExercise extends StatefulWidget {
  final Exercise exercise;
  final String? selected;
  final bool? lastCorrect;
  final ValueChanged<String> onSelect;

  const ListeningExercise({
    super.key,
    required this.exercise,
    required this.selected,
    required this.lastCorrect,
    required this.onSelect,
  });

  @override
  State<ListeningExercise> createState() => _ListeningExerciseState();
}

class _ListeningExerciseState extends State<ListeningExercise> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
    // Auto-play after slight delay
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 300), _play);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final url = widget.exercise.audioUrl;
    if (url == null || url.isEmpty) return;
    try {
      final full =
          url.startsWith('http') ? url : 'https://realtime.erydu.com/api$url';
      await _player.setUrl(full);
      await _player.play();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.exercise.options ?? [];
    final showFeedback = widget.lastCorrect != null;

    return Column(
      children: [
        // Big speaker
        GestureDetector(
          onTap: _play,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: AppColors.sky,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.skyDark.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              _playing ? Icons.volume_up_rounded : Icons.volume_up_outlined,
              color: Colors.white,
              size: 64,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _playing ? 'Playing…' : 'Tap to hear again',
          style: AppText.body(AppColors.neutral500),
        ),
        const SizedBox(height: 32),

        // Options
        ...options.map((opt) {
          final isSelected = widget.selected == opt;
          final isCorrect = opt == widget.exercise.correctAnswer;

          Color bg = Colors.white;
          Color border = AppColors.neutral200;

          if (showFeedback && isCorrect) {
            bg = AppColors.green.withValues(alpha: 0.1);
            border = AppColors.green;
          } else if (showFeedback && isSelected && !isCorrect) {
            bg = AppColors.rose.withValues(alpha: 0.1);
            border = AppColors.rose;
          } else if (isSelected) {
            bg = AppColors.skyLight;
            border = AppColors.sky;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: showFeedback
                  ? null
                  : () {
                      sfx('tap');
                      widget.onSelect(opt);
                    },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    top: BorderSide(color: border, width: 2),
                    left: BorderSide(color: border, width: 2),
                    right: BorderSide(color: border, width: 2),
                    bottom: BorderSide(color: border, width: 4),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        opt,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral700,
                        ),
                      ),
                    ),
                    if (showFeedback && isCorrect)
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.green, size: 22),
                    if (showFeedback && isSelected && !isCorrect)
                      const Icon(Icons.cancel_rounded,
                          color: AppColors.rose, size: 22),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
