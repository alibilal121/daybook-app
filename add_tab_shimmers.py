#!/usr/bin/env python3
"""Add shimmer skeletons for the Learning tab (CoursesScreen) and
School tab (SchoolHomeScreen). Appends to day_skeletons.dart."""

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
    last = list(re.finditer(r"^import .*;$", s, re.M))[-1]
    return s[:last.end()] + "\n" + line + s[last.end():]

kit = Path('lib/widgets/daybook_ui/day_skeletons.dart')
if not kit.exists():
    sys.exit('day_skeletons.dart not found. Run add_shimmers.py first.')

NEW_CLASSES = r'''

// ═══════════════════════════════════════════════════════════════════════════
// Learning tab (CoursesScreen) and School tab (SchoolHomeScreen)
// ═══════════════════════════════════════════════════════════════════════════

/// Learning tab — gamification strip, quick-action buttons, daily goal ring,
/// then a list of course cards (52px icon, title, language/level, desc).
class CoursesSkeleton extends StatelessWidget {
  const CoursesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DaySurface(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        for (var i = 0; i < 4; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          const Expanded(
                            child: Row(
                              children: [
                                DayBone(width: 28, height: 28, radius: 8),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DayBone(width: 40, height: 12, radius: 6),
                                      SizedBox(height: 6),
                                      DayBone(height: 6, radius: 3),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      DayBone(width: 96, height: 32, radius: 16),
                      SizedBox(width: 8),
                      DayBone(width: 110, height: 32, radius: 16),
                    ],
                  ),
                  const SizedBox(height: 20),
                  DaySurface(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const DayBone(height: 72, circle: true),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Line(factor: 0.4, height: 14),
                              const SizedBox(height: 8),
                              const _Line(factor: 0.7, height: 10),
                              const SizedBox(height: 12),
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
                  const SizedBox(height: 22),
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 4, bottom: 10),
                    child: DayBone(width: 90, height: 16, radius: 8),
                  ),
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    const _CourseCardSkeleton(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCardSkeleton extends StatelessWidget {
  const _CourseCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return DaySurface(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const DayBone(width: 52, height: 52, radius: 12),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: 0.5, height: 15),
                SizedBox(height: 8),
                Row(
                  children: [
                    DayBone(width: 46, height: 12, radius: 6),
                    SizedBox(width: 8),
                    DayBone(width: 34, height: 14, radius: 7),
                  ],
                ),
                SizedBox(height: 10),
                _Line(factor: 0.85, height: 10),
                SizedBox(height: 6),
                _Line(factor: 0.6, height: 10),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Row(
                children: [
                  DayBone(width: 22, height: 22, radius: 6),
                  SizedBox(width: 6),
                  DayBone(width: 22, height: 22, radius: 6),
                ],
              ),
              SizedBox(height: 10),
              DayBone(width: 18, height: 18, radius: 5),
            ],
          ),
        ],
      ),
    );
  }
}

/// School tab — grade heading, mock-exam CTA, downloads card, review-due
/// card, then the subjects list.
class SchoolSkeleton extends StatelessWidget {
  const SchoolSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: DayBone(width: 120, height: 20, radius: 8),
          ),
          const SizedBox(height: 8),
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
                      _Line(factor: 0.45, height: 15),
                      SizedBox(height: 8),
                      _Line(factor: 0.7, height: 10),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const DayBone(width: 20, height: 20, radius: 5),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _SchoolRowCard(tileSize: 44, tileRadius: 12),
          const SizedBox(height: 12),
          const _SchoolRowCard(tileSize: 44, tileRadius: 12),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 22, 4, 10),
            child: Row(
              children: [
                DayBone(width: 90, height: 16, radius: 8),
                Spacer(),
                DayBone(width: 90, height: 14, radius: 7),
              ],
            ),
          ),
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const _SubjectCardSkeleton(),
          ],
        ],
      ),
    );
  }
}

class _SchoolRowCard extends StatelessWidget {
  const _SchoolRowCard({required this.tileSize, required this.tileRadius});
  final double tileSize;
  final double tileRadius;

  @override
  Widget build(BuildContext context) {
    return DaySurface(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          DayBone(width: tileSize, height: tileSize, radius: tileRadius),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: 0.45, height: 14),
                SizedBox(height: 8),
                _Line(factor: 0.7, height: 10),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const DayBone(width: 18, height: 18, radius: 5),
        ],
      ),
    );
  }
}

class _SubjectCardSkeleton extends StatelessWidget {
  const _SubjectCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return DaySurface(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            const DayBone(width: 44, height: 44, radius: 12),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Line(factor: 0.55, height: 14),
                  SizedBox(height: 8),
                  _Line(factor: 0.35, height: 10),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const DayBone(width: 18, height: 18, radius: 5),
          ],
        ),
      ),
    );
  }
}
'''

