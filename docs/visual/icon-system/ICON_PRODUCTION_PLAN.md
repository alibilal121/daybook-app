# Erydu Flutter — Complete Icon Audit and Asset Production Plan

**Date:** 2026-10-12  
**Working repository:** `/path/to/local/workspace/Projects/daybook_app`
**Status:** First 3D asset and screen-integration batch underway; see IMPLEMENTATION_STATUS.md. Most remaining screens are pending.  
**Rule:** Preserve sidebar, bottom navigation, app-bar notification/search icons, current branding, product logic, student content, lesson progression, purchases, and offline workflows.

## 1. Verified current inventory

Code scan: **414 Dart source files** under `lib/`.

| Source | Distinct static icon names | References | Notes |
|---|---:|---:|---|
| `LucideIcons.*` | 193 | 922 | `lucide_icons_flutter` |
| `Icons.*` | 41 | 51 | Flutter Material icons |
| **Total named icon/library pairs** | **234** | **973** | This is not the number of artwork files to generate |
| Existing raster/vector assets | 14 files | — | 8 SVG and 6 PNG; includes branding and lesson feedback |
| Emoji-bearing source lines | 284 candidate lines | — | Some are chat emoji-picker data, not app artwork |

No explicit `CupertinoIcons.*` or `FontAwesomeIcons.*` references were found in the Dart scan. Dynamic icons, network-based artwork, loaded metadata, WebView content, and runtime-generated content require an additional visual QA pass. The existing images are not necessarily unused merely because their names aren't literal in Dart code.

**Machine-readable exhaustive inventory:**
- `icon_registry.csv` — every distinct library/name pair, number of references, source files, proposed visual treatment; covers **all 234**.
- `icon_occurrences.csv` — **all 973 occurrences**, including file and line to support safe migrations.
- `emoji_candidates.csv` — candidate emoji display lines for manual triage; do not replace user-authored emojis or flags.
- `existing_visual_assets.csv` — all 14 current SVG/PNG files.
- `build_inventory.py` — rerun after each integration batch to detect new references.

## 2. Design direction — one Erydu family, two rendering levels

**Artistic foundation:** the recently requested luminous, rounded, glossy 3D heart family. Premium icons should feel playful, friendly, high-value and polished; their silhouettes must be legible at actual device sizes. Do not copy proprietary Duolingo images or brand artwork.

**A — Premium 3D icon illustrations:** hearts, coins/gems, XP, streaks, trophies, game rewards, achievements, empty/error hero illustrations, featured learning worlds. Use consistent perspective, light from upper-left, soft ambient shadow, rounded forms, gentle saturation, material polish, subtle white highlights, transparent background and a recognizable silhouette. Avoid text in the artwork.

**B — Small utility control icons outside the excluded navigation areas:** back/close in dialogs, edit, accessibility, media controls, status, privacy. Sidebar/bottom-bar/app-bar notification/search icons must remain unchanged. Use one coherent stroke language and corner radii, optical alignment and appropriate semantic contrast. Export compact SVG assets (or a coordinated vector icon set), not detailed 1024px paintings at 16px. This still covers every icon from the inventory without sacrificing accessibility or performance.

**State discipline:** provide a consistent filled/outline/disabled/pressed vocabulary as necessary. Never signal correctness or remaining hearts exclusively through color.

## 3. Complete production batches

Each of the **234 library/name entries** is assigned a batch in `icon_registry.csv`. The values below represent distinct *source references*, not the final number of reusable rendered assets; aliases with matching meanings can share artwork.

| Batch | Named entries | Scope and visual deliverables | Priority |
|---|---:|---|---|
| **01 — Rewards & feedback** | **19** | Hearts (full, empty, cracked, repaired, infinite), XP star, streak flame, gem, trophy, crown, medal, achievements, combo lightning, snowflake/freeze, goal target, celebration | First |
| **02 — Learning & content** | **21** | Course/book, Guidebook, story, microphone, listening/ear, speaking, recording/radio, languages, graduation, learning tips and lesson completion | Second |
| **03 — Adventure & marketplace** | **16** | Adventure map, compass, backpack, swords, inventory, item/reward chest concepts, shop/market, collectible items and mini-game entry illustrations | Third |
| **04 — Social & community** | **12** | Community hub, friend goals, team, communication, inbox/news, streak sharing and engagement feature tiles | Fourth |
| **05 — Status & offline** | **17** | Downloaded/offline/online/locked states, server unavailable, media unavailable, warning, permissions and appropriate empty-state illustration | Fifth |
| **06 — Remaining controls (excluding locked navigation)** | **149** | Review non-navigation icons screen by screen and apply compact 3D/illustrated replacements wherever legible. Sidebar, bottom bar and app-bar notifications/search stay unchanged | Sixth (can parallelize) |
| **Total** | **234** | Coverage tracked to every occurrence in the inventory | |

Notes: These initial groups are pragmatic production categories, not final semantic categories. Before generation, normalize aliases such as `check`, `checkCircle`, `check_circle_rounded`; preserve distinct appearances only where a screen's meaning requires it. Do not generate one image per use-site.

## 4. First high-impact icon pack — detailed brief

Create original art for these families **before any wider batch**:

