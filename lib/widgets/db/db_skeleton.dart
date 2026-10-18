import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../theme/tokens.dart';

/// Wraps a subtree in a shimmer animation. Use with `DbSkeletonBox` /
/// `DbSkeletonCircle` to compose content-shaped placeholders.
class DbShimmer extends StatelessWidget {
  const DbShimmer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (context.dependOnInheritedWidgetOfExactType<_DbShimmerScope>() != null) {
      return child;
    }
    final content = _DbShimmerScope(child: child);
    if (MediaQuery.disableAnimationsOf(context)) return content;
    return Shimmer.fromColors(
      baseColor: c.skeletonBase,
      highlightColor: c.skeletonHighlight,
      period: const Duration(milliseconds: 1500),
      direction: Directionality.of(context) == TextDirection.rtl
          ? ShimmerDirection.rtl
          : ShimmerDirection.ltr,
      child: content,
    );
  }
}

class _DbShimmerScope extends InheritedWidget {
  const _DbShimmerScope({required super.child});
  @override
  bool updateShouldNotify(_DbShimmerScope oldWidget) => false;
}

class DbSkeletonBox extends StatelessWidget {
  const DbSkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = DbRadius.sm,
  });
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.skeletonBase,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class DbSkeletonCircle extends StatelessWidget {
  const DbSkeletonCircle({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.skeletonBase, shape: BoxShape.circle),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Prebuilt patterns
// ═══════════════════════════════════════════════════════════════════

/// Card that mimics a course card row (icon tile + two lines + chevron).
class DbCourseCardSkeleton extends StatelessWidget {
  const DbCourseCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbShimmer(
      child: Container(
        padding: const EdgeInsets.all(DbSpace.x4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: DbRadius.rXl,
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            const DbSkeletonBox(width: 52, height: 52, radius: DbRadius.lg),
            const SizedBox(width: DbSpace.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  DbSkeletonBox(width: 140, height: 16),
                  SizedBox(height: DbSpace.x2),
                  DbSkeletonBox(width: 90, height: 12),
                  SizedBox(height: DbSpace.x3),
                  DbSkeletonBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal strip of 4 pills that mimics the gamification bar.
class DbGamificationBarSkeleton extends StatelessWidget {
  const DbGamificationBarSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbShimmer(
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: DbRadius.rLg,
                  border: Border.all(color: c.border),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: DbSpace.x2),
          ],
        ],
      ),
    );
  }
}

/// Mimics a list of message/notification rows.
class DbListSkeleton extends StatelessWidget {
  const DbListSkeleton({super.key, this.rows = 6, this.showAvatar = true});
  final int rows;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbShimmer(
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: DbRadius.rXl,
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x4,
                  vertical: DbSpace.x3,
                ),
                child: Row(
                  children: [
                    if (showAvatar) ...[
                      const DbSkeletonCircle(size: 40),
                      const SizedBox(width: DbSpace.x3),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          DbSkeletonBox(width: 160, height: 14),
                          SizedBox(height: DbSpace.x2),
                          DbSkeletonBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < rows - 1)
                Divider(
                    height: 1,
                    color: c.border,
                    indent: DbSpace.x4,
                    endIndent: DbSpace.x4),
            ],
          ],
        ),
      ),
    );
  }
}

/// Card grid skeleton for dashboards (2x2 or 4x1).
class DbStatGridSkeleton extends StatelessWidget {
  const DbStatGridSkeleton({super.key, this.count = 4, this.height = 96});
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbShimmer(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            Expanded(
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: DbRadius.rXl,
                  border: Border.all(color: c.border),
                ),
              ),
            ),
            if (i < count - 1) const SizedBox(width: DbSpace.x3),
          ],
        ],
      ),
    );
  }
}
