import 'package:flutter/material.dart';

import '../../widgets/brand/erydu_animated_logo.dart';

/// Erydu Flutter boot splash screen.
///
/// Displays the animated Erydu brand logo.
///
/// The logo handles its entrance animation and calls
/// [onAnimationComplete] when the animation finishes.
///
/// If [holdUntilReady] is true, the logo continues its
/// subtle breathing animation while the app initializes.
class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    required this.onAnimationComplete,
    this.holdUntilReady = false,
  });

  final VoidCallback onAnimationComplete;
  final bool holdUntilReady;

  static const Color _backgroundColor = Color(0xFFF1F4F0);
  static const Color _primaryPine = Color(0xFF2B6E63);
  static const Color _darkPine = Color(0xFF1F544B);
  static const Color _lightPine = Color(0xFFDCEBE5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SizedBox.expand(
        child: Center(
          child: EryduAnimatedLogo(
            size: 220,
            autoPlay: true,
            holdUntilReady: holdUntilReady,
            onComplete: onAnimationComplete,
            primaryPine: _primaryPine,
            darkPine: _darkPine,
            paper: _backgroundColor,
            lightBackground: _lightPine,
            showBackdrop: false,
          ),
        ),
      ),
    );
  }
}
