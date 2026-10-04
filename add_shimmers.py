#!/usr/bin/env python3
"""
Adds shimmer skeletons (shaped exactly like each screen) and replaces the
spinners on: Today tab, Profile, User profile, Notifications, Search.

Run from your Flutter project root:
    python3 add_shimmers.py
Backups are saved as *.bak. Safe to run more than once.
"""
KIT = r"""// ═══════════════════════════════════════════════════════════════════════════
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
      ).createShader(
          Rect.fromLTWH(centerX - band / 2, 0, band, size.height));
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
  const _CoverSkeleton({required this.coverHeight, this.avatar = 96});
  final double coverHeight;
  final double avatar;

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
  const _StreakSkeleton({this.twoMinis = true, this.cells = 30});
  final bool twoMinis;
  final int cells;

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
class TodaySkeleton extends StatelessWidget {
  const TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySkeletonPage(
      maxWidth: 760,
      gap: 18,
      sections: [
        // Greeting + stat pills
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DayBone(width: 150, height: 12),
              SizedBox(height: 8),
              DayBone(width: 230, height: 28, radius: 8),
              SizedBox(height: 14),
              Row(
                children: [
                  DayBone(width: 64, height: 34, radius: 17),
                  SizedBox(width: 8),
                  DayBone(width: 64, height: 34, radius: 17),
                  SizedBox(width: 8),
                  DayBone(width: 78, height: 34, radius: 17),
                ],
              ),
            ],
          ),
        ),

        // Up next hero
        const DayBone(height: 150, radius: 26),

        // Today: goal ring + quests
        _titled(
          70,
          DaySurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const DayBone(height: 78, circle: true),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _Line(factor: 0.5, height: 15),
                            const SizedBox(height: 8),
                            const _Line(factor: 0.7, height: 10),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                for (var i = 0; i < 5; i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  const Expanded(
                                      child: DayBone(height: 6, radius: 3)),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.border),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: Row(
                    children: [
                      DayBone(width: 100, height: 14),
                      Spacer(),
                      DayBone(width: 52, height: 12),
                    ],
                  ),
                ),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        const DayBone(width: 36, height: 36, radius: 11),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _Line(
                                        factor: const [0.6, 0.72, 0.5][i],
                                        height: 13),
                                  ),
                                  const SizedBox(width: 8),
                                  const DayBone(width: 28, height: 10),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const DayBone(height: 5, radius: 3),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // Due for review
        _titled(
          120,
          const DaySkeletonList(
              rows: 2, leadSize: 34, lines: 1, trailing: 28, indent: 62),
        ),

        // Your day
        _titled(
          90,
          const DaySurface(
            padding: EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: DayBone(height: 104, radius: 16)),
                SizedBox(width: 8),
                Expanded(child: DayBone(height: 104, radius: 16)),
                SizedBox(width: 8),
                Expanded(child: DayBone(height: 104, radius: 16)),
              ],
            ),
          ),
        ),

        // League
        _titled(
          70,
          const DaySurface(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                DayBone(height: 52, circle: true),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(factor: 0.5, height: 15),
                      SizedBox(height: 8),
                      _Line(factor: 0.7, height: 10),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    DayBone(width: 38, height: 20),
                    SizedBox(height: 6),
                    DayBone(width: 64, height: 10),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Try today + 4 shortcuts
        _titled(
          80,
          DaySurface(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      DayBone(width: 48, height: 48, radius: 14.4),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Line(factor: 0.3, height: 10),
                            SizedBox(height: 6),
                            _Line(factor: 0.5, height: 14),
                            SizedBox(height: 6),
                            _Line(factor: 0.75, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        const Expanded(
                          child: SizedBox(
                            height: 84,
                            child: Column(
                              children: [
                                DayBone(width: 52, height: 52, radius: 15.6),
                                SizedBox(height: 9),
                                DayBone(width: 46, height: 10),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Friends' activity
        _titled(
          130,
          const DaySkeletonList(
              rows: 3, leadSize: 40, lines: 2, trailing: 24, indent: 68),
        ),
      ],
    );
  }
}

/// Your profile — cover, avatar, name, summary, stats, streak, menu.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const DaySkeletonPage(
      header: _CoverSkeleton(coverHeight: 220),
      sections: [
        Column(
          children: [
            SizedBox(height: 10),
            DayBone(width: 160, height: 24, radius: 8),
            SizedBox(height: 8),
            DayBone(width: 190, height: 13),
            SizedBox(height: 18),
            _SummarySkeleton(cells: 3, footer: true),
          ],
        ),
        _StatsTitled(),
        _StreakTitled(),
        _MenuTitled(rows: 2),
        _MenuTitled(rows: 3),
      ],
    );
  }
}

class _StatsTitled extends StatelessWidget {
  const _StatsTitled({this.count = 9});
  final int count;
  @override
  Widget build(BuildContext context) =>
      _titled(90, DaySkeletonGrid(count: count));
}

class _StreakTitled extends StatelessWidget {
  const _StreakTitled({this.twoMinis = true});
  final bool twoMinis;
  @override
  Widget build(BuildContext context) =>
      _titled(120, _StreakSkeleton(twoMinis: twoMinis));
}

class _MenuTitled extends StatelessWidget {
  const _MenuTitled({required this.rows});
  final int rows;
  @override
  Widget build(BuildContext context) => _titled(
        80,
        DaySkeletonList(rows: rows, leadSize: 34, lines: 2, indent: 62),
      );
}

/// Someone else's profile — cover, avatar, name, actions, summary, streak,
/// stats.
class UserProfileSkeleton extends StatelessWidget {
  const UserProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const DaySkeletonPage(
      header: _CoverSkeleton(coverHeight: 170),
      sections: [
        Column(
          children: [
            SizedBox(height: 10),
            DayBone(width: 150, height: 24, radius: 8),
            SizedBox(height: 8),
            DayBone(width: 120, height: 13),
          ],
        ),
        Row(
          children: [
            Expanded(child: DayBone(height: 48, radius: 16)),
            SizedBox(width: 10),
            Expanded(child: DayBone(height: 48, radius: 16)),
          ],
        ),
        _SummarySkeleton(cells: 4),
        _StreakTitled(twoMinis: false),
        _StatsTitled(count: 3),
      ],
    );
  }
}

/// Notifications — filter chips, then day groups of rows.
class NotificationsSkeleton extends StatelessWidget {
  const NotificationsSkeleton({super.key});

  Widget _row(int i) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DayBone(height: 44, circle: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Line(
                            factor: const [0.7, 0.55, 0.8, 0.6][i % 4],
                            height: 14),
                      ),
                      const SizedBox(width: 8),
                      const DayBone(width: 34, height: 10),
                    ],
                  ),
                  const SizedBox(height: 9),
                  _Line(factor: const [0.9, 0.8, 0.95, 0.7][i % 4], height: 10),
                  const SizedBox(height: 6),
                  _Line(factor: const [0.55, 0.4, 0.6, 0.35][i % 4], height: 10),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _group(BuildContext context, int rows) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(6, 18, 6, 10),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: DayBone(width: 70, height: 14),
          ),
        ),
        DaySurface(
          child: Column(
            children: [
              for (var i = 0; i < rows; i++) ...[
                if (i > 0) Divider(height: 1, color: c.border, indent: 70),
                _row(i),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottom + 32),
        children: [
          const SizedBox(
            height: 40,
            child: Row(
              children: [
                DayBone(width: 52, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 92, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 84, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 70, height: 36, radius: 18),
              ],
            ),
          ),
          _group(context, 4),
          _group(context, 2),
        ],
      ),
    );
  }
}

/// One search results section (header + rows) while people / messages load.
class SearchSectionSkeleton extends StatelessWidget {
  const SearchSectionSkeleton({super.key, this.rows = 3, this.lines = 1});
  final int rows;
  final int lines;

  @override
  Widget build(BuildContext context) {
    return DayShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(6, 14, 0, 6),
            child: SizedBox(
              height: 30,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DayBone(width: 80, height: 14),
              ),
            ),
          ),
          DaySkeletonList(
            rows: rows,
            leadSize: 40,
            circle: true,
            lines: lines,
            indent: 66,
          ),
        ],
      ),
    );
  }
}
"""
import re, shutil, sys
from pathlib import Path

