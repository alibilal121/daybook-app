#!/usr/bin/env python3
"""Read-only visual migration audit. Output is a review checklist, not a blind replacement list."""
from pathlib import Path
from collections import Counter
import re, sys, csv, datetime
mode=sys.argv[1]
assert mode in ('flutter','react')
root=Path.cwd()
base=root/'lib' if mode=='flutter' else root/'src'
ext='.dart' if mode=='flutter' else '.jsx'
out=root/('docs/visual/icon-system' if mode=='flutter' else 'docs/visual')
out.mkdir(parents=True,exist_ok=True)
# These names describe decorative/high-visibility icons; small controls still need visual judgement.
premium={
'heart','heartPulse','heartHandshake','gem','flame','snowflake','star','trophy','medal','crown','award',
'target','zap','sparkles','partyPopper','gift','bookOpen','bookMarked','bookOpenText','graduationCap',
'headphones','mic','volume2','ear','radio','languages','compass','backpack','swords','gamepad2',
'shoppingBag','map','mapPin','wifiOff','cloudOff','cloudDownload','lock','shieldCheck','badgeCheck',
'checkCircle','calendarCheck','library','lightbulb','userCircle','users','messageCircle','bookOpenCheck',
'Flame','Heart','Gem','Star','Trophy','Medal','Crown','Award','Target','Zap','Sparkles','PartyPopper','Gift',
'BookOpen','GraduationCap','Headphones','Mic','Volume2','Compass','ShoppingBag','Snowflake','Lock','WifiOff',
'CloudOff','DownloadCloud','ShieldCheck','BadgeCheck','CalendarCheck','BookMarked','Library','Map','Users',
'MessageCircle','CheckCircle2'
}
re_icons = re.compile(r'\b(?:LucideIcons|Icons)\.([A-Za-z_][A-Za-z0-9_]*)') if mode=='flutter' else re.compile(r'<(\w+)\b')
emoji_re=re.compile(r'[\u2600-\u27BF\U0001F000-\U0001FAFF]')
exclude_words=('sidebar','mobile_drawer','mobiledrawer','bottom_nav','bottomnavigation','navigationbar',
 'app_bar','appbar','topbar','searchpalette','search_palette') 
def group(file):
 f=file.lower()
 if 'chat' in f: return '03-chat-reactions'
 if 'gamification' in f or any(w in f for w in ('streak','leaderboard','achievement','quest_board','wager','gem_store')):return '01-rewards-gamification'
 if any(w in f for w in ('learning','lesson','school','guidebook','story','vocabulary','review','units','courses')):return '02-learning-school'
 if 'adventure' in f or 'game' in f:return '04-adventure-games'
 if 'marketplace' in f or 'library' in f:return '05-marketplace-library'
 if 'social' in f or 'profile' in f:return '06-social-profile'
 if 'practice' in f:return '07-practice'
 if 'dashboard' in f or 'today_tab' in f:return '08-dashboard-decorations-only'
 if 'onboarding' in f:return '09-onboarding'
 return '10-other-states'
def protected(file):
 low=file.lower()
 return any(w in low for w in exclude_words)
def relevant(line):
 # Avoid counting most Unicode translations/config/comments as visual usage.
 s=line.strip()
 return bool(s and not s.startswith(('//','*','<!--')) and
   (('Text(' in line or 'icon:' in line or 'icon=' in line or 'emoji' in line.lower()
      or 'child:' in line or 'Icon(' in line or '<' in line or 'TextSpan(' in line
      or 'return ' in line or 'const ' in line or 'span>' in line)))
rows=[]
for file in sorted(base.rglob('*'+ext)):
 rel=file.relative_to(root).as_posix()
 text=file.read_text(encoding='utf-8',errors='replace')
 hits=[]
 for n,line in enumerate(text.splitlines(),1):
  icons=[x for x in re_icons.findall(line) if x in premium]
  emoji=(bool(emoji_re.search(line)) and relevant(line))
  if icons or emoji:
   detail=', '.join(icons)
   if emoji:detail += (', ' if detail else '')+'emoji'
   hits.append((n,detail))
 if hits:
  integrated=(('EryduArt(' in text or 'EryduEmoji(' in text) if mode=='flutter'
     else ('<EryduArt' in text or '<EryduEmoji' in text))
  rows.append({'group':group(rel),'source':rel,'candidate_lines':len(hits),
    'already_3d_integrated':integrated,'locked_navigation_module':protected(rel),
    'examples':'; '.join(str(n)+': '+reason for n,reason in hits[:8])})
