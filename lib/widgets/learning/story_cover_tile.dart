import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../media/duo_image.dart';
import '../media/learning_media_artwork.dart';

/// Renders the English-course 2-column × 5-row story-cover atlas exactly as
/// the React StoryCover component does. Other covers remain ordinary images.
class StoryCoverTile extends StatelessWidget {
  const StoryCoverTile({
    super.key,
    required this.src,
    required this.imageIndex,
    required this.width,
    required this.height,
    this.radius = const BorderRadius.all(Radius.circular(12)),
  });

  final String? src;
  final int imageIndex;
  final double width;
  final double height;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final url = AppConfig.resolveAssetUrl(src);
    if (url == null || !url.contains('english-units-20261005.webp')) {
      return DuoImage(
        src: src,
        width: width,
        height: height,
        fit: BoxFit.cover,
        radius: radius,
      );
    }

    final index = imageIndex.clamp(0, 9);
    final column = index % 2;
    final row = index ~/ 2;
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -column * width,
              top: -row * height,
              width: width * 2,
              height: height * 5,
              child: LearningMediaPicture(
                url: url,
                width: width * 2,
                height: height * 5,
                fit: BoxFit.fill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
