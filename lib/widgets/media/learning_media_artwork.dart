import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/config/learning_media_file_cache.dart';

/// Render server-published course illustrations from the persistent cache.
/// Only branding/mascot fallback artwork is bundled with the application.
class LearningMediaSvg extends StatelessWidget {
  const LearningMediaSvg(
      {super.key,
      this.url,
      this.fallbackAsset,
      this.width,
      this.height,
      this.fit = BoxFit.cover});

  final String? url;
  final String? fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = fallbackAsset != null
        ? SvgPicture.asset(fallbackAsset!,
            width: width, height: height, fit: fit)
        : SizedBox(width: width, height: height);
    if (url == null || url!.isEmpty) return fallback;
    if (kIsWeb) {
      return SvgPicture.network(url!,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, error, stack) => fallback);
    }
    // Memory SVG works across platforms; SvgPicture.file is intentionally
    // native-only in flutter_svg and cannot compile against dart:io on web.
    return FutureBuilder<Uint8List?>(
      future:
          LearningMediaFileCache.get(url!).then((file) => file?.readAsBytes()),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return fallback;
        return SvgPicture.memory(bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, error, stack) => fallback);
      },
    );
  }
}

class LearningMediaPicture extends StatelessWidget {
  const LearningMediaPicture(
      {super.key,
      required this.url,
      this.width,
      this.height,
      this.fit = BoxFit.cover});

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => kIsWeb
      ? Image.network(url,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, error, stack) =>
              SizedBox(width: width, height: height))
      : FutureBuilder<File?>(
          future: LearningMediaFileCache.get(url),
          builder: (context, snapshot) {
            final file = snapshot.data;
            if (file == null) {
              return SizedBox(
                  width: width,
                  height: height,
                  child:
                      const Center(child: Icon(LucideIcons.image, size: 24)));
            }
            return Image.file(file,
                width: width,
                height: height,
                fit: fit,
                errorBuilder: (_, error, stack) =>
                    SizedBox(width: width, height: height));
          },
        );
}
