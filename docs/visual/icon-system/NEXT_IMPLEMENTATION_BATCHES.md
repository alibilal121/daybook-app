# Erydu 3D Visual Migration — Remaining Work, Locked Scope, Release Order

Audited 2026-10-12 from the current Mac Flutter and production-server React checkouts.

## Mandatory exclusions

**Do not change** icons in the sidebar, bottom navigation, or the app-bar search and notification controls. Never blanket-replace named icon imports: one icon may be decorative in a card and functional in a navigation control. Preserve Erydu branding, course images and actual learning diagrams, user-uploaded photos/media, and the meaning and Unicode payload of chat messages/reactions. Do not change hearts, streak, payment, or offline logic during art integration. Do not reset existing dirty git worktrees.

## Existing implementation

Flutter has locally bundled Fluent Emoji 3D art, new shared EryduArt/EryduEmoji rendering widgets, hearts and gamification visuals, a chat picker/reaction conversion, and prior passing tests. React has a matching asset pack and changed source but the revised React UI **is not deployed**; previous Vite build on the hosting account ran into process limits. The static image pack alone is accessible via erydu.com/erydu3d. Keep the Unicode/native-emoji fallback for unsupported glyphs.

## Production style

A coordinated modern 3D system, **not miscellaneous emoji images**. Use Fluent Emoji 3D for chat and a limited number of common symbols. Create or license **higher-fidelity original glossy/jelly 3D illustrations** for Erydu's distinctive rewards, character/mascot moments, book/course identity and major empty-state hero imagery. Visual direction: gentle inflated geometry, rounded silhouette, restrained plastic/glass material, upper-left key light, consistent perspective and shadows, transparent background; recognizable at 24px and delightful at 96–180px. Do not use copyrighted Pinterest images as source assets. Review every third-party license for commercial use, attribution and redistribution constraints before copying artwork.

Assets should have:
- master/source artwork plus rights/prompt record;
- optimized 48/96/192/384px variants where useful (do not ship 1024px masters for tiny chips);
- common semantic names and equivalent imagery in React and Flutter;
- fallback to existing icon/native emoji if not available;
- accessible labels and sufficient contrast in dark/light/RTL.

## Implementation batches — check off only after both app variants are reviewed

### P0 — Finish and validate existing first batch

- [ ] Review current full/empty/broken hearts in the lesson HUD and out-of-hearts page across 5, 10 and max-admin hearts counts.
- [ ] Review the new gem, XP star, flame, trophy and emoji art together; approve the one consistent glossy look.
- [ ] Verify chat picker, quick reactions and saved reactions keep identical Unicode on both platforms; verify unsupported emoji fallback.
- [ ] Replace generic art with higher-quality Erydu-owned images where needed, not simply an assortment of different 3D styles.
- [ ] React: successful build in a resource-capable environment **before** deploying the React UI.

### P1 — Rewards, quests, leagues (highest visibility)

- [ ] Flutter: `lib/screens/gamification/quest_board_screen.dart`, `match_madness_screen.dart`, `wager_screen.dart`, `match_leaderboard_screen.dart`; `lib/widgets/gamification/streak_wager_card.dart`, `streak_repair_card.dart`, `streak_repair_banner.dart`; finish any remaining decorative elements in `gem_store_screen.dart`, `league_screen.dart`.
- [ ] React: `src/pages/gamification/Leaderboard.jsx`, `Quests.jsx`, `Shop.jsx`, `src/pages/learning/Achievements.jsx`; `src/components/gamification/StreakWagerCard.jsx`, `StreakRepairBanner.jsx`.
- [ ] Product artwork: trophy, rank medals, streak repairs/freezes, gems, crowns, reward chests, quest badges, legendary win, streak milestone (separate hero and mini formats).
- [ ] All balances, streak data, purchases, taps and reward semantics must remain server-derived and unchanged.

### P2 — Lessons, courses and educational feature art

- [ ] Flutter: `lib/screens/learning/course_detail_screen.dart`, `units_screen.dart`, `guidebook_screen.dart`, `vocabulary_screen.dart`, `learn_path_screen.dart`, `progress_screen.dart`, `achievements_screen.dart`, `speaking_review_screen.dart`; `lib/widgets/learning/lesson_path.dart` and unit/lesson widgets.
- [ ] Flutter school: `lib/features/school/screens/school_home_screen.dart`, `subject_home_screen.dart`, `lesson_screen.dart`, `lesson_reward_screen.dart` and decorative game HUD elements.
- [ ] React: `src/pages/learning/CourseDetail.jsx`, `src/pages/learning/Courses.jsx`, `src/pages/school/Lesson.jsx` and `src/components/lesson-renderer/` feature states/headers, without replacing educational figures.
- [ ] Product art: 3D course book, Guidebook, story, listening, microphone/speaking, vocabulary, unit finish, locked unit, retry, correct/incorrect feedback, downloading/offline.
- [ ] Every course cover/teacher-uploaded lesson graphic is content, **not** a replaceable icon.

