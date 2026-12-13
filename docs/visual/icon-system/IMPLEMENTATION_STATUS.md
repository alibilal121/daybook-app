# Erydu 3D artwork rollout — 2026-10-12

## User-approved scope
Replace non-navigation app-owned product/decorative iconography with high-quality 3D imagery in React and Flutter. Use premium 3D chat emoji artwork but retain Unicode message/reaction payloads. Exclude sidebar, bottom navigation, and app-bar notification/search icons. Preserve product logic, user-uploaded photos, teaching diagrams, logos, backend reward logic and existing unrelated changes.

## Finished: assets
- Bundled 65 reusable Microsoft Fluent Emoji 3D icons, plus 290 chat emoji sprites in Flutter and React; MIT license and source provenance included.
- Included graceful native emoji fallback for missing upstream sprites.
- React static artwork deployed to /path/to/local/workspace/public_html/erydu3d/ and tested via public HTTP 200.

## Finished: Flutter source
- Introduced lib/widgets/brand/erydu_3d_art.dart and asset registration.
- Out-of-hearts image and 10-heart row, lesson header, gamification strip, XP/streak/combo badges, results, streak calendar, gem store, league art.
- Chat picker, quick reactions, displayed reactions upgraded to 3D while retaining Unicode payload.
- Flutter analyzer clean across 33 modified source/test files; full suite 72 passed, 11 skipped (5 artwork-specific tests passed).

## Finished: React source (NOT LIVE until built/deployed)
- Introduced src/components/ui/EryduArt.jsx.
- Upgraded out-of-hearts hero, empty-heart row, lesson header, learning home and courses reward strip, chat emoji picker/reactions, quests and shop.
- Modified JSX files parsed successfully with Babel.
- React Vite production build exhausted shared hosting process resources and was stopped; DO NOT deploy an unverified compiled bundle.

## Still pending
- Full visual migration across remaining adventure, school, marketplace, social, progress and empty-state screens from the original 234-entry registry.
- Broader chat inline emoji rendering in plain-text message bodies (picker and reactions are already updated).
- User review of glossy 3D art direction and replacement of any third-party 3D sprites with custom Erydu artwork as desired.
- iOS/Android actual-device smoke test; browser screenshots light/dark, narrow widths, Arabic RTL; performance review.
- React production build in an appropriate build environment, then controlled deploy.

## Safeguards
- Do not replace excluded sidebar, bottom bar, or app-bar search/notification icons.
- Do not remove other pending Git changes. No blanket reset/checkout.
- Bundled icons have no production runtime dependency on jsDelivr or GitHub.
- MIT license text is included with the bundled artwork.

## Additional Flutter icon migration — 2026-10-12 (confirmed)
- Extended local asset pack to 65 named 256px 3D icons plus 290 native-fallback chat emoji sprites. No runtime CDN.
- Added opt-in EryduSymbol for semantic icons, with vector fallback; protected navigation widgets are not opted in.
- 56 directly targeted rendering sites across three audited batches, plus redesigned HeartsDisplay with 10-heart wrapping and compact 99-heart summary.
- Shared DbEmptyState and DbListRow, lesson path/nodes and profile stat widgets now display 3D semantic art wherever appropriate.
- Also updated quest dashboard, Guidebook, lesson reward, school subject cards, streak wager/repair, onboarding goals, achievements, leaderboard, inventory/gates, social stats and speaking cards.
- Mac project files: migrate_decorative_batch2.py, batch3.py, batch4.py, CURRENT_FLUTTER_VISUAL_ROLLOUT.json; visual preview 3D_ASSET_GALLERY.html.
- Checks: scoped flutter analyze (33 items) no issues; all Flutter tests 72 passed and 11 skipped; new visual/widget asset tests included.
- **Still pending:** full visual review on actual iPhone/Android devices, specialty art for Erydu-owned characters and any remaining decorative widgets. React source/deploy is unchanged by this Flutter-only pass.

## Current authoritative release — hybrid bundled + dynamic (2026-10-12)
The earlier NOTES about React NOT LIVE, large PNG bundles and remote-only Flutter images are historical and superseded.
- Master assets live at `~/apps/erydu-api/assets/visual-library/master/`; one exporter builds both platform bundles.
- Flutter source uses locally bundled 65 semantic WebP icons and 290 chat emoji WebP sprites with 1x/2x/3x variants, no network for UI art.
- Flutter full tests: 73 passed / 11 skipped.
- React local WebP bundle (same version v58114a5a06ae) built with Vite (minified) and DEPLOYED to erydu.com.
- Live HTML/JavaScript/CSS/3D WebP files verified HTTP 200.
- Static backend catalog stays optional for dynamic art; old API-only /api/visual-assets route retired.
- Full details: SHARED_ASSET_ARCHITECTURE.md.
