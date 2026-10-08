import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/lesson/course_visuals.dart';
import '../../core/media/media_url.dart';
import '../learning/topic_illustration.dart';

/// Story picture, same rules as the website's StoryCover:
///  - English stories share one sheet (`english-units-20261005.webp`, 2 columns x 5 rows);
///    `imageIndex` picks the tile.
///  - Older stories use a normal picture (png/jpg/webp) or an SVG.
///  - If nothing loads, a soft placeholder is shown.
class StoryCover extends StatelessWidget {
  const StoryCover({
    super.key,
    required this.imageUrl,
    this.imageIndex = 0,
    this.scene,
    this.unitId,
    this.width,
    this.height,
    this.radius,
  });
  final String? imageUrl;
  final int imageIndex;
  final String? scene;
  final String? unitId;
  final double? width;
  final double? height;
  final BorderRadius? radius;

  static const _sheetName = 'english-units-20261005.webp';

  @override
  Widget build(BuildContext context) {
    final url = resolveMediaUrl(imageUrl);
    Widget child;
    if (url == null) {
      child = _placeholder();
    } else if (url.contains(_sheetName)) {
      child = _SheetTile(url: url, index: imageIndex.clamp(0, 9), fallback: _placeholder());
    } else if (isSvgUrl(url)) {
      child = SvgPicture.network(url, fit: BoxFit.cover, placeholderBuilder: (_) => _placeholder());
    } else {
      child = Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _placeholder());
    }
    child = SizedBox(width: width, height: height, child: child);
    return radius == null ? child : ClipRRect(borderRadius: radius!, child: child);
  }

  Widget _placeholder() {
    final resolved = scene ?? unitScene(unitId);
    if (resolved != null) return TopicIllustration(scene: resolved);
    return _plain();
  }

  Widget _plain() => Container(
        color: const Color(0xFFF6F1E5),
        alignment: Alignment.center,
        child: const Icon(LucideIcons.bookOpen, color: Color(0xFFB8AE95), size: 28),
      );
}

/// One tile of the 2 x 5 cover sheet, stretched to fill the box (like the website).
class _SheetTile extends StatelessWidget {
  const _SheetTile({required this.url, required this.index, required this.fallback});
  final String url;
  final int index;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final col = index % 2;
    final row = index ~/ 2;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth.isFinite ? c.maxWidth : 160.0;
      final h = c.maxHeight.isFinite ? c.maxHeight : w / 1.87;
      return ClipRect(
        child: Stack(children: [
          Positioned(
            left: -col * w,
            top: -row * h,
            width: w * 2,
            height: h * 5,
            child: Image.network(url, fit: BoxFit.fill, errorBuilder: (_, __, ___) => fallback),
          ),
        ]),
      );
    });
  }
}
