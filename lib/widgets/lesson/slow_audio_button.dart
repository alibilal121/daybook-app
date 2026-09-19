import 'package:flutter/material.dart';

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

  static const _ink = Color(0xFF18181B);
  static const _line = Color(0xFFE4E4E7);
  static const _green = Color(0xFF10B981);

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
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _AudioBtn(
            active: _playing == 1.0,
            icon: Icons.volume_up_rounded,
            label: 'Play',
            onTap: () => _tap(1.0),
          ),
          const SizedBox(width: 8),
          _AudioBtn(
            active: _playing == 0.5,
            icon: Icons.slow_motion_video_rounded,
            label: 'Slow',
            onTap: () => _tap(0.5),
          ),
        ],
      ),
    );
  }
}

class _AudioBtn extends StatelessWidget {
  const _AudioBtn({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFFECFDF5) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active
                  ? _SlowAudioButtonState._green
                  : _SlowAudioButtonState._line,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active
                    ? _SlowAudioButtonState._green
                    : _SlowAudioButtonState._ink,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active
                      ? _SlowAudioButtonState._green
                      : _SlowAudioButtonState._ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
