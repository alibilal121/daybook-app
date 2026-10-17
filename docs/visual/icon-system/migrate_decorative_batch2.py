#!/usr/bin/env python3
"""Safe opt-in replacement of decorative Flutter icons with locally bundled 3D art.

No navigation files are edited. Every targeted replacement is asserted
against the current source, and a changed file is written only after all
its replacements are found. Running twice skips already-migrated targets.
"""
from pathlib import Path
import os
ROOT=Path(__file__).resolve().parents[3]
art=ROOT/'lib/widgets/brand/erydu_3d_art.dart'
changes={
'lib/widgets/db/db_empty_state.dart':[
('child: Icon(icon, size: 32, color: c.primary),','child: EryduSymbol(icon: icon, size: 46, color: c.primary),')],
'lib/widgets/learning/lesson_path.dart':[
('icon: const Icon(LucideIcons.bookOpen, size: 16),',"icon: const EryduArt('book_open', size: 22, fallback: '📖'),"),
('const Icon(LucideIcons.bookOpen,\n                          size: 15, color: _emerald700)',"const EryduArt('book_open', size: 22, fallback: '📖')"),
('''                      child: Icon(
                        iconData,
                        size: 30,
                        color: iconColor,
                      ),''','''                      child: EryduSymbol(
                        icon: iconData,
                        size: 36,
                        color: iconColor,
                      ),'''),
('''Icon(
                            locked
                                ? LucideIcons.lock
                                : story.completed
                                    ? LucideIcons.check
                                    : LucideIcons.bookOpen,
                            size: 14,
                            color: _emerald700)''','''EryduSymbol(
                            icon: locked
                                ? LucideIcons.lock
                                : story.completed
                                    ? LucideIcons.check
                                    : LucideIcons.bookOpen,
                            size: 20,
                            color: _emerald700)''')],
'lib/widgets/learning/lesson_button.dart':[
('child: Center(child: Icon(icon, color: iconColor, size: 36))','child: Center(child: EryduSymbol(icon: icon, color: iconColor, size: 42))')],
'lib/widgets/learning/legendary_button.dart':[
("icon: const Icon(LucideIcons.sparkles, size: 18),","icon: const EryduArt('sparkle', size: 24, fallback: '✨'),")],
'lib/widgets/gamification/streak_wager_card.dart':[
('Icon(LucideIcons.flame, color: c.warning, size: 20)',"const EryduArt('flame', size: 27, fallback: '🔥')"),
('Icon(LucideIcons.checkCircle, color: c.success, size: 32)',"const EryduArt('check', size: 39, fallback: '✅')"),
('Icon(LucideIcons.gem, color: c.warning, size: 14)',"const EryduArt('gem', size: 20, fallback: '💎')")],
'lib/screens/gamification/quest_board_screen.dart':[
('Icon(icon, size: 20, color: c.textMuted)','EryduSymbol(icon: icon, size: 27, color: c.textMuted)'),
('child: Text(quest.icon, style: const TextStyle(fontSize: 22))','child: EryduEmoji(quest.icon, size: 34)'),
('Icon(LucideIcons.checkCircle, color: c.primary, size: 26)',"const EryduArt('check', size: 33, fallback: '✅')")],
'lib/screens/learning/guidebook_screen.dart':[
('Icon(icon, size: 22, color: color)','EryduSymbol(icon: icon, size: 32, color: color)')],
'lib/screens/learning/progress_screen.dart':[
('''child: Icon(
                                  complete ? LucideIcons.checkCircle : LucideIcons.bookOpen,
                                  size: 20,
                                  color: complete ? c.success : c.primary,
                                ),''','''child: EryduSymbol(
                                  icon: complete ? LucideIcons.checkCircle : LucideIcons.bookOpen,
                                  size: 34,
                                  color: complete ? c.success : c.primary,
                                ),''')],
'lib/features/school/screens/lesson_reward_screen.dart':[
('''child: Icon(LucideIcons.trophy,
                            size: 30, color: emerald600),''',"child: const EryduArt('trophy', size: 53, fallback: '🏆'),"),
('''Icon(LucideIcons.zap,
                                          size: 14, color: emerald700)''',"const EryduArt('lightning', size: 22, fallback: '⚡')"),
('''Icon(LucideIcons.gem,
                                          size: 14, color: sky800)''',"const EryduArt('gem', size: 22, fallback: '💎')"),
('''Icon(LucideIcons.wallet,
                                      size: 16, color: violet900)''',"const EryduArt('gift', size: 23, fallback: '🎁')"),
('''Icon(LucideIcons.mapPin,
                                        size: 16, color: amber900)''',"const EryduArt('world_map', size: 24, fallback: '🗺️')")],
'lib/screens/onboarding/daily_goal_screen.dart':[
("Text('🎯', style: TextStyle(fontSize: 72))","EryduArt('target', size: 95, fallback: '🎯')"),
("Text(option.icon, style: const TextStyle(fontSize: 26))","EryduEmoji(option.icon, size: 41)")],
'lib/features/school/screens/subject_home_screen.dart':[
('Icon(LucideIcons.bookOpen, size: 16, color: c.textFaint)',"const EryduArt('book_open', size: 22, fallback: '📖')"),
('Icon(LucideIcons.cloudOff, size: 18, color: c.warning)',"const EryduArt('offline', size: 23, fallback: '📵')"),
('Icon(LucideIcons.cloudDownload, size: 16, color: c.textFaint)',"const EryduArt('download', size: 22, fallback: '📥')")],
'lib/features/adventure/screens/book_map_screen.dart':[
('''child: Icon(LucideIcons.star,
''','''child: EryduSymbol(icon: LucideIcons.star,
''')],
}
count=0; done=[]
for filename,reps in changes.items():
 p=ROOT/filename
 s=p.read_text(encoding='utf-8')
 original=s
 for old,new in reps:
  if old in s: s=s.replace(old,new,1);count+=1
  elif new not in s:raise RuntimeError(f'Mismatch {filename}: {old[:110]}')
 if s!=original:
  imp=os.path.relpath(art,p.parent)
  imp=imp.replace(os.sep,'/')
  stmt=f"import '{imp}';\n"
  if stmt not in s:s=stmt+s
  p.write_text(s,encoding='utf-8')
  done.append(filename)
print('MIGRATED',count,'UI_RENDER_SITES','FILES',len(done))
for d in done:print(d)
