#!/usr/bin/env python3
"""Add CourseDetailSkeleton (unit banner + lesson path bubbles) and
replace DbListSkeleton in course_detail_screen.dart."""

import re, shutil, sys
from pathlib import Path

NEW = r'''

// ═══════════════════════════════════════════════════════════════════════════
// Course detail (lesson path) — review card, description, green unit
// banner, then the winding star-bubble path below.
// ═══════════════════════════════════════════════════════════════════════════

class CourseDetailSkeleton extends StatelessWidget {
  const CourseDetailSkeleton({super.key, this.units = 1, this.bubbles = 4});
  final int units;
  final int bubbles;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 24, bottom: bottom + 32),
        children: [
          // Word-review card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: DaySurface(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const DayBone(width: 40, height: 40, circle: true),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Line(factor: 0.55, height: 14),
                        SizedBox(height: 8),
                        _Line(factor: 0.30, height: 10),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const DayBone(width: 32, height: 22, radius: 11),
                ],
              ),
            ),
          ),
          // Course description
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: 0.90, height: 12),
                SizedBox(height: 8),
                _Line(factor: 0.55, height: 12),
              ],
            ),
          ),
          // Unit sections
          for (var u = 0; u < units; u++) ...[
            if (u > 0) const SizedBox(height: 32),
            const _CourseUnitBannerSkeleton(),
            const SizedBox(height: 28),
            for (var i = 0; i < bubbles; i++) ...[
              if (i > 0) const SizedBox(height: 22),
              _CoursePathBubbleSkeleton(isFirst: i == 0),
            ],
          ],
        ],
      ),
    );
  }
}

class _CourseUnitBannerSkeleton extends StatelessWidget {
  const _CourseUnitBannerSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    // Tinted banner with the same footprint as CourseUnitSection's header.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.primary.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DayBone(width: 34, height: 12, radius: 6),
                Spacer(),
                DayBone(width: 54, height: 12, radius: 6),
              ],
            ),
            SizedBox(height: 20),
            Center(child: DayBone(width: 220, height: 22, radius: 8)),
            SizedBox(height: 14),
            Center(child: _Line(factor: 0.85, height: 11)),
            SizedBox(height: 8),
            Center(child: _Line(factor: 0.65, height: 11)),
          ],
        ),
      ),
    );
  }
}

class _CoursePathBubbleSkeleton extends StatelessWidget {
  const _CoursePathBubbleSkeleton({this.isFirst = false});
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final size = isFirst ? 88.0 : 68.0;
    return Column(
      children: [
        if (isFirst) ...[
          // START pill
          const DayBone(width: 62, height: 24, radius: 12),
          const SizedBox(height: 6),
        ],
        // Lesson bubble
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isFirst ? c.primary.withValues(alpha: 0.55) : c.surfaceAlt,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 12),
        const DayBone(width: 130, height: 12, radius: 6),
        const SizedBox(height: 6),
        DayBone(width: isFirst ? 46 : 60, height: 10, radius: 5),
      ],
    );
  }
}
'''

kit = Path('lib/widgets/daybook_ui/day_skeletons.dart')
if not kit.exists():
    sys.exit('day_skeletons.dart not found.')
src = kit.read_text(encoding='utf-8')
if 'class CourseDetailSkeleton' in src:
    print('✓ CourseDetailSkeleton: already present')
else:
    shutil.copy2(kit, str(kit) + '.bak')
    kit.write_text(src.rstrip() + '\n' + NEW + '\n', encoding='utf-8')
    print('✓ CourseDetailSkeleton: appended to day_skeletons.dart')

sp = Path('lib/screens/learning/course_detail_screen.dart')
if not sp.exists():
    sys.exit('course_detail_screen.dart not found.')
ssrc = sp.read_text(encoding='utf-8')

old = '''    if (_loading) {
      final loader = const Padding(
        padding: EdgeInsets.all(DbSpace.x5),
        child: DbListSkeleton(rows: 6),
      );
      return widget.embedded
          ? loader
          : Scaffold(
              appBar: AppBar(title: Text(t.t('common.loading'))),
              body: loader,
            );
    }'''

new = '''    if (_loading) {
      const loader = CourseDetailSkeleton();
      return widget.embedded
          ? loader
          : Scaffold(
              appBar: AppBar(title: Text(t.t('common.loading'))),
              body: loader,
            );
    }'''

if new in ssrc:
    print('✓ course_detail_screen.dart: already patched')
else:
    if old not in ssrc:
        sys.exit('Could not find the loading block in course_detail_screen.dart.')
    shutil.copy2(sp, str(sp) + '.bak')
    ssrc = ssrc.replace(old, new, 1)
    imp = "import '../../widgets/daybook_ui/day_skeletons.dart';"
    if imp not in ssrc:
        last = list(re.finditer(r"^import .*;$", ssrc, re.M))[-1]
        ssrc = ssrc[:last.end()] + "\n" + imp + ssrc[last.end():]
    sp.write_text(ssrc, encoding='utf-8')
    print('✓ course_detail_screen.dart: loading branch now uses CourseDetailSkeleton')
