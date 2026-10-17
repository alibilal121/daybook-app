// ═══════════════════════════════════════════════════════════════════════════
// Daybook skeletons — shimmer placeholders shaped exactly like the real
// screens, so loading never jumps when the content arrives.
//
//   DayShimmer          one animation for a whole screen; every DayBone
//                       inside sweeps in sync (light passes across the
//                       screen, not per-box)
//   DayBone             a placeholder block (rounded rect or circle)
//   DaySkeletonTitle    same height as a DaySection header
//   DaySkeletonRow      leading bone + 1–2 text lines + optional trailing
//   DaySkeletonList     rows inside a DaySurface card with inset dividers
//   DaySkeletonGrid     icon · number · label tiles (like PfStatGrid)
//   DaySkeletonPage     same paddings / max width / header as DayPage
//
//   TodaySkeleton · ProfileSkeleton · UserProfileSkeleton ·
//   NotificationsSkeleton · SearchSectionSkeleton — one per screen.
//
// Respects "reduce motion" (bones stay still).
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../db/db.dart';
import 'daybook_ui.dart';

part 'skeleton_today.part.dart';
part 'skeleton_profile.part.dart';
part 'skeleton_notifications.part.dart';
part 'skeleton_courses.part.dart';
part 'skeleton_school.part.dart';
part 'skeleton_course_detail.part.dart';

// ── Shimmer engine ───────────────────────────────────────────────────────

class DayShimmer extends StatefulWidget {
  const DayShimmer({super.key, required this.child});
  final Widget child;

  @override
  State<DayShimmer> createState() => _DayShimmerState();
}

class _DayShimmerState extends State<DayShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: dayTr(context, 'common.loading', 'Loading'),
      child: ExcludeSemantics(
        child: _ShimmerScope(animation: _c, child: widget.child),
      ),
    );
  }
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({required this.animation, required super.child});
  final Animation<double> animation;

  @override
  bool updateShouldNotify(_ShimmerScope old) => old.animation != animation;
}

/// A placeholder block. Inside a [DayShimmer] it shimmers; outside it's
/// a still, soft block. [width] null = fill the available width.
class DayBone extends StatelessWidget {
  const DayBone({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
    this.circle = false,
  });
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final base = c.text.withValues(alpha: 0.07);
    final highlight = c.text.withValues(alpha: 0.15);
    final scope = context.dependOnInheritedWidgetOfExactType<_ShimmerScope>();
    final w = circle ? height : (width ?? double.infinity);

    if (scope == null) {
      return Container(
        width: w,
        height: height,
        decoration: BoxDecoration(
          color: base,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
      );
    }

    final screenW = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: scope.animation,
      builder: (context, _) {
        // Global x of this bone, so all bones share one sweep across the
        // screen (read from the previous frame's layout).
        var dx = 0.0;
        final box = context.findRenderObject();
        if (box is RenderBox && box.attached && box.hasSize) {
          dx = box.localToGlobal(Offset.zero).dx;
        }
        return SizedBox(
          width: w,
          height: height,
          child: CustomPaint(
            painter: _BonePainter(
              t: scope.animation.value,
              dx: dx,
              screenW: screenW,
              base: base,
              highlight: highlight,
              radius: radius,
              circle: circle,
            ),
          ),
        );
      },
    );
  }
}

class _BonePainter extends CustomPainter {
  _BonePainter({
    required this.t,
    required this.dx,
    required this.screenW,
    required this.base,
    required this.highlight,
    required this.radius,
    required this.circle,
  });
  final double t;
  final double dx;
  final double screenW;
  final Color base;
  final Color highlight;
  final double radius;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // The light band travels from off-screen left to off-screen right.
    final band = screenW * 0.55;
    final centerX = -band + t * (screenW + band * 2) - dx;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [base, highlight, base],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(centerX - band / 2, 0, band, size.height));
    if (circle) {
      canvas.drawOval(rect, paint);
    } else {
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BonePainter o) =>
      o.t != t ||
      o.dx != dx ||
      o.screenW != screenW ||
      o.base != base ||
      o.highlight != highlight;
}

// ── Building blocks ──────────────────────────────────────────────────────

/// A line of "text" that takes [factor] of the available width.
class _Line extends StatelessWidget {
  const _Line({this.factor = 0.6, this.height = 12});
  final double factor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: factor,
      alignment: AlignmentDirectional.centerStart,
      child: DayBone(height: height, radius: height / 2),
    );
  }
}

/// Same footprint as a [DaySection] header (38 px).
class DaySkeletonTitle extends StatelessWidget {
  const DaySkeletonTitle({super.key, this.width = 110});
  final double width;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6, bottom: 6),
      child: SizedBox(
        height: 32,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: DayBone(width: width, height: 15, radius: 7),
        ),
      ),
    );
  }
}

class DaySkeletonRow extends StatelessWidget {
  const DaySkeletonRow({
    super.key,
    this.leadSize = 36,
    this.circle = false,
    this.lines = 2,
    this.trailing = 0,
    this.variant = 0,
  });
  final double leadSize;
  final bool circle;
  final int lines;

  /// Width of a small trailing bone (time, count…). 0 = none.
  final double trailing;

  /// Varies line lengths so a list doesn't look stamped.
  final int variant;

