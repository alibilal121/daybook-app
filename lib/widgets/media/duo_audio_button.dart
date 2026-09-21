import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A big speaker button that plays audio.
/// Uses a simple interface — the actual playback is wired by the parent
/// (which will pick the audio backend later).
class DuoAudioButton extends StatelessWidget {
  const DuoAudioButton({
    super.key,
    this.audioUrl,
    this.onPlay,
    this.playing = false,
    this.size = 64,
  });
  final String? audioUrl;
  final VoidCallback? onPlay;
  final bool playing;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = audioUrl != null && audioUrl!.isNotEmpty;

    return GestureDetector(
      onTap: enabled ? onPlay : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFF1CB0F6) : const Color(0xFFE5E5E5),
          borderRadius: BorderRadius.circular(size / 4),
          border: Border(
            top: BorderSide(
              color:
                  enabled ? const Color(0xFF1899D6) : const Color(0xFFA3A3A3),
              width: 2,
            ),
            left: BorderSide(
              color:
                  enabled ? const Color(0xFF1899D6) : const Color(0xFFA3A3A3),
              width: 2,
            ),
            right: BorderSide(
              color:
                  enabled ? const Color(0xFF1899D6) : const Color(0xFFA3A3A3),
              width: 2,
            ),
            bottom: BorderSide(
              color:
                  enabled ? const Color(0xFF1899D6) : const Color(0xFFA3A3A3),
              width: 4,
            ),
          ),
        ),
        child: Icon(
          playing ? LucideIcons.volume2 : LucideIcons.volume2,
          color: Colors.white,
          size: size * 0.45,
        ),
      ),
    );
  }
}
