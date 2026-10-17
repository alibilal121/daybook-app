import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'erydu_animated_logo.dart';

/// Official Erydu brand logo.
///
/// Variants:
/// - mark: symbol only
/// - lockup: symbol + Erydu
/// - bilingual: symbol + Erydu + إريدو
///
/// The brand symbol is drawn entirely in Flutter using
/// [EryduAnimatedLogo]. No image or SVG assets are required.
enum AppLogoVariant {
  mark,
  lockup,
  bilingual,
}

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.variant = AppLogoVariant.lockup,
    this.size = 28,
    this.lang,
    this.mono = false,
    this.monoColor,
  });

  final AppLogoVariant variant;
  final double size;
  final String? lang;
  final bool mono;
  final Color? monoColor;

  // Official Erydu brand palette.
  static const Color _pine = Color(0xFF2B6E63);
  static const Color _darkPine = Color(0xFF1F544B);
  static const Color _paper = Color(0xFFF1F4F0);
  static const Color _lightPine = Color(0xFFDCEBE5);

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Maintain legibility for small logos.
    final effective = variant == AppLogoVariant.mark
        ? size.clamp(16.0, double.infinity).toDouble()
        : size.clamp(20.0, double.infinity).toDouble();

    final tint = monoColor ?? c.text;

    final symbol = EryduAnimatedLogo(
      size: effective,
      autoPlay: false,
      holdUntilReady: false,
      primaryPine: mono ? tint : _pine,
      darkPine: mono ? tint : _darkPine,
      paper: mono ? tint : _paper,
      lightBackground: _lightPine,
      shadowColor: Colors.transparent,
      showBackdrop: false,
      monochrome: mono,
    );

    Widget logo;

    switch (variant) {
      case AppLogoVariant.mark:
        logo = symbol;
        break;

      case AppLogoVariant.lockup:
        logo = _buildLockup(
          context: context,
          symbol: symbol,
          effective: effective,
          textColor: tint,
          bilingual: false,
        );
        break;

      case AppLogoVariant.bilingual:
        logo = _buildLockup(
          context: context,
          symbol: symbol,
          effective: effective,
          textColor: tint,
          bilingual: true,
        );
        break;
    }

    // Clear space around the complete brand mark.
    final clearSpace = effective * 0.2;

    return Padding(
      padding: EdgeInsets.all(clearSpace),
      child: logo,
    );
  }

  Widget _buildLockup({
    required BuildContext context,
    required Widget symbol,
    required double effective,
    required Color textColor,
    required bool bilingual,
  }) {
    final isArabic = lang?.toLowerCase().startsWith('ar') ?? false;

    final englishName = Text(
      'Erydu',
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        color: textColor,
        fontSize: effective * 0.68,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.65,
        height: 1.0,
      ),
    );

    final arabicName = Text(
      'إريدو',
      maxLines: 1,
      softWrap: false,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        color: textColor,
        fontSize: effective * 0.40,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    );

    Widget wordmark;

    if (bilingual) {
      wordmark = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: isArabic
            ? [
                arabicName,
                SizedBox(height: effective * 0.06),
                englishName,
              ]
            : [
                englishName,
                SizedBox(height: effective * 0.06),
                arabicName,
              ],
      );
    } else {
      // Keep the official Erydu name in both locales.
      wordmark = englishName;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      textDirection: TextDirection.ltr,
      children: [
        symbol,
        SizedBox(width: effective * 0.28),
        wordmark,
      ],
    );
  }
}