  static const _first = [0.62, 0.48, 0.7, 0.55];
  static const _second = [0.4, 0.56, 0.34, 0.46];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DayBone(
            width: leadSize,
            height: leadSize,
            radius: leadSize * 0.3,
            circle: circle,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: _first[variant % 4], height: 13),
                if (lines > 1) ...[
                  const SizedBox(height: 8),
                  _Line(factor: _second[variant % 4], height: 10),
                ],
              ],
            ),
          ),
          if (trailing > 0) ...[
            const SizedBox(width: 12),
            DayBone(width: trailing, height: 10, radius: 5),
          ],
        ],
      ),
    );
  }
}

class DaySkeletonList extends StatelessWidget {
  const DaySkeletonList({
    super.key,
    this.rows = 3,
    this.leadSize = 36,
    this.circle = false,
    this.lines = 2,
    this.trailing = 0,
    this.indent = 64,
  });
  final int rows;
  final double leadSize;
  final bool circle;
  final int lines;
  final double trailing;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) ...[
            if (i > 0) Divider(height: 1, color: c.border, indent: indent),
            DaySkeletonRow(
              leadSize: leadSize,
              circle: circle,
              lines: lines,
              trailing: trailing,
              variant: i,
            ),
          ],
        ],
      ),
    );
  }
}

/// icon · number · label tiles, same cell size as PfStatGrid.
class DaySkeletonGrid extends StatelessWidget {
  const DaySkeletonGrid({super.key, this.count = 9, this.columns = 3});
  final int count;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final rows = (count / columns).ceil();
    return DaySurface(
      child: Column(
        children: [
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var col = 0; col < columns; col++)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 16),
                      decoration: BoxDecoration(
                        border: BorderDirectional(
                          end: col < columns - 1
                              ? BorderSide(color: c.border)
                              : BorderSide.none,
                          bottom: r < rows - 1
                              ? BorderSide(color: c.border)
                              : BorderSide.none,
                        ),
                      ),
                      child: r * columns + col < count
                          ? const Column(
                              children: [
                                DayBone(width: 36, height: 36, radius: 10.8),
                                SizedBox(height: 12),
                                DayBone(width: 44, height: 18, radius: 6),
                                SizedBox(height: 6),
                                DayBone(width: 62, height: 10, radius: 5),
                              ],
                            )
                          : const SizedBox(height: 82),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Mirrors [DayPage]: optional edge-to-edge header, then padded sections
/// with the same max width and gaps. Not scrollable (it's a placeholder).
class DaySkeletonPage extends StatelessWidget {
  const DaySkeletonPage({
    super.key,
    required this.sections,
    this.header,
    this.maxWidth = 640,
    this.gap = 20,
  });
  final List<Widget> sections;
  final Widget? header;
  final double maxWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding:
            EdgeInsets.only(top: header == null ? 12 : 0, bottom: bottom + 40),
        children: [
          if (header != null) header!,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < sections.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
                        child: sections[i],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared profile pieces ────────────────────────────────────────────────

/// Cover + ringed avatar overlapping its bottom edge (ring = avatar + 12).
class _CoverSkeleton extends StatelessWidget {
  const _CoverSkeleton({required this.coverHeight});
  final double coverHeight;
  final double avatar = 96;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final ring = avatar + 12;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          children: [
            DayBone(height: coverHeight, radius: 0),
            SizedBox(height: ring / 2),
          ],
        ),
        Positioned(
          top: coverHeight - ring / 2,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
              child: DayBone(height: avatar, circle: true),
            ),
          ),
        ),
      ],
    );
  }
}

/// Summary card: [cells] × (icon · value · label), optional footer bar.
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton({required this.cells, this.footer = false});
  final int cells;
  final bool footer;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                for (var i = 0; i < cells; i++) ...[
                  if (i > 0)
                    VerticalDivider(
                        width: 1, indent: 4, endIndent: 4, color: c.border),
                  const Expanded(
                    child: Column(
                      children: [
                        DayBone(width: 18, height: 18, radius: 5),
                        SizedBox(height: 8),
                        DayBone(width: 52, height: 18, radius: 6),
                        SizedBox(height: 6),
                        DayBone(width: 44, height: 10, radius: 5),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (footer) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: c.border),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      DayBone(width: 92, height: 10, radius: 5),
                      Spacer(),
                      DayBone(width: 84, height: 10, radius: 5),
                    ],
                  ),
                  SizedBox(height: 10),
                  DayBone(height: 8, radius: 4),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mini stats + a 15-column heatmap (streak cards).
class _StreakSkeleton extends StatelessWidget {
  const _StreakSkeleton({this.twoMinis = true});
  final bool twoMinis;
  final int cells = 30;

  Widget _mini() => const Row(
        children: [
          DayBone(width: 36, height: 36, radius: 10.8),
          SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DayBone(width: 54, height: 14, radius: 6),
              SizedBox(height: 6),
              DayBone(width: 72, height: 10, radius: 5),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return DaySurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _mini()),
              if (twoMinis) Expanded(child: _mini()),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              const cols = 15;
              const gap = 5.0;
              final cell = (constraints.maxWidth - (cols - 1) * gap) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < cells; i++)
                    DayBone(width: cell, height: cell, radius: 4),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

Widget _titled(double titleWidth, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [DaySkeletonTitle(width: titleWidth), child],
    );

// ═══════════════════════════════════════════════════════════════════════════
// Screen skeletons
// ═══════════════════════════════════════════════════════════════════════════

/// Today (Home) — greeting, pills, Up next, Today card, review, your day,
/// league, shortcuts, friends' activity.