### P3 — Chat, social and practice

- [ ] Flutter: `lib/screens/chat/chat_list_screen.dart`, `chat_thread_screen.dart`, `starred_messages_screen.dart`, `lib/widgets/chat/message_bubble.dart` (remaining inline user-message emojis); `lib/screens/social/` and `lib/screens/profile/` profile decorations.
- [ ] React: `src/pages/chat/ChatList.jsx`, `ChatThread.jsx`, `StarredMessages.jsx`; `src/pages/social/Friends.jsx`, `SocialHome.jsx`, `src/pages/profile/Profile.jsx`, `UserProfile.jsx`.
- [ ] Practice screens: roleplay, radio/audio, speaking/listening, Match Madness and other quest result tiles.
- [ ] Do not change search/navigation input icons in protected bars, even if they appear in chat screens.
- [ ] Keep chat Unicode strings and message accessibility; decorate only the presentation when practical (never modify arbitrary user text).

### P4 — Adventure, marketplace and library

- [ ] Flutter: `lib/features/adventure/screens/adventure_home_screen.dart`, `adventure_shelf_screen.dart`, `book_map_screen.dart`, `inventory_screen.dart`, `quests_screen.dart`; `lib/screens/marketplace/` decorative/empty-state icons.
- [ ] React: `src/pages/adventure/AdventureWorld.jsx`, `GateChallenge.jsx`, `BookMap.jsx`, `QuestLog.jsx`, `Inventory.jsx`, `AvatarCustomize.jsx`; `src/pages/library/Library.jsx`, `BookPage.jsx`, `BookReader.jsx`.
- [ ] Product art: maps/compass, collectible items, backpack, chests, gems, world gates, special books, reading/listening/library empty states.
- [ ] Never replace actual 3D game objects or educational artwork blindly. Evaluate performance and art direction per asset.

### P5 — Dashboards, onboarding, other empty states

- [ ] Flutter: `lib/screens/dashboard/today_tab.dart`, `today_extras.dart`, `ledger_tab.dart`, `work_tab.dart`, decorative portions of `dashboard_screen.dart`, onboarding daily-goal illustrations and no-data states.
- [ ] React: decorative portions of `src/components/dashboard/TodayTab.jsx`, `LedgerTab.jsx`, `WorkTab.jsx`; `src/pages/onboarding/Setup.jsx`; offline/permission/locked/error/success empty states.
- [ ] **Strict exclusion**: keep sidebar, bottom navigation, app-bar search and app-bar notification icons as currently designed (including in a dashboard component).
- [ ] Avoid image-based replacements for important accessibility/action icons when a small vector would be clearer; review with actual 24px screenshots.

## Comprehensive source audit references

Flutter: `docs/visual/icon-system/REMAINING_VISUALS_FLUTTER.md` and `remaining_visual_candidates_flutter.csv`.

React: `docs/visual/REMAINING_VISUALS_REACT.md` and `remaining_visual_candidates_react.csv`.

The CSVs report candidate lines, source locations and partial integration; they are **not** proof that each line is a replaceable decorative icon. Actual source and screen inspection is mandatory.

## QA and deployment gates

1. Responsive screenshots: 320–430px phones, tablets, React desktop; dark/light, Arabic RTL and English; text scaling and accessibility.
2. Hearts max 5/10/20/99 and refill modes; verify no heart-row overflow, stale countdown or unintended economy change.
3. Chat selection, reactions, message content and fallback emoji functional tests.
4. Flutter `dart format`, scoped `flutter analyze`, `flutter test --no-pub`, plus device smoke.
5. React parse/build, asset size and route checks; don't build on the constrained production server if limits persist. No React release until complete build passes.
6. Save screenshots and asset manifest, attribute licensed art, and mark each screen completed only after QA.
7. Preserve pre-existing uncommitted work; commits and deployments require a reviewed diff.

**Note:** This is the current-next-work checklist. No new React or Flutter application code was modified while producing this report.
