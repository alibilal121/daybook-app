import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../db/db.dart';

/// Two audio buttons (normal + slow). Matches React SlowAudioButton.jsx.
///
/// The parent provides [onPlay] so the widget stays playback-agnostic.
class SlowAudioButton extends StatefulWidget {
  const SlowAudioButton({super.key, required this.onPlay});

  /// Called with `1.0` (normal) or `0.5` (slow).
  final Future<void> Function(double rate) onPlay;

  @override
  State<SlowAudioButton> createState() => _SlowAudioButtonState();
}

class _SlowAudioButtonState extends State<SlowAudioButton> {
  double? _playing;

  Future<void> _tap(double rate) async {
    if (_playing != null) return;
    setState(() => _playing = rate);
    try {
      await widget.onPlay(rate);
    } finally {
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) setState(() => _playing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DbPill(
            label: 'Play',
            icon: LucideIcons.volume2,
            selected: _playing == 1.0,
            onTap: () => _tap(1.0),
          ),
          const SizedBox(width: DbSpace.x2),
          DbPill(
            label: 'Slow',
            icon: LucideIcons.gauge,
            selected: _playing == 0.5,
            onTap: () => _tap(0.5),
          ),
        ],
      ),
    );
  }
}
