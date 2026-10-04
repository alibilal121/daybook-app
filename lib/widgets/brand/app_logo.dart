import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/tokens.dart';
import 'daybook_animated_logo.dart';

/// Flutter port of `Logo.jsx` from the Daybook brand kit.
///
/// The `mark` variant is drawn entirely in code by [DaybookAnimatedLogo].
/// The lockup variants remain SVG because they contain wordmark typography.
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

  static const _brandDir = 'assets/branding';

  String _lockupAsset() {
    if (mono) {
      return '$_brandDir/logo-lockup-mono.svg';
    }

    if (variant == AppLogoVariant.bilingual) {
      return '$_brandDir/logo-lockup-bilingual.svg';
    }

    final isRtl = lang == 'ar' || lang == 'ku';

    return isRtl
        ? '$_brandDir/logo-lockup-ar.svg'
        : '$_brandDir/logo-lockup.svg';
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Keep very small marks readable.
    final effective =
    (variant == AppLogoVariant.mark && size < 16)
        ? 16.0
        : (size < 20 ? 20.0 : size);

    Widget logo;

    if (variant == AppLogoVariant.mark) {
      if (mono) {
        // Monochrome mark:
        // everything in the vector logo uses the same tint.
        //
        // The background is transparent so the mark can sit on any
        // surface while the D + bookmark/sun become the mono silhouette.
        final tint = monoColor ?? c.text;

        logo = DaybookAnimatedLogo(
          size: effective,
          autoPlay: false,
          background: Colors.transparent,
          letter: tint,
          accent: tint,
          showSun: true,
        );
      } else {
        // Normal brand mark.
        //
        // Uses the approved brand defaults:
        // Pine   #2B6E63
        // White  #FFFFFF
        // Amber  #F5A300
        logo = DaybookAnimatedLogo(
          size: effective,
          autoPlay: false,
          background: const Color(0xFF2B6E63),
          letter: Colors.white,
          accent: const Color(0xFFF5A300),
          showSun: true,
        );
      }
    } else {
      // Lockups keep their SVG because they contain wordmark typography.
      logo = SvgPicture.asset(
        _lockupAsset(),
        height: effective,
        fit: BoxFit.contain,
      );

      if (mono) {
        final tint = monoColor ?? c.text;

        logo = ColorFiltered(
          colorFilter: ColorFilter.mode(
            tint,
            BlendMode.srcIn,
          ),
          child: logo,
        );
      }
    }

    final clear = effective * 0.2;

    return Padding(
      padding: EdgeInsets.all(clear),
      child: logo,
    );
  }
}