if 'class CoursesSkeleton' not in kit.read_text(encoding='utf-8'):
    src = kit.read_text(encoding='utf-8').rstrip() + '\n' + NEW_CLASSES + '\n'
    backup(kit)
    kit.write_text(src, encoding='utf-8')
    ok.append('day_skeletons.dart: appended CoursesSkeleton + SchoolSkeleton')
else:
    ok.append('day_skeletons.dart: already contains CoursesSkeleton')


def courses(s):
    if 'CoursesSkeleton(' in s:
        return s
    old_hydrated = """        if (!_hydrated) {
          return const Padding(
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbCourseCardSkeleton(),
          );
        }"""
    if old_hydrated not in s:
        raise Exception('could not find the !_hydrated branch')
    s = s.replace(old_hydrated,
        """        if (!_hydrated) {
          return const CoursesSkeleton();
        }""", 1)
    old_loading = """                              ? Column(
                                  key: const ValueKey('loading'),
                                  children: [
                                    for (var i = 0; i < 4; i++)
                                      const Padding(
                                        padding:
                                            EdgeInsets.only(bottom: DbSpace.x3),
                                        child: DbCourseCardSkeleton(),
                                      ),
                                  ],
                                )"""
    if old_loading not in s:
        raise Exception('could not find the courses loading column')
    s = s.replace(old_loading,
        "                              ? const CoursesSkeleton(\n"
        "                                  key: ValueKey('loading'),\n"
        "                                )", 1)
    return add_import(s, '../../widgets/daybook_ui/day_skeletons.dart')


def school(s):
    if 'SchoolSkeleton(' in s:
        return s
    pattern = re.compile(
        r"class _SchoolSkeleton extends StatelessWidget \{[\s\S]*?\n\}\n",
    )
    m = pattern.search(s)
    if not m:
        raise Exception('could not find the _SchoolSkeleton class')
    new_body = (
        "class _SchoolSkeleton extends StatelessWidget {\n"
        "  const _SchoolSkeleton({super.key});\n\n"
        "  @override\n"
        "  Widget build(BuildContext context) => const SchoolSkeleton();\n"
        "}\n"
    )
    s = s[:m.start()] + new_body + s[m.end():]
    return add_import(s, '../../../widgets/daybook_ui/day_skeletons.dart')


for path, fn, label in [
    ('lib/screens/learning/courses_screen.dart', courses, 'Learning tab'),
    ('lib/features/school/screens/school_home_screen.dart', school, 'School tab'),
]:
    p = Path(path)
    if not p.exists():
        skipped.append(f'{label}: file not found ({path})')
        continue
    src = p.read_text(encoding='utf-8')
    try:
        new = fn(src)
    except Exception as e:
        skipped.append(f'{label}: {e}')
        continue
    if new == src:
        ok.append(f'{label}: already done')
        continue
    backup(p)
    p.write_text(new, encoding='utf-8')
    ok.append(f'{label}: done')


print('\n'.join(['✓ ' + x for x in ok] + ['✗ ' + x for x in skipped]))
if skipped:
    print('\nSome screens were skipped — send me the file(s) above.')
print('\nBackups: *.bak next to each changed file.  Now run: flutter analyze')
