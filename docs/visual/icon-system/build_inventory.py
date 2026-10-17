#!/usr/bin/env python3
"""Read-only Flutter icon inventory; writes CSV catalogs beside this script."""
import csv
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent
SOURCE = ROOT / 'lib'
ICON = re.compile(r'\b(LucideIcons|Icons|CupertinoIcons|FontAwesomeIcons)\.([A-Za-z_][A-Za-z0-9_]*)')

# Priorities concern the ART WORK, not the semantics of every code occurrence.
PREMIUM = set('heart heartPulse gem flame star trophy crown medal award snowflake target zap sparkles partyPopper badgeCheck checkCircle shieldCheck thumbsUp infinity'.split())
LEARNING = set('bookOpen bookOpenCheck bookOpenText bookMarked graduationCap library libraryBig languages mic ear volume2 headphones radio captions scrollText drama lightbulb clapperboard music pencil bookOpenCheck clipboardList'.split())
WORLD = set('swords compass backpack map mapPin footprints gamepad2 hammer shoppingBag store package scrollText droplet dumbbell apple turtle cookie'.split())
ENGAGEMENT = set('users userCircle heartHandshake messageCircle messagesSquare messageSquare newspaper bell calendarCheck calendarClock timer flag goal certificate chart badge'.split())
STATUS = set('wifiOff cloudOff cloudDownload downloadCloud cloudCheck checkCircle2 alertCircle alertTriangle triangleAlert circleAlert info lock unlock shield shieldPlus shieldMinus imageOff'.split())
UI_FAST = set('x check chevronDown chevronUp chevronLeft chevronRight chevronsLeft arrowLeft arrowRight arrowDown arrowUpRight arrowLeftRight moreVertical moreHorizontal plus search searchX trash2 copy edit_outlined close arrow_back arrow_back_ios_new_rounded'.split())

def category(name):
    if name in PREMIUM: return '01_reward_and_feedback'
    if name in LEARNING: return '02_learning_and_content'
    if name in WORLD: return '03_adventure_and_marketplace'
    if name in ENGAGEMENT: return '04_social_and_community'
    if name in STATUS: return '05_status_and_offline'
    return '06_core_navigation_and_controls'

def treatment(name):
    if name in PREMIUM: return 'premium_image_master_plus_compact_state'
    if name in LEARNING or name in WORLD: return 'feature_illustration_plus_vector_control'
    if name in ENGAGEMENT: return 'feature_illustration_if_feature_card_else_vector'
    if name in STATUS: return 'vector_icon_plus_selected_illustrated_empty_states'
    return 'consistent_themeable_vector_icon'

occurrences=[]
emoji_rows=[]
emoji_re=re.compile(r'[\u2600-\u27BF\U0001F000-\U0001FAFF]')
for path in sorted(SOURCE.rglob('*.dart')):
    rel=path.relative_to(ROOT).as_posix()
    for line_no,line in enumerate(path.read_text(encoding='utf-8',errors='replace').splitlines(),1):
        for match in ICON.finditer(line):
            library, name = match.groups()
            occurrences.append({'library':library,'name':name,'source':rel,'line':line_no,'group':category(name),'treatment':treatment(name)})
        if emoji_re.search(line) and not line.lstrip().startswith('//'):
            emoji_rows.append({'source':rel,'line':line_no,'snippet':line.strip()[:170]})

with (OUT/'icon_occurrences.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=['library','name','source','line','group','treatment']);w.writeheader();w.writerows(occurrences)
with (OUT/'emoji_candidates.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=['source','line','snippet']);w.writeheader();w.writerows(emoji_rows)

groups=defaultdict(list)
for row in occurrences: groups[(row['library'],row['name'])].append(row)
registry=[]
for (library,name),entries in sorted(groups.items()):
    places=sorted(set(x['source'] for x in entries))
    registry.append({'library':library,'name':name,'references':len(entries),'file_count':len(places),'group':category(name),'treatment':treatment(name),'example_source':places[0], 'all_sources':' | '.join(places)})
with (OUT/'icon_registry.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=['library','name','references','file_count','group','treatment','example_source','all_sources']);w.writeheader();w.writerows(registry)

assets=[]
for p in sorted((ROOT/'assets').rglob('*')):
    if p.is_file() and p.suffix.lower() in {'.png','.svg','.webp','.jpg','.jpeg'}:
        assets.append({'path':p.relative_to(ROOT).as_posix(),'kind':p.suffix[1:],'size_bytes':p.stat().st_size})
with (OUT/'existing_visual_assets.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=['path','kind','size_bytes']);w.writeheader();w.writerows(assets)

print('Flutter source files:',len(list(SOURCE.rglob('*.dart'))))
for library in ('LucideIcons','Icons','CupertinoIcons','FontAwesomeIcons'):
    named=[k for k in groups if k[0]==library]
    print(library, 'distinct',len(named),'references',sum(len(groups[k]) for k in named))
print('Emoji-source candidate lines:',len(emoji_rows))
print('Existing image assets:',len(assets))
for group,count in sorted(Counter(r['group'] for r in registry).items()): print(group,count)
print('Wrote CSVs to',OUT)
