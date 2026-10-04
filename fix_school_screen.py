#!/usr/bin/env python3
"""Replace _SchoolSkeleton in school_home_screen.dart with a call to the
new SchoolSkeleton (grade heading + mock exams + downloads + review +
Subjects header + 6 subject rows)."""

import re, shutil, sys
from pathlib import Path

p = Path('lib/features/school/screens/school_home_screen.dart')
if not p.exists():
    sys.exit('school_home_screen.dart not found.')

src = p.read_text(encoding='utf-8')

NEW_CLASS = '''class _SchoolSkeleton extends StatelessWidget {
  const _SchoolSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SchoolSkeleton();
}
'''

# Match the whole class body (lazy to closing "}\n" at column 0).
pattern = re.compile(
    r"class _SchoolSkeleton extends StatelessWidget \{[\s\S]*?\n\}\n",
)
m = pattern.search(src)
if not m:
    sys.exit('Could not find _SchoolSkeleton class.')

if m.group(0).strip() == NEW_CLASS.strip():
    print('✓ _SchoolSkeleton: already replaced')
else:
    shutil.copy2(p, str(p) + '.bak')
    src = src[:m.start()] + NEW_CLASS + src[m.end():]
    # Ensure the import points at the kit.
    imp = "import '../../../widgets/daybook_ui/day_skeletons.dart';"
    if imp not in src:
        last = list(re.finditer(r"^import .*;$", src, re.M))[-1]
        src = src[:last.end()] + "\n" + imp + src[last.end():]
    p.write_text(src, encoding='utf-8')
    print('✓ _SchoolSkeleton: replaced with SchoolSkeleton()')
    print('  backup: lib/features/school/screens/school_home_screen.dart.bak')
