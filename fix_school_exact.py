#!/usr/bin/env python3
"""Rewrite SchoolSkeleton to match the real School tab, and make the screen
file actually call it."""

import re, shutil, sys
from pathlib import Path

NEW = r'''class SchoolSkeleton extends StatelessWidget {
  const SchoolSkeleton({super.key, this.subjects = 6});
  final int subjects;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Solid white bars for the primary CTA card (bones on the teal card
    // would be invisible, so we draw them by hand).
    Widget bar(double factor, double height, double alpha) =>
        FractionallySizedBox(
          widthFactor: factor,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );

    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // "Grade 12" heading (right-aligned in RTL).
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DayBone(width: 130, height: 26, radius: 8),
            ),
          ),
          const SizedBox(height: 8),

          // Mock-exams CTA — solid primary card.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(0.55, 15, 0.45),
                      const SizedBox(height: 8),
                      bar(0.80, 10, 0.30),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Downloads card.
          const DaySurface(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                DayBone(width: 44, height: 44, radius: 12),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(factor: 0.40, height: 14),
                      SizedBox(height: 6),
                      _Line(factor: 0.70, height: 10),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                DayBone(width: 18, height: 18, radius: 5),
              ],
            ),
          ),

          // Subjects header — "Subjects" on one side, "My mastery" on other.
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(4, 24, 4, 12),
            child: Row(
              children: [
                DayBone(width: 90, height: 16, radius: 8),
                Spacer(),
                DayBone(width: 80, height: 14, radius: 7),
              ],
            ),
          ),

          // 6 subject cards — 44 color tile, name + lessons, chevron.
          for (var i = 0; i < subjects; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const DaySurface(
              padding: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    DayBone(width: 44, height: 44, radius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Line(factor: 0.55, height: 14),
                          SizedBox(height: 8),
                          _Line(factor: 0.30, height: 10),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    DayBone(width: 18, height: 18, radius: 5),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
'''

kit = Path('lib/widgets/daybook_ui/day_skeletons.dart')
if not kit.exists():
    sys.exit('day_skeletons.dart not found.')

src = kit.read_text(encoding='utf-8')
m = re.search(r"class SchoolSkeleton extends StatelessWidget \{[\s\S]*?\n\}\n", src)
if not m:
    sys.exit('SchoolSkeleton not found.')
if m.group(0).strip() == NEW.strip():
    print('✓ SchoolSkeleton: already up to date')
else:
    shutil.copy2(kit, str(kit) + '.bak')
    kit.write_text(src[:m.start()] + NEW + src[m.end():], encoding='utf-8')
    print('✓ SchoolSkeleton: rewritten in day_skeletons.dart')

sp = Path('lib/features/school/screens/school_home_screen.dart')
if not sp.exists():
    sys.exit('school_home_screen.dart not found.')

ssrc = sp.read_text(encoding='utf-8')
NEW_CLASS = (
    "class _SchoolSkeleton extends StatelessWidget {\n"
    "  const _SchoolSkeleton({super.key});\n\n"
    "  @override\n"
    "  Widget build(BuildContext context) => const SchoolSkeleton();\n"
    "}\n"
)
mm = re.search(r"class _SchoolSkeleton extends StatelessWidget \{[\s\S]*?\n\}\n", ssrc)
if not mm:
    sys.exit('_SchoolSkeleton not found in screen file.')
if mm.group(0).strip() == NEW_CLASS.strip():
    print('✓ _SchoolSkeleton: already calling SchoolSkeleton()')
else:
    shutil.copy2(sp, str(sp) + '.bak')
    ssrc = ssrc[:mm.start()] + NEW_CLASS + ssrc[mm.end():]
    imp = "import '../../../widgets/daybook_ui/day_skeletons.dart';"
    if imp not in ssrc:
        last = list(re.finditer(r"^import .*;$", ssrc, re.M))[-1]
        ssrc = ssrc[:last.end()] + "\n" + imp + ssrc[last.end():]
    sp.write_text(ssrc, encoding='utf-8')
    print('✓ _SchoolSkeleton: screen now calls SchoolSkeleton()')
