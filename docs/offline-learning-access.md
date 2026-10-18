# Offline school and language access

## Confirmed causes

1. SchoolProvider fetched `/school/me/curriculum` live before opening the catalog. No saved curriculum was read on failure, and the error branch hid the only school-downloads link.
2. CourseDetailScreen used direct course/unit requests before its repository fallback. The fallback itself started more network reads. Progress and enrollment hydration could add further timeouts before a downloaded path appeared.
3. Both download libraries offered status/delete/retry but no action to open a saved lesson. School download grouping also waited for curriculum/tree requests before showing local rows.
4. School website routes tried the online React player before the native player. The native player waited for an ancillary saved-answer request; cached lessons still attempted the live lesson endpoint even when offline.
5. School downloads scanned only block properties for whole absolute media URLs. Embedded HTML/CSS, relative media references and legacy question payloads were not fully included. Native image games always used network image loaders. Generated HTTPS-origin WebView documents could not reliably read downloaded file URLs.
6. An old connectivity probe could finish successfully after an interface-disconnect event and restore a stale online flag.

## Resulting behavior

- Account-scoped curriculum/answer/navigation snapshots plus the existing SQLite indexes make school and language navigation available offline. Download links stay accessible while a catalog loads or fails.
- Known-offline cached reads do not start live requests. Missing caches can still try the API because reachability can be stale. HTTP denials and invalid responses do not silently become cached successes.
- Download rows open saved content directly; school rows retain the downloaded language. Native school playback is selected immediately for offline website routes. Queued answers overlay the last saved answer snapshot.
- School packs retain legacy questions and scan nested fields/HTML/CSS media. Image games accept local raster/SVG files. File-backed lesson documents grant WebView access to downloaded media. Filename hashes are stable, empty media downloads are rejected, and missing files are not labelled complete.
- School queued downloads pause while disconnected. Existing subscription leases remain required, with an explicit reconnect/renewal message when expired.

## Scope and limits

No app uninstall, data clearing, server change or new dependency is required. Previously saved text/block packs remain readable. Assets or old questions omitted by an earlier download cannot be manufactured offline; affected packs need to be downloaded again while connected. Externally hosted videos such as YouTube, online exams and content outside the explicit lesson download packs still require internet.

Verification includes SQLite-backed cold-restart tests with a live request that never completes, saved/queued answers, account isolation, expired leases, denial handling, direct download navigation, local raster/SVG rendering, media scanning/packing and stale connectivity probes. Device-only WebView file access is built for iOS but still needs a physical-device airplane-mode check when the owner's iPhone reconnects.

Mac verification: 658 tests passed, 11 existing tests skipped. Signed debug iOS build succeeded. Analysis has no errors/warnings; only the 28 preexisting school-lesson informational lints remain.

## Physical-device follow-up: local document shimmer

Read-only inspection of the affected iPhone found three complete Arabic literature packs and a current offline access lease. The remaining loading defect was in the native document navigation guard: `uri.replace(fragment: '')` retains an empty fragment marker, making the initial file URL compare unequal to the saved document URL. WebView prevented navigation before either page-finished or ready callbacks, leaving the shimmer visible indefinitely.

The guard now compares local file identity and permits anchors while blocking other files. A stalled document reaches a retry state after a bounded deadline. Downloaded mathematics documents use the same local file loader/guard. The native shell embeds the already bundled Rubik font instead of requesting Google Fonts.

Three WebView platform widget tests exercise initial file navigation, shimmer dismissal, same-file anchors, rejection of unrelated files, a stalled document and downloaded mathematics. Restoring the old guard makes the initial-navigation regression fail with NavigationDecision.prevent; the corrected rule passes. Full Mac suite: 661 passed, 11 existing skipped. No downloaded data was cleared or rewritten during diagnosis.
