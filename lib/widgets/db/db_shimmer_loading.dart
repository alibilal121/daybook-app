import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'db_skeleton.dart';

/// A small shimmer bar sized to sit inside a button in place of its label.
class DbInlineShimmer extends StatelessWidget {
  const DbInlineShimmer({super.key, this.width = 60, this.height = 14});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: const DbShimmer(
        child: DbSkeletonBox(height: 14, radius: DbRadius.sm),
      ),
    );
  }
}

/// Full-screen shimmer page used when a screen has no more specific shape.
class DbPageShimmer extends StatelessWidget {
  const DbPageShimmer({super.key, this.rows = 6, this.showAvatar = false});

  final int rows;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: DbListSkeleton(rows: rows, showAvatar: showAvatar),
    );
  }
}

/// Shimmer form used on 2FA / phone-verify style screens.
class DbFormShimmer extends StatelessWidget {
  const DbFormShimmer({super.key, this.fields = 3});

  final int fields;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < fields; i++) ...[
            const DbSkeletonBox(height: 56, radius: DbRadius.lg),
            const SizedBox(height: DbSpace.x4),
          ],
          const DbSkeletonBox(height: 48, radius: DbRadius.lg),
        ],
      ),
    );
  }
}

/// Multi-column shimmer grid used on compare / grid screens.
class DbGridShimmer extends StatelessWidget {
  const DbGridShimmer({
    super.key,
    this.items = 8,
    this.columns = 2,
    this.aspect = 1.0,
  });

  final int items;
  final int columns;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: DbSpace.x3,
        crossAxisSpacing: DbSpace.x3,
        childAspectRatio: aspect,
        children: List.generate(
          items,
          (_) => const DbSkeletonBox(height: 120, radius: DbRadius.lg),
        ),
      ),
    );
  }
}
