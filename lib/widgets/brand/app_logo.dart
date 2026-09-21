import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/tokens.dart';

/// Flutter port of `Logo.jsx` from the Daybook brand kit.
enum AppLogoVariant { mark, lockup, bilingual }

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

  String _asset() {
    if (mono) {
      switch (variant) {
        case AppLogoVariant.mark:
          return '$_brandDir/logo-mark-mono.svg';
        case AppLogoVariant.bilingual:
        case AppLogoVariant.lockup:
          return '$_brandDir/logo-lockup-mono.svg';
      }
    }
    switch (variant) {
      case AppLogoVariant.mark:
        return '$_brandDir/logo-mark.svg';
      case AppLogoVariant.bilingual:
        return '$_brandDir/logo-lockup-bilingual.svg';
      case AppLogoVariant.lockup:
        final isRtl = lang == 'ar' || lang == 'ku';
        return isRtl
            ? '$_brandDir/logo-lockup-ar.svg'
            : '$_brandDir/logo-lockup.svg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    final effective = (variant == AppLogoVariant.mark && size < 16)
        ? 16.0
        : (size < 20 ? 20.0 : size);

    Widget logo = SvgPicture.asset(
      _asset(),
      height: effective,
      fit: BoxFit.contain,
    );

    if (mono) {
      final tint = monoColor ?? c.text;
      logo = ColorFiltered(
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
        child: logo,
      );
    }

    final clear = effective * 0.2;
    return Padding(padding: EdgeInsets.all(clear), child: logo);
  }
}