rows.sort(key=lambda x:(x['group'],x['locked_navigation_module'],-x['candidate_lines'],x['source']))
csv_path=out/('remaining_visual_candidates_'+mode+'.csv')
with csv_path.open('w',newline='',encoding='utf-8') as f:
 w=csv.DictWriter(f,fieldnames=list(rows[0].keys()) if rows else
 ['group','source','candidate_lines','already_3d_integrated','locked_navigation_module','examples'])
 w.writeheader();w.writerows(rows)
md=out/('REMAINING_VISUALS_'+mode.upper()+'.md')
lines=[
'# Erydu remaining 3D visuals — '+mode.title()+' source audit',
'',
'**Audited:** 2026-10-12. **Status:** candidate inventory, not proof every icon is decorative.',
'**Protected:** sidebar, bottom bar, app-bar notification/search controls and their existing styling.',
'**Completed earlier:** first batch for hearts, rewards, chat picker and chat reactions; files marked *partial* can still have unconverted icons.',
'**Data protection:** never replace lesson diagrams, user media, course cover images, logo/branding or user-supplied emoji content.',
'',
'## Candidate summary',
'',
'- Dart/JSX files reviewed: '+str(len(list(base.rglob('*'+ext)))),
'- Screen/widget files with candidate lines: '+str(len(rows)),
'- Candidate source lines (not individual icon assets): '+str(sum(r['candidate_lines'] for r in rows)),
'- Files with existing Erydu 3D usage AND more candidates: '+str(sum(1 for r in rows if r['already_3d_integrated'])),
'- Protected navigation-related source files flagged: '+str(sum(1 for r in rows if r['locked_navigation_module'])),
'',
'## File-by-file review checklist',
'',
'Legend: *partial* = already has some 3D art. *protected* = do not touch navigation icons; inspect only unrelated decorative areas.',
'']
groups={}
for r in rows: groups.setdefault(r['group'],[]).append(r)
for grp,rr in groups.items():
 lines.extend(['### '+grp,''])
 for r in rr:
  status=' [partial]' if r['already_3d_integrated'] else ''
  if r['locked_navigation_module']:status+=' [protected navigation]'
  lines.append('- [ ] `'+r['source']+'` — '+str(r['candidate_lines'])+' candidate lines'+status+'; e.g. '+r['examples'][:160])
 lines.append('')
lines.extend(['## Definition of done per screen','','1. Verify which tokens are truly decorative before replacing; preserve functional accessibility, icon hit targets and semantics.',
'2. Use bundled 3D artwork from the common asset registry, or commission original art when a generic emoji asset looks cheap or mismatched.',
'3. Verify 24/48/96px clarity, dark/light, small device widths, Arabic RTL and high text scaling.',
'4. Chat payloads remain Unicode text and existing messages/reactions continue to render.',
'5. Run analyzer/tests (Flutter) or JSX parse/build (React). No deployment before an actual production build and visual smoke test.',
'6. Add completed replacements to an asset manifest; do not call the app-wide migration complete solely because this checklist has been generated.',
''])
md.write_text('\n'.join(lines)+'\n',encoding='utf-8')
print('MODE',mode,'FILES',len(rows),'CANDIDATE_LINES',sum(r['candidate_lines'] for r in rows),
'PROTECTED',sum(r['locked_navigation_module'] for r in rows),'PARTIAL',sum(r['already_3d_integrated'] for r in rows),
'CSV',csv_path,'REPORT',md)
for grp,rr in groups.items():print(grp,len(rr),'files',sum(r['candidate_lines'] for r in rr),'lines')
