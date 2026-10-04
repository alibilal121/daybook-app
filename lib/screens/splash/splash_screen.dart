import 'package:flutter/material.dart';

import '../../widgets/brand/daybook_animated_logo.dart';

/// Flutter boot splash.
///
/// DaybookAnimatedLogo owns the animation and calls [onAnimationComplete]
/// when its entrance animation finishes.
class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    required this.onAnimationComplete,
    this.holdUntilReady = false,
  });

  final VoidCallback onAnimationComplete;
  final bool holdUntilReady;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF1F4F0),
      child: Center(
        child: DaybookAnimatedLogo(
          size: 200,
          autoPlay: true,
          holdUntilReady: holdUntilReady,
          onComplete: onAnimationComplete,
        ),
      ),
    );
  }
}
