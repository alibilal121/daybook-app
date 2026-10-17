#!/usr/bin/env python3
"""Batch 3: opt-in 3D art on dashboard, profiles, learning, achievements."""
from pathlib import Path
import os
ROOT=Path(__file__).resolve().parents[3]
ART=ROOT/'lib/widgets/brand/erydu_3d_art.dart'
targets={
'lib/widgets/daybook_ui/profile_parts.dart':[
('Icon(d.icon, size: 17, color: d.tint)','EryduSymbol(icon: d.icon, size: 26, color: d.tint)'),
('DayIconTile(icon: d.icon, tint: d.tint, size: 36)','EryduSymbol(icon: d.icon, color: d.tint, size: 45)'),
('DayIconTile(icon: icon, tint: tint, size: 36)','EryduSymbol(icon: icon, color: tint, size: 43)')],
'lib/screens/dashboard/today_tab.dart':[
('Icon(icon, size: 16, color: tint)','EryduSymbol(icon: icon, size: 23, color: tint)'),
('child: Text(emoji, style: const TextStyle(fontSize: 24))','child: EryduEmoji(emoji, size: 36)')],
'lib/screens/dashboard/today_extras.dart':[
('Icon(icon, size: 18, color: tint)','EryduSymbol(icon: icon, size: 25, color: tint)'),
('DayAppIcon(icon: pick.$1, tint: pick.$2, size: 48)','EryduSymbol(icon: pick.$1, size: 49, color: pick.$2)'),
('child: const Icon(LucideIcons.compass, size: 22, color: _gold)',"child: const EryduArt('compass', size: 36, fallback: '🧭')")],
'lib/screens/learning/units_screen.dart':[
('child: Icon(icon, color: accent, size: 22)','child: EryduSymbol(icon: icon, color: accent, size: 37)')],
'lib/screens/learning/learn_path_screen.dart':[
('child: Text(courseIcon, style: const TextStyle(fontSize: 28))','child: EryduEmoji(courseIcon, size: 36)'),
('Icon(icon, size: 18, color: color)','EryduSymbol(icon: icon, size: 24, color: color)')],
'lib/screens/learning/achievements_screen.dart':[
('child: Text(a.icon, style: const TextStyle(fontSize: 42))','child: EryduEmoji(a.icon, size: 66)')],
'lib/screens/learning/courses_screen.dart':[
('''Icon(LucideIcons.checkCircle2,
                            size: 13, color: c.success)''',"const EryduArt('check', size: 20, fallback: '✅')")],
'lib/widgets/learning/lesson_card.dart':[
('''child: Center(
                    child: Text(
                      icon,
                      style: TextStyle(
                        fontSize: 18,
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),''','''child: Center(child: icon == '✓'
                      ? const EryduArt('check', size: 32, fallback: '✅')
                      : EryduEmoji(icon, size: 35)),'''),
('Icon(LucideIcons.checkCircle, color: p.pine, size: 22)',"const EryduArt('check', size: 30, fallback: '✅')")],
'lib/widgets/learning/unit_section.dart':[
('Icon(LucideIcons.bookOpen, size: 16, color: c.primary)',"const EryduArt('book_open', size: 23, fallback: '📖')")],
'lib/screens/gamification/match_madness_screen.dart':[
('Icon(LucideIcons.checkCircle, color: c.success, size: 18)',"const EryduArt('check', size: 23, fallback: '✅')")],
'lib/widgets/gamification/streak_repair_card.dart':[
('Icon(LucideIcons.snowflake, color: Colors.blue.shade400)',"const EryduArt('freeze', size: 33, fallback: '❄️')")],
'lib/widgets/gamification/streak_repair_banner.dart':[
('icon: const Icon(LucideIcons.gem, size: 14)',"icon: const EryduArt('gem', size: 22, fallback: '💎')")],
'lib/screens/social/social_home_screen.dart':[
('Icon(icon, size: 16, color: highlight ? c.primary : c.textMuted)','EryduSymbol(icon: icon, size: 26, color: highlight ? c.primary : c.textMuted)'),
('Icon(LucideIcons.flame, size: 14, color: c.accent)',"const EryduArt('flame', size: 20, fallback: '🔥')")],
'lib/screens/learning/leaderboard_screen.dart':[
("'🔥 $streak',","'$streak 🔥',")],
}
changed=0;files=[]
for name,reps in targets.items():
 p=ROOT/name;before=p.read_text(encoding='utf-8');after=before
 for old,new in reps:
  if old in after:
   after=after.replace(old,new,1);changed+=1
  elif new not in after:
   raise RuntimeError('MISSING '+name+' '+repr(old[:90]))
 if after!=before:
  if not name.endswith('today_extras.dart'): # part directive: imports belong in parent
   importstmt="import '"+os.path.relpath(ART,p.parent).replace(os.sep,'/')+"';\n"
   if importstmt not in after:after=importstmt+after
  p.write_text(after,encoding='utf-8')
  files.append(name)
print('BATCH_3 replacements',changed,'files',len(files))
for f in files:print(f)
