# Erydu Shared 3D Artwork — Canonical Architecture
**Version:** v58114a5a06ae (2026-10-12)
**Status:** Flutter locally bundled and tested; React deployed and HTTPS-verified.

## One master source
Canonical source on Erydu API host:
`/path/to/local/workspace/apps/erydu-api/assets/visual-library/master/`
It contains 65 named Microsoft Fluent Emoji 3D PNGs, 290 chat emoji PNGs,
the source manifest and MIT license notice. Assets are not served to UI
as PNG; the source exists only for regeneration and attribution.

The master exporter is:
`/path/to/local/workspace/apps/erydu-api/assets/visual-library/export_assets.py`.
It produces immutable, content-hash-named archives for Flutter and React.
Run `bash /path/to/local/workspace/apps/erydu-api/assets/visual-library/sync_consumers.sh`
to export and stage both targets. It publishes a Flutter tarball
and a public JSON catalog, but never restarts the API or deploys React code.

## Assets generated from identical master PNGs
- **65 core semantic icons:** WebP 48 / 96 / 144 px (1x/2x/3x).
- **13 hero symbols:** additional WebP 160 / 256 px (1x/2x).
- **290 emoji sprites:** WebP 48 / 96 / 144 px (1x/2x/3x).
- Default fallback: original Lucide icon or Unicode emoji if unsupported.
- Art export archive is ~1.9 MB compressed per platform (both variants).
- No app startup network calls, API tokens, or CDN dependency for core UI.
- No old 12 MB PNG collection inside the Flutter or React build.

## Flutter
App: `/path/to/local/workspace/Projects/daybook_app`.
Artifacts: `assets/icons/erydu3d/`, plus `2.0x`, `3.0x`,
`hero` and `emoji` directories.
`pubspec.yaml` declares only base directories.
`EryduArt`, `EryduEmoji`, `EryduSymbol` use local
`Image.asset`, and Flutter picks density variants automatically.
`EryduEmoji` keeps actual Unicode stored in all messages.
For a new master release, run:
`bash scripts/sync_erydu_visuals.sh vNEWVERSION`
followed by `flutter analyze` and `flutter test --no-pub`.
A new Flutter binary is required when bundled core icon art changes.
Existing PNG master previously on Mac is archived at
`/path/to/local/workspace/erydu-visuals-backups/pre-hybrid-3d-png-2026-10-12.tar.gz`.

## React
Web repo: `/path/to/local/workspace/web-deploy`.
`src/components/ui/EryduArt.jsx` imports the generated version manifest
from `src/visuals/eryduVisualManifest.json` and resolves imagery to
`public/erydu3d/bundled/{version}/...`.
No API fetch and no localStorage dependency for core visual components.
The content-hashed version directory enables durable immutable caching.
After staging new assets, rebuild with `GOMAXPROCS=1 npm run build`.
Then use the safe additive release:
`bash scripts/deploy_erydu_react_safe.sh`
(after updating its expected version for new releases).
It backs up the old index, copies static assets without deleting old
hashed chunks, then atomically switches index.html.

## API/CDN responsibility
Course illustrations, promotional art, user images, uploaded lesson media
and other genuinely dynamic content remain remotely hosted.
The **optional** versioned metadata catalog is at
`https://erydu.com/erydu3d/catalog.json` (public HTTP 200).
Image binaries belong on optimized static hosting, not embedded in API JSON.
Previously attempted `/api/visual-assets` returned 401: it is not used
and was removed from backend routes; core UI doesn't rely on it.

## Essential exclusion
Do not change existing sidebar, bottom navigation or app-bar search and
notification icons. Never blanket-replace Lucide icons. Any custom Erydu
3D identity artwork should enter the master (with original editable sources
and commercial-use rights) and use the same export pipeline.
Do not copy artwork from Pinterest.

## License and provenance
Microsoft Fluent Emoji, MIT (see the literal upstream LICENSE kept under
each bundle and in the canonical master). Keep the copyright/license
notice in both shipped app distributions and product legal credits.
The master currently stores licensed PNG renders, not original Blender
source files. Native 3D designs can be added later.

## Release verification
Flutter: 73 tests passed, 11 skipped; static analysis clean in the icon
changes. No real-device visual inspection performed.
React: minified Vite build passed with GOMAXPROCS=1 on limited hosting;
live /, JS, CSS, icons, heroes, emoji all HTTP 200.
Older hashed JS and earlier icon URLs are deliberately preserved to keep
older browser sessions working.