| Family | Files / states to design | Usage locations |
|---|---|---|
| **Hearts** | `heart_full`, `heart_empty`, `heart_lost`, `heart_broken_hero`, `heart_refilled`, `heart_infinite` | `widgets/lesson/lesson_header.dart`, `widgets/lesson/out_of_hearts_screen.dart`, `widgets/gamification/gamification_bar.dart`, `screens/gamification/gem_store_screen.dart`, learning path / HUD |
| **Streak** | `streak_flame`, `streak_milestone`, `streak_freeze` | gamification bar, `widgets/gamification/streak_repair_banner.dart`, `streak_wager_card.dart`, streak badges and calendars |
| **Rewards** | `xp_star`, `gem_blue`, `trophy`, `medal`, `crown`, `level_badge`, `combo_spark` | Result screen, XP badge, gamification bar, leagues, adventure rewards, progress and daily goals |
| **Learning** | `course_book`, `guidebook`, `story`, `listening`, `speaking`, `lesson_complete`, `answer_correct`, `answer_try_again` | Units/course path, learning exercises, story tiles, results |
| **App states** | `download_ready`, `download_failed`, `offline_mode`, `locked_course`, `empty_study` | Download screens, offline states and course list |

The out-of-hearts **hero** should use the sad/bandaged heart concept. The hearts **counter** uses clean, compact full/empty versions. Do not substitute a giant detailed illustration at 16-24 logical pixels. The full and empty states must share identical silhouettes and intrinsic bounds. The previous three generated heart designs in the conversation are concept references only; they have not been integrated into the Flutter asset catalog by this plan.

## 5. Production standards and export specification

1. **Source masters:** transparent-background PNG, 1024×1024 pixels for each premium illustration and each required variant. Keep editable source/prompt/source manifest **outside bundled Flutter assets** (`design/icon_masters/`).
2. **Bundled premium variants:** WebP or optimized PNG at 64/128/256/512 pixels as needed, with alpha. Use 1 image for a group of semantic aliases, not duplicates. Avoid upscaling low-resolution artwork.
3. **Functional UI:** SVG for small vector controls (source artwork retained), consistent grid 24×24 and stroke 1.8–2.2px, with a well-defined viewBox. Icon variants may include filled/outline but should not mix random icon families.
4. **Runtime locations:** `assets/icons/premium/`, `assets/icons/features/`, `assets/icons/ui/`, `assets/illustrations/states/`; add exact directories to `pubspec.yaml` as implemented, not prematurely.
5. **Tokens and semantics:** a typed mapping/wrapper e.g. `EryduIcon` with fallback to existing Lucide icon, accessible `semanticLabel`, size, color, theme variant and optional decorative exclusion. Use asset caching and do not invoke network image generation from the Flutter runtime.
6. **Visual reviews:** check 16, 20, 24, 32, 48, 96 logical pixels; contrast on light/dark themes; Arabic and English/RTL; 320px-narrow to tablet; accessibility text scaling; disabled states; reduced-motion friendly (static by default).
7. **Performance and storage:** enforce a per-asset size budget after export and check application bundle delta for each batch. No 1024×1024 PNG masters in the shipped Flutter bundle by default. Deduplicate shared icons.
8. **Licensing:** own original visual production and documented prompts. Do not copy proprietary character/icon art from another platform.

## 6. Safe Flutter integration strategy

- Introduce shared `EryduIcon`/image asset helper with transparent fallbacks and explicit full/empty/disabled states. Do not run bulk string replacement across 414 files.
- Replace the **out-of-hearts hero** and compact heart counters first. Verify the admin-controlled `hearts_max` UI supports 5, 10, 20 and 99 without overflow; animation is not required.
- Next replace gem/XP/flame/achievement tokens in the gamification bar, lesson result, inventory, and study HUD. Preserve live backend values and all taps/navigation.
- Next move featured learning/adventure/social icons to stylized illustrations on spacious tiles/cards; keep tight control and tab icons lightweight.
- Migrate the 149 remaining UI icons in small screen-level PRs, with Lucide/Material fallback until fully QA'd.
- **Do not change:** Erydu brand logos, sidebar/bottom-bar/app-bar notification/search icons, user photos, language flags, actual teaching diagrams, remote lesson content, accessibility semantics, payments, hearts logic, XP math, offline sync, or streak logic. Chat emoji picker and reactions ARE part of the 3D migration, while transmitted Unicode remains unchanged.

## 7. Review gates (must pass after each batch)

- Every registered asset opens correctly on actual iOS and Android builds; no missing placeholders.
- Screenshots are compared before and after for key paths: dashboard, course units, lesson progress, out-of-hearts, matching, result, downloads, quests, badges, adventure and social.
- No layout overflow at the admin's current 10-heart cap; maximum cap tested separately.
- Nothing breaks light/dark, RTL, accessibility, touch targets, offline startup or slow devices.
- Run `dart format`, scoped `flutter analyze`, `flutter test --no-pub`, and a target-device smoke test (simulator/device test **required** before completion claim).
- On every batch, update `icon_registry.csv` with assets actually completed and screens integrated. Re-run `build_inventory.py` for source mapping (script rebuilds registry, so store integration status in an independent future `asset_manifest.json`).

## 8. Release cadence and order

**Phase A — style approval:** produce full/empty/broken heart and XP star/gem/flame sample sheet; compare at 24/48/96 logical px on light/dark. Confirm one coherent look.

**Phase B — core assets:** complete Batch 01; add and test real heart/gamification assets; then Batch 02 learning icons.

**Phase C — worlds:** Batch 03 adventure, Batch 04 social, Batch 05 status/offline.

**Phase D — system consistency:** Review Batch 06 excluding sidebar/bottom bar/app-bar notification/search icons. Update only eligible decorative/control artwork, screen-by-screen; remove redundant icon imports after QA.

**Phase E — finish:** run the entire app visual QA, iOS/Android release performance check, and check each registry entry against the final asset manifest. Commit and deploy only after review.

### Approval checkpoint

This task creates **the complete inventory and the implementation plan**, not hundreds of unreviewed images. The first implementation step should be generating and agreeing on a 6-icon sample pack: full heart, empty heart, broken-heart hero, gem, streak flame and XP star. After approval, generate the other batches using the same locked style.
