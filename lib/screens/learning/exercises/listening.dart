import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/audio/sound_service.dart';
import '../../../core/i18n/l10n.dart';
import '../../../models/exercise.dart';
import '../../../widgets/db/db.dart';

class ListeningExercise extends StatefulWidget {
  final Exercise exercise;
  final String? selected;
  final bool? lastCorrect;
  final ValueChanged<String> onSelect;
  final Future<void> Function(double speed) onPlayAudio;

  const ListeningExercise({
    super.key,
    required this.exercise,
    required this.selected,
    required this.lastCorrect,
    required this.onSelect,
    required this.onPlayAudio,
  });

  @override
  State<ListeningExercise> createState() => _ListeningExerciseState();
}

class _ListeningExerciseState extends State<ListeningExercise> {
  bool _playing = false;

  Future<void> _play() async {
    if (widget.exercise.audioUrl == null || _playing) return;
    setState(() => _playing = true);
    try {
      await widget.onPlayAudio(1.0);
    } catch (e) {
      debugPrint('Listening recording playback failed: $e');
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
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
              color: c.info,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.volume2,
              color: Colors.white,
              size: 64,
            ),
          ),
        ),
        const SizedBox(height: DbSpace.x3),
        Text(
          _playing
              ? context.t('auto.playing')
              : context.t('auto.tap_to_hear_again'),
          style: DbType.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: DbSpace.x8),

        // Options
        ...options.map((opt) {
          final isSelected = widget.selected == opt;
          final isCorrect = opt == widget.exercise.correctAnswer;

          Color bg = c.surface;
          Color border = c.border;

          if (showFeedback && isCorrect) {
            bg = c.success.withValues(alpha: 0.1);
            border = c.success;
          } else if (showFeedback && isSelected && !isCorrect) {
            bg = c.danger.withValues(alpha: 0.1);
            border = c.danger;
          } else if (isSelected) {
            bg = c.primarySubtle;
            border = c.primary;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: DbSpace.x3),
            child: DbCard(
              color: bg,
              borderColor: border,
              onTap: showFeedback
                  ? null
                  : () {
                      sfx('tap');
                      widget.onSelect(opt);
                    },
              child: Row(
                children: [
                  Expanded(
                    child: Text(opt,
                        style: DbType.titleLg
                            .copyWith(color: c.text, fontSize: 16)),
                  ),
                  if (showFeedback && isCorrect)
                    Icon(LucideIcons.checkCircle, color: c.success, size: 22),
                  if (showFeedback && isSelected && !isCorrect)
                    Icon(LucideIcons.x, color: c.danger, size: 22),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