ok, skipped = [], []

def backup(p):
    b = Path(str(p) + '.bak')
    if not b.exists():
        shutil.copy2(p, b)

def add_import(s, rel):
    line = "import '%s';" % rel
    if line in s:
        return s
    # after the last import line
    last = list(re.finditer(r"^import .*;$", s, re.M))[-1]
    return s[:last.end()] + "\n" + line + s[last.end():]

def patch(path, fn, label):
    p = Path(path)
    if not p.exists():
        skipped.append(f"{label}: file not found ({path})"); return
    s = p.read_text(encoding='utf-8')
    try:
        new = fn(s)
    except Exception as e:
        skipped.append(f"{label}: {e}"); return
    if new == s:
        ok.append(f"{label}: already done"); return
    backup(p)
    p.write_text(new, encoding='utf-8')
    ok.append(f"{label}: done")

# 0. the kit ------------------------------------------------------------
kit = Path('lib/widgets/daybook_ui/day_skeletons.dart')
if not Path('lib/widgets/daybook_ui/daybook_ui.dart').exists():
    sys.exit('Run this from your project root (lib/widgets/daybook_ui/daybook_ui.dart not found).')
kit.write_text(KIT, encoding='utf-8')
ok.append('day_skeletons.dart: written')

IMPORT = '../../widgets/daybook_ui/day_skeletons.dart'

