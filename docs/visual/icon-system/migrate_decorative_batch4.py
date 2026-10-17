#!/usr/bin/env python3
"""Batch 4: collectibles, adventure lesson gates, speech cards, shared list rows."""
from pathlib import Path
import os
root=Path(__file__).resolve().parents[3]
art=root/'lib/widgets/brand/erydu_3d_art.dart'
targets={
 'lib/widgets/db/db_list_row.dart': [
  ('child: Icon(leadingIcon, size: 18, color: c.textMuted)',
   'child: EryduSymbol(icon: leadingIcon!, size: 29, color: c.textMuted)')],
 'lib/features/adventure/screens/inventory_screen.dart': [
  ('''child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 40),
                    ),''','child: EryduEmoji(emoji, size: 66),')],
 'lib/features/adventure/screens/adventure_shelf_screen.dart': [
  ('child: Icon(LucideIcons.lock, size: size * 0.4, color: Colors.white70)',
   'child: EryduSymbol(icon: LucideIcons.lock, size: size * 0.47, color: Colors.white70)'),
  ('? Icon(LucideIcons.check, size: 26, color: fg)',
   "? const EryduArt('check', size: 36, fallback: '✅')"),
  ('? Icon(LucideIcons.lock,\n                        size: 22, color: fg)',
   "? const EryduArt('lock', size: 34, fallback: '🔒')")],
 'lib/features/adventure/screens/book_map_screen.dart': [
  ('Icon(icon, size: 15, color: iconColor)',
   'EryduSymbol(icon: icon, size: 22, color: iconColor)'),
  ('Icon(LucideIcons.unlock, size: 18, color: c.success)',
   "const EryduArt('unlock', size: 26, fallback: '🔓')")],
 'lib/screens/learning/speaking_list_screen.dart': [
  ('child: Icon(LucideIcons.megaphone, color: color, size: 28)',
   "child: const EryduArt('microphone', size: 43, fallback: '🎤')")],
}
changed=0
for name,reps in targets.items():
 p=root/name;s=p.read_text();original=s
 for old,new in reps:
  if old in s:s=s.replace(old,new,1);changed+=1
  elif new not in s:raise RuntimeError(f'Missing {name} {old[:120]}')
 if s!=original:
  line=f"import '{os.path.relpath(art,p.parent).replace(os.sep, '/')}'\u003b\n" # safe Dart import
  if line not in s:s=line+s
  p.write_text(s)
print('Batch4 converted',changed,'icon sites across',len(targets),'files')
