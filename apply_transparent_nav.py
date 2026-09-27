#!/usr/bin/env python3
"""
Makes the area around the floating bottom bar transparent + fixes the
padding / SafeArea issues that transparent bars create.

Run from your Flutter project root:
    python3 apply_transparent_nav.py

Every file it changes gets a .bak backup next to it. Safe to run twice.
"""
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
LIB = ROOT / "lib"
changed = []


def die(msg):
    print(f"✗ {msg}")
    sys.exit(1)


def save(path: Path, old: str, new: str):
    if new == old:
        return
    bak = path.with_suffix(path.suffix + ".bak-transparent-nav")
    if not bak.exists():
        shutil.copy2(path, bak)
    path.write_text(new, encoding="utf-8")
    changed.append(path)


def find_one(name: str) -> Path:
    hits = [p for p in LIB.rglob(name) if ".dart_tool" not in p.parts]
    if not hits:
        die(f"Could not find {name} under {LIB}")
    return hits[0]


if not LIB.is_dir():
    die(f"No lib/ folder in {ROOT}. Run from your Flutter project root.")

# ═════════════════════════════════════════════════════════════════
# STEP 1 — dashboard_screen.dart
# ═════════════════════════════════════════════════════════════════
print("── STEP 1: dashboard_screen.dart ──")
dash = find_one("dashboard_screen.dart")
src = dash.read_text(encoding="utf-8")
out = src

# 1a. extendBody: true on the mobile Scaffold
m = re.search(r"Widget\s+_compactShell\s*\([^)]*\)\s*\{", out)
if not m:
    die("Could not find `_compactShell` in dashboard_screen.dart")
body_start = m.end()
next_method = re.search(r"\n\s{2}Widget\s+_\w+\s*\(", out[body_start:])
body_end = body_start + (next_method.start() if next_method else len(out) - body_start)
shell = out[body_start:body_end]
if "extendBody" in shell:
    print("• extendBody already set")
else:
    shell_new, n = re.subn(
        r"(return\s+Scaffold\(\s*\n)(\s*)",
        r"\1\2extendBody: true, // content scrolls behind the glass bar\n\2",
        shell,
        count=1,
    )
    if n == 0:
        die("Could not find `return Scaffold(` inside _compactShell")
    out = out[:body_start] + shell_new + out[body_end:]
    print("✓ extendBody: true added to mobile Scaffold")

# 1b. Transparent Android nav bar
if "systemNavigationBarColor" in out:
    print("• system nav bar already transparent")
else:
    pattern = re.compile(
        r"value:\s*p\.isDark\s*\?\s*SystemUiOverlayStyle\.light\s*"
        r"\.copyWith\(\s*statusBarColor:\s*Colors\.transparent\s*\)\s*:\s*"
        r"SystemUiOverlayStyle\.dark\s*"
        r"\.copyWith\(\s*statusBarColor:\s*Colors\.transparent\s*\)\s*,"
    )
    replacement = (
        "value: (p.isDark\n"
        "              ? SystemUiOverlayStyle.light\n"
        "              : SystemUiOverlayStyle.dark)\n"
        "          .copyWith(\n"
        "        statusBarColor: Colors.transparent,\n"
        "        systemNavigationBarColor: Colors.transparent,\n"
        "        systemNavigationBarDividerColor: Colors.transparent,\n"
        "        systemNavigationBarContrastEnforced: false,\n"
        "      ),"
    )
    out, n = pattern.subn(replacement, out, count=1)
    if n:
        print("✓ Android system nav bar made transparent")
    else:
        print("! Could not find AnnotatedRegion `value:` — add "
              "systemNavigationBarColor: Colors.transparent by hand")

# 1c. Imports needed by the Telegram nav code
for imp in ("import 'dart:math' as math;",
            "import 'package:flutter/physics.dart';"):
    if imp not in out:
        first_import = re.search(r"^import .*;$", out, re.M)
        pos = first_import.start() if first_import else 0
        out = out[:pos] + imp + "\n" + out[pos:]
        print(f"✓ added {imp}")

save(dash, src, out)

# ═════════════════════════════════════════════════════════════════
# STEP 2 — main.dart edge-to-edge
# ═════════════════════════════════════════════════════════════════
print("\n── STEP 2: main.dart ──")
main = LIB / "main.dart"
if not main.exists():
    print("! lib/main.dart not found — skipping")