# 1. Today tab ----------------------------------------------------------
def today(s):
    m = re.search(r"class _TodayLoading extends StatelessWidget \{.*?\n\}\n", s, re.S)
    if not m:
        raise Exception('could not find class _TodayLoading')
    body = ("class _TodayLoading extends StatelessWidget {\n"
            "  const _TodayLoading({super.key});\n\n"
            "  @override\n"
            "  Widget build(BuildContext context) => const TodaySkeleton();\n"
            "}\n")
    if m.group(0) == body:
        return s
    s = s[:m.start()] + body + s[m.end():]
    s = s.replace("/// Plain, non-shimmer loading state for the Today tab — just a centered\n"
                  "/// spinner while `/home-summary` is in flight, no placeholder shapes.\n",
                  "/// Shimmer placeholder shaped exactly like the Today tab.\n")
    return add_import(s, IMPORT)
patch('lib/screens/dashboard/today_tab.dart', today, 'Today tab')

# 2. Profile ------------------------------------------------------------
def profile(s):
    m = re.search(r"class _ProfileSkeleton extends StatelessWidget \{.*?\n\}\n", s, re.S)
    if not m:
        raise Exception('could not find class _ProfileSkeleton')
    body = ("class _ProfileSkeleton extends StatelessWidget {\n"
            "  const _ProfileSkeleton({super.key});\n\n"
            "  @override\n"
            "  Widget build(BuildContext context) => const ProfileSkeleton();\n"
            "}\n")
    if m.group(0) == body:
        return s
    s = s[:m.start()] + body + s[m.end():]
    return add_import(s, IMPORT)
patch('lib/screens/profile/profile_screen.dart', profile, 'Profile')

# 3. User profile (someone else's) --------------------------------------
def user_profile(s):
    if 'UserProfileSkeleton(' in s:
        return s
    m = re.search(r"if \(_loading\) \{\s*return (?:const )?Center\([\s\S]*?CircularProgressIndicator[\s\S]*?\);\s*\}", s)
    if not m:
        raise Exception('could not find the loading spinner in _buildBody')
    s = s[:m.start()] + "if (_loading) {\n      return const UserProfileSkeleton(key: ValueKey('loading'));\n    }" + s[m.end():]
    return add_import(s, IMPORT)
up = 'lib/screens/profile/user_profile_screen.dart'
if not Path(up).exists():
    up = 'lib/screens/social/user_profile_screen.dart'
patch(up, user_profile, 'User profile')

# 4. Notifications ------------------------------------------------------
def notifications(s):
    if 'NotificationsSkeleton(' in s:
        return s
    m = re.search(r"return const Center\(\s*child: DbPageShimmer\([^)]*\)\s*\);", s)
    if not m:
        raise Exception('could not find the DbPageShimmer loading state')
    s = s[:m.start()] + "return const NotificationsSkeleton();" + s[m.end():]
    if 'DbPageShimmer' not in s:  # its import is now unused
        s = s.replace("import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';\n", "")
    return add_import(s, IMPORT)
patch('lib/screens/notifications/notifications_screen.dart', notifications, 'Notifications')

# 5. Search -------------------------------------------------------------
def search(s):
    if 'SearchSectionSkeleton(' in s:
        return s
    # a) drop the thin progress bar under the chips
    s2, n = re.subn(r"child: _loading\s*\?\s*LinearProgressIndicator\([\s\S]*?\)\s*:\s*null,",
                    "child: null, // loading now shows skeleton sections", s, count=1)
    if n != 1:
        raise Exception('could not find the LinearProgressIndicator')
    # b) skeleton sections in their real positions while loading
    anchor = "    return _list(ValueKey('results-$_scope'), children);"
    if anchor not in s2:
        raise Exception('could not find the results list return')
    s2 = s2.replace(anchor,
        "    // While people / messages load, show their shapes in their real\n"
        "    // positions (people first, messages last) instead of a spinner.\n"
        "    if (_loading && !tooShort) {\n"
        "      if (wantPeople && _people.isEmpty) {\n"
        "        children.insert(0, const SearchSectionSkeleton(rows: 3));\n"
        "      }\n"
        "      if (wantMessages && _messages.isEmpty) {\n"
        "        children.add(const SearchSectionSkeleton(rows: 2, lines: 2));\n"
        "      }\n"
        "    }\n\n" + anchor, 1)
    return add_import(s2, IMPORT)
patch('lib/screens/search/search_palette_screen.dart', search, 'Search')

print('\n'.join(['✓ ' + x for x in ok] + ['✗ ' + x for x in skipped]))
if skipped:
    print('\nSome screens were skipped — send me the file(s) above and I will adapt the patch.')
print('\nBackups: *.bak next to each changed file.  Now run: flutter analyze')