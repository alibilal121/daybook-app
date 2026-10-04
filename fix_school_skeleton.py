#!/usr/bin/env python3
"""Bump SchoolSkeleton to 6 subjects and match the enrolled screen's
exact card shapes (mock-exam CTA, downloads, review, subject rows)."""

import re, shutil, sys
from pathlib import Path

kit = Path('lib/widgets/daybook_ui/day_skeletons.dart')
if not kit.exists():
    sys.exit('day_skeletons.dart not found.')

NEW = '''class SchoolSkeleton extends StatelessWidget {
  const SchoolSkeleton({super.key, this.subjects = 6});
  final int subjects;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16 + 96),
        children: [
          // Grade heading ("Grade 12")
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: DayBone(width: 110, height: 22, radius: 8),
          ),
          const SizedBox(height: 8),

          // Mock exams CTA — primary card, 28px icon, 20 padding.
          DaySurface(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c.primary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(factor: 0.5, height: 15),
                      SizedBox(height: 6),
                      _Line(factor: 0.75, height: 10),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const DayBone(width: 20, height: 20, radius: 5),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Downloads card — 44 tile, 16 padding.
          const _SchoolRowCard(tileSize: 44, tileRadius: 12),
          const SizedBox(height: 12),

          // Review-due card — same shape.
          const _SchoolRowCard(tileSize: 44, tileRadius: 12),

          // "Subjects" section header + "My mastery" action.
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 10),
            child: Row(
              children: [
                DayBone(width: 90, height: 16, radius: 8),
                Spacer(),
                DayBone(width: 90, height: 14, radius: 7),
              ],
            ),
          ),

          // 6 subject cards (one per book in the grade).
          for (var i = 0; i < subjects; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const _SubjectCardSkeleton(),
          ],
        ],
      ),
    );
  }
}
'''

src = kit.read_text(encoding='utf-8')
pattern = re.compile(
    r"class SchoolSkeleton extends StatelessWidget \{.*?\n\}\n",
    re.S,
)
m = pattern.search(src)
if not m:
    sys.exit('SchoolSkeleton class not found in day_skeletons.dart')
if m.group(0) == NEW:
    print('✓ SchoolSkeleton: already up to date')
    sys.exit(0)

shutil.copy2(kit, str(kit) + '.bak')
src = src[:m.start()] + NEW + src[m.end():]
kit.write_text(src, encoding='utf-8')
print('✓ SchoolSkeleton: replaced (6 subjects, tighter card shapes)')
print('  backup: lib/widgets/daybook_ui/day_skeletons.dart.bak')