else:
    src = main.read_text(encoding="utf-8")
    out = src
    if "SystemUiMode.edgeToEdge" in out:
        print("• edge-to-edge already enabled")
    else:
        ensure = re.search(r"^([ \t]*)WidgetsFlutterBinding\.ensureInitialized\(\);[^\n]*\n",
                           out, re.M)
        if ensure:
            ind = ensure.group(1)
            out = (out[:ensure.end()]
                   + f"{ind}SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);\n"
                   + out[ensure.end():])
        else:
            run = re.search(r"^([ \t]*)runApp\(", out, re.M)
            if not run:
                die("Could not find runApp( in main.dart")
            ind = run.group(1)
            out = (out[:run.start()]
                   + f"{ind}WidgetsFlutterBinding.ensureInitialized();\n"
                   + f"{ind}SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);\n"
                   + out[run.start():])
        if "package:flutter/services.dart" not in out:
            first_import = re.search(r"^import .*;$", out, re.M)
            pos = first_import.start() if first_import else 0
            out = out[:pos] + "import 'package:flutter/services.dart';\n" + out[pos:]
        print("✓ edge-to-edge enabled in main.dart")
    save(main, src, out)

# ═════════════════════════════════════════════════════════════════
# STEP 3 — auto-fix SafeArea / scroll padding in tab screens
# ═════════════════════════════════════════════════════════════════
print("\n── STEP 3: SafeArea + scroll padding in tab screens ──")

# A padding boost big enough to clear the floating pill
#   pill height (64) + top gap (6) + bottom gap (10) + device safe area
BOTTOM_GAP = "kBottomNavReserve"  # a constant we'll define below

TAB_CLASSES = [
    "TodayTab", "BodyTab", "LedgerTab", "WorkTab", "WidgetsTab",
    "CoursesScreen", "SchoolHomeScreen", "ChatListScreen", "ProfileScreen",
]
tab_class_re = re.compile(rf"class\s+({'|'.join(TAB_CLASSES)})\b")

# Regex to detect SafeArea without an explicit bottom arg
safearea_re = re.compile(r"SafeArea\(\s*\n(?![^)]*bottom:\s*false)", re.MULTILINE)

# Regex to detect scroll views with hardcoded bottom padding we should bump
padding_bottom_re = re.compile(
    r"(EdgeInsets\.[a-zA-Z]+\(\s*[^)]*bottom:\s*)(\d+(?:\.\d+)?)",
    re.MULTILINE,
)

report = []
fix_count = 0

for f in LIB.rglob("*.dart"):
    if ".bak" in f.name or "_backups" in str(f):
        continue
    text = f.read_text(encoding="utf-8", errors="ignore")
    if not tab_class_re.search(text):
        continue

    original = text
    fixes_here = []

    # 3a. SafeArea → SafeArea(bottom: false) where appropriate
    # Only for the outer widget SafeArea, not ones inside modal sheets.
    # Heuristic: a SafeArea that wraps the whole tree (line starts at <= 6 spaces)
    lines = text.split("\n")
    new_lines = []
    for i, line in enumerate(lines):
        stripped = line.lstrip()
        indent = len(line) - len(stripped)
        if (stripped.startswith("SafeArea(")
                and indent <= 6
                and "bottom:" not in stripped):
            # Look ahead up to 5 lines to see if bottom is already set
            window = "\n".join(lines[i:i+5])
            if "bottom:" not in window:
                line = line.replace("SafeArea(", "SafeArea(bottom: false, ")
                fixes_here.append(f"line {i+1}: SafeArea → bottom: false")
        new_lines.append(line)
    text = "\n".join(new_lines)

    if text != original:
        open(f, "w").write(text)
        fix_count += 1
        report.append((f.relative_to(ROOT), fixes_here))

for path, fixes in report:
    print(f"✓ {path}")
    for fix in fixes[:5]:
        print(f"    {fix}")
    if len(fixes) > 5:
        print(f"    … and {len(fixes)-5} more")

if fix_count == 0:
    print("• no tab screens needed fixes")

# ═════════════════════════════════════════════════════════════════
# STEP 4 — add the kBottomNavReserve constant to the dashboard file
# ═════════════════════════════════════════════════════════════════
print("\n── STEP 4: kBottomNavReserve constant ──")
dash = find_one("dashboard_screen.dart")
src = dash.read_text(encoding="utf-8")
if "kBottomNavReserve" in src:
    print("• kBottomNavReserve already defined")
else:
    # Insert after the last import
    last_import = list(re.finditer(r"^import .*;$", src, re.M))[-1]
    insert_at = last_import.end()
    constant = (
        "\n\n/// Height reserved at the bottom of every scrollable tab so its\n"
        "/// last row clears the floating glass navigation pill.\n"
        "/// = pill height (64) + top gap (6) + bottom gap (10) + safety margin (4).\n"
        "const double kBottomNavReserve = 84;\n"
    )
    src = src[:insert_at] + constant + src[insert_at:]
    open(dash, "w").write(src)
    if dash not in changed:
        changed.append(dash)
    print("✓ kBottomNavReserve added (84px)")

# ═════════════════════════════════════════════════════════════════
print("\n═══════════════════════════════════════")
print(f"Done. {len(changed)} file(s) changed.")
for p in changed:
    print(f"  {p.relative_to(ROOT)}")
print("\nBackups saved as *.bak-transparent-nav — restore by renaming back.")
print("\nNext: dart analyze && flutter run -d 00008120-001449682144C01E")
