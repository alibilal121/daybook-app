
import 'package:flutter/material.dart';

import 'erydu_animated_logo.dart';

/// Official interactive Erydu navigation logo.
///
/// Uses the same independently animated book-and-leaf symbol
/// as the splash screen.
class EryduDrawerLogo extends StatefulWidget {
  const EryduDrawerLogo({
    super.key,
    this.compact = false,
    this.onTap,
  });

  final bool compact;
  final VoidCallback? onTap;

  @override
  State<EryduDrawerLogo> createState() => _EryduDrawerLogoState();
}

class _EryduDrawerLogoState extends State<EryduDrawerLogo> {
  final GlobalKey<EryduAnimatedLogoState> _logoKey =
  GlobalKey<EryduAnimatedLogoState>();

  void _handleTap() {
    // Replay the independently animated pages and leaves.
    _logoKey.currentState?.play();

    // Preserve any existing navigation callback.
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final logoSize = widget.compact ? 32.0 : 39.0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _handleTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 6 : 9,
            vertical: widget.compact ? 5 : 7,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            textDirection: TextDirection.ltr,
            children: [
              EryduAnimatedLogo(
                key: _logoKey,
                size: logoSize,
                autoPlay: false,
                holdUntilReady: false,
                showBackdrop: false,
                primaryPine: const Color(0xFF2B6E63),
                darkPine: const Color(0xFF1F544B),
              ),
              SizedBox(width: widget.compact ? 8 : 11),
              Text(
                'Erydu',
                textDirection: TextDirection.ltr,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: widget.compact ? 16 : 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Backwards-compatible class.
///
/// Existing imports and calls to DaybookDrawerLogo keep working.
/// New code should use EryduDrawerLogo.
@Deprecated('Use EryduDrawerLogo instead.')
class DaybookDrawerLogo extends EryduDrawerLogo {
  const DaybookDrawerLogo({
    super.key,
    super.compact,
    super.onTap,
  });
}
