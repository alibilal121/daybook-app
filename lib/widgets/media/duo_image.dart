import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/theme/tokens.dart';
import '../db/db_skeleton.dart';

/// Renders an image from either:
///   - a network URL (/media/... or https://...)
///   - a bundled asset
/// Falls back to a placeholder on error.
class DuoImage extends StatelessWidget {
  const DuoImage({
    super.key,
    required this.src,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.radius,
  });
  final String? src;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? radius;

  String? _resolve(String? s) {
    if (s == null || s.isEmpty) return null;
    if (s.startsWith('http')) return s;
    if (s.startsWith('/media/')) {
      // Backend base URL strips the /api for static files? No — static is on /api/media/...
      // But our upload returns /media/... and serves at /api/media/...
      // So we need to prefix with the API base URL.
      return 'https://realtime.erydu.com/api$s';
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final url = _resolve(src);

    final Widget placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFF2F5F1),
      child: const Center(
        child: Icon(LucideIcons.image, color: Color(0xFFA3A3A3), size: 32),
      ),
    );

    if (url == null) {
      return radius != null
          ? ClipRRect(borderRadius: radius!, child: placeholder)
          : placeholder;
    }

    // A downloaded, locally-cached image (see CourseDownloadManager) is
    // stored as a file:// path — load it from disk instead of the network.
    Widget img;
    if (url.startsWith('file://')) {
      img = Image.file(
        File.fromUri(Uri.parse(url)),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stack) => placeholder,
      );
    } else {
      img = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: const Color(0xFFF2F5F1),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: DbSkeletonBox(height: 160, radius: DbRadius.lg),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) => placeholder,
      );
    }

    if (radius != null) {
      img = ClipRRect(borderRadius: radius!, child: img);
    }

    return img;
  }
}
