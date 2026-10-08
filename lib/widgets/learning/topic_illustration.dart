import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Drawn unit picture (same artwork as the website's TopicIllustration).
/// [wide] is the banner version (540 x 180); the default is the card version (320 x 180).
class TopicIllustration extends StatelessWidget {
  const TopicIllustration({super.key, required this.scene, this.wide = false, this.fit = BoxFit.cover});
  final String scene;
  final bool wide;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/scenes/$scene${wide ? '_wide' : ''}.svg',
      fit: fit,
      placeholderBuilder: (_) => const SizedBox.shrink(),
    );
  }
}
