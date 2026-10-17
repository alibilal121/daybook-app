# Erydu remaining 3D visuals — Flutter source audit

**Audited:** 2026-10-12. **Status:** candidate inventory, not proof every icon is decorative.
**Protected:** sidebar, bottom bar, app-bar notification/search controls and their existing styling.
**Completed earlier:** first batch for hearts, rewards, chat picker and chat reactions; files marked *partial* can still have unconverted icons.
**Data protection:** never replace lesson diagrams, user media, course cover images, logo/branding or user-supplied emoji content.

## Candidate summary

- Dart/JSX files reviewed: 415
- Screen/widget files with candidate lines: 162
- Candidate source lines (not individual icon assets): 512
- Files with existing Erydu 3D usage AND more candidates: 8
- Protected navigation-related source files flagged: 1

## File-by-file review checklist

Legend: *partial* = already has some 3D art. *protected* = do not touch navigation icons; inspect only unrelated decorative areas.

### 01-rewards-gamification

- [ ] `lib/screens/gamification/gem_store_screen.dart` — 6 candidate lines [partial]; e.g. 81: wifiOff; 109: gem; 125: emoji; 136: emoji; 148: emoji; 220: gem
- [ ] `lib/screens/gamification/quest_board_screen.dart` — 6 candidate lines; e.g. 78: gem; 79: flame; 80: star; 81: snowflake; 101: target; 203: checkCircle
- [ ] `lib/widgets/gamification/streak_wager_card.dart` — 6 candidate lines; e.g. 89: flame; 100: emoji; 112: emoji; 137: checkCircle; 201: gem; 227: emoji
- [ ] `lib/screens/gamification/league_screen.dart` — 3 candidate lines [partial]; e.g. 74: wifiOff; 223: emoji; 293: emoji
- [ ] `lib/screens/gamification/match_madness_screen.dart` — 3 candidate lines; e.g. 208: bookOpenText; 347: emoji; 490: checkCircle
- [ ] `lib/widgets/gamification/streak_repair_card.dart` — 2 candidate lines; e.g. 58: snowflake; 75: snowflake
- [ ] `lib/models/achievement.dart` — 1 candidate lines; e.g. 18: emoji
- [ ] `lib/models/gamification.dart` — 1 candidate lines; e.g. 83: emoji
- [ ] `lib/screens/gamification/match_leaderboard_screen.dart` — 1 candidate lines; e.g. 49: trophy
- [ ] `lib/screens/gamification/wager_screen.dart` — 1 candidate lines; e.g. 146: flame
- [ ] `lib/screens/learning/achievements_screen.dart` — 1 candidate lines; e.g. 52: trophy
- [ ] `lib/screens/learning/leaderboard_screen.dart` — 1 candidate lines; e.g. 72: trophy
- [ ] `lib/widgets/gamification/combo_badge.dart` — 1 candidate lines [partial]; e.g. 75: emoji
- [ ] `lib/widgets/gamification/level_up_overlay.dart` — 1 candidate lines; e.g. 75: emoji
- [ ] `lib/widgets/gamification/streak_repair_banner.dart` — 1 candidate lines; e.g. 105: gem
- [ ] `lib/widgets/profile/streak_calendar.dart` — 1 candidate lines [partial]; e.g. 28: emoji

### 02-learning-school

- [ ] `lib/features/school/screens/subject_home_screen.dart` — 7 candidate lines; e.g. 184: cloudDownload; 218: bookOpen; 596: bookOpen; 664: cloudDownload; 787: sparkles; 876: cloudOff; 905: cloudDownload
- [ ] `lib/widgets/learning/lesson_path.dart` — 7 candidate lines; e.g. 124: lock; 202: bookOpen; 286: bookOpen; 381: lock; 384: bookOpen; 449: crown; 450: star
- [ ] `lib/features/school/screens/lesson_reward_screen.dart` — 6 candidate lines; e.g. 124: trophy; 205: zap; 244: gem; 356: mapPin; 438: trophy; 481: compass
- [ ] `lib/features/school/screens/lesson_screen.dart` — 6 candidate lines; e.g. 284: cloudOff; 426: checkCircle; 508: partyPopper; 693: checkCircle; 768: cloudOff; 780: cloudDownload
- [ ] `lib/features/school/widgets/renderers/games/snake_knowledge_game.dart` — 5 candidate lines; e.g. 81: emoji; 87: emoji; 102: emoji; 131: emoji; 177: emoji
- [ ] `lib/screens/learning/lesson_screen.dart` — 5 candidate lines; e.g. 107: bookOpen; 192: target; 194: bookOpen; 197: graduationCap; 256: checkCircle
- [ ] `lib/screens/learning/speaking_list_screen.dart` — 5 candidate lines; e.g. 82: wifiOff; 89: mic; 197: mic; 205: star; 211: star
- [ ] `lib/screens/learning/speaking_review_screen.dart` — 5 candidate lines; e.g. 51: wifiOff; 58: mic; 86: mic; 115: star; 132: sparkles
- [ ] `lib/features/school/screens/school_home_screen.dart` — 4 candidate lines; e.g. 76: graduationCap; 91: star, bookOpen; 174: cloudDownload; 250: bookOpen
- [ ] `lib/features/school/widgets/renderers/games/answer_cannon_game.dart` — 4 candidate lines; e.g. 69: emoji; 75: emoji; 94: emoji; 112: emoji
- [ ] `lib/screens/learning/guidebook_screen.dart` — 4 candidate lines; e.g. 49: wifiOff; 119: messageCircle; 127: lightbulb; 136: bookOpen
- [ ] `lib/screens/learning/learn_path_screen.dart` — 4 candidate lines; e.g. 142: bookOpen; 223: flame; 229: zap; 235: heart
- [ ] `lib/screens/learning/radio_list_screen.dart` — 4 candidate lines; e.g. 72: wifiOff; 79: radio; 163: radio; 184: star
- [ ] `lib/screens/learning/radio_player_screen.dart` — 4 candidate lines; e.g. 148: wifiOff; 162: radio; 328: volume2; 396: checkCircle
- [ ] `lib/screens/learning/result_screen.dart` — 4 candidate lines [partial]; e.g. 133: emoji; 186: emoji; 196: emoji; 357: emoji
- [ ] `lib/screens/learning/side_quest_list_screen.dart` — 4 candidate lines; e.g. 71: wifiOff; 78: zap; 161: checkCircle; 189: star
- [ ] `lib/screens/learning/story_reader_screen.dart` — 4 candidate lines; e.g. 73: checkCircle; 230: lock; 242: wifiOff; 438: volume2
- [ ] `lib/screens/learning/vocabulary_screen.dart` — 4 candidate lines; e.g. 68: bookOpen; 112: wifiOff; 121: languages; 206: volume2
- [ ] `lib/widgets/learning/lesson_button.dart` — 4 candidate lines; e.g. 76: star; 86: award; 91: star; 96: star
- [ ] `lib/features/school/widgets/renderers/games/mystery_boxes_game.dart` — 3 candidate lines; e.g. 38: emoji; 44: emoji; 87: emoji
- [ ] `lib/features/school/widgets/renderers/games/odd_one_out_game.dart` — 3 candidate lines; e.g. 61: emoji; 69: emoji; 121: emoji
- [ ] `lib/features/school/widgets/renderers/games/speed_quiz_game.dart` — 3 candidate lines; e.g. 105: emoji; 112: emoji; 127: emoji
- [ ] `lib/features/school/widgets/renderers/games/unscramble_game.dart` — 3 candidate lines; e.g. 116: emoji; 123: emoji; 137: emoji
- [ ] `lib/features/school/widgets/renderers/multiple_choice_renderer.dart` — 3 candidate lines; e.g. 72: emoji; 73: emoji; 110: emoji
- [ ] `lib/features/school/widgets/renderers/step_solver_renderer.dart` — 3 candidate lines; e.g. 90: emoji; 91: emoji; 122: emoji
- [ ] `lib/screens/learning/mistakes_review_screen.dart` — 3 candidate lines; e.g. 99: wifiOff; 108: sparkles; 287: checkCircle
- [ ] `lib/screens/learning/progress_screen.dart` — 3 candidate lines; e.g. 65: bookOpen; 134: flame; 174: checkCircle, bookOpen
- [ ] `lib/screens/learning/speaking_prompt_screen.dart` — 3 candidate lines; e.g. 252: star; 344: mic; 406: volume2
- [ ] `lib/screens/learning/units_screen.dart` — 3 candidate lines; e.g. 128: bookOpen; 206: checkCircle; 207: lock, bookOpen
- [ ] `lib/screens/learning/vocab_review_screen.dart` — 3 candidate lines; e.g. 132: checkCircle; 182: volume2; 199: volume2
- [ ] `lib/features/school/screens/review_screen.dart` — 2 candidate lines; e.g. 214: cloudOff; 223: partyPopper
- [ ] `lib/features/school/widgets/renderers/games/categorize_game.dart` — 2 candidate lines; e.g. 98: emoji; 103: emoji
- [ ] `lib/features/school/widgets/renderers/games/crossword_game.dart` — 2 candidate lines; e.g. 75: emoji; 80: emoji
- [ ] `lib/features/school/widgets/renderers/games/hotspot_game.dart` — 2 candidate lines; e.g. 53: emoji; 58: emoji
- [ ] `lib/features/school/widgets/renderers/games/image_choice_game.dart` — 2 candidate lines; e.g. 39: emoji; 44: emoji
- [ ] `lib/features/school/widgets/renderers/games/label_diagram_game.dart` — 2 candidate lines; e.g. 67: emoji; 72: emoji
- [ ] `lib/features/school/widgets/renderers/games/listen_choose_game.dart` — 2 candidate lines; e.g. 62: emoji; 67: emoji
- [ ] `lib/features/school/widgets/renderers/games/memory_game.dart` — 2 candidate lines; e.g. 99: emoji; 104: emoji
- [ ] `lib/features/school/widgets/renderers/games/sentence_builder_game.dart` — 2 candidate lines; e.g. 98: emoji; 105: emoji
- [ ] `lib/features/school/widgets/renderers/games/sort_order_game.dart` — 2 candidate lines; e.g. 64: emoji; 69: emoji
- [ ] `lib/features/school/widgets/renderers/games/spin_wheel_game.dart` — 2 candidate lines; e.g. 87: emoji; 93: emoji
- [ ] `lib/features/school/widgets/renderers/games/word_guess_game.dart` — 2 candidate lines; e.g. 82: emoji; 89: emoji
- [ ] `lib/features/school/widgets/renderers/games/word_search_game.dart` — 2 candidate lines; e.g. 133: emoji; 138: emoji
- [ ] `lib/features/school/widgets/renderers/media/callout_block.dart` — 2 candidate lines; e.g. 121: lightbulb; 122: checkCircle
- [ ] `lib/screens/learning/exercise_screen.dart` — 2 candidate lines; e.g. 233: volume2; 1195: emoji
- [ ] `lib/screens/learning/exercises/listening.dart` — 2 candidate lines; e.g. 62: volume2; 115: checkCircle
- [ ] `lib/screens/learning/side_quest_screen.dart` — 2 candidate lines; e.g. 177: zap; 337: checkCircle
- [ ] `lib/screens/learning/stories_screen.dart` — 2 candidate lines; e.g. 60: wifiOff; 159: lock
- [ ] `lib/widgets/learning/unit_section.dart` — 2 candidate lines; e.g. 135: trophy; 220: bookOpen
- [ ] `lib/features/school/screens/assessment_history_screen.dart` — 1 candidate lines; e.g. 42: cloudOff
- [ ] `lib/features/school/screens/downloads_screen.dart` — 1 candidate lines; e.g. 192: cloudDownload
- [ ] `lib/features/school/screens/mastery_screen.dart` — 1 candidate lines; e.g. 62: cloudOff
- [ ] `lib/features/school/screens/mock_exam_list_screen.dart` — 1 candidate lines; e.g. 51: cloudOff
- [ ] `lib/features/school/screens/mock_exam_result_screen.dart` — 1 candidate lines; e.g. 38: partyPopper
- [ ] `lib/features/school/screens/study_level_sheet.dart` — 1 candidate lines; e.g. 103: cloudOff
- [ ] `lib/features/school/widgets/gamekit/game_kit.dart` — 1 candidate lines; e.g. 406: star, star
- [ ] `lib/features/school/widgets/lesson_layout/lesson_layout_view.dart` — 1 candidate lines; e.g. 352: cloudOff
- [ ] `lib/features/school/widgets/renderers/fill_blank_renderer.dart` — 1 candidate lines; e.g. 104: emoji
- [ ] `lib/features/school/widgets/renderers/games/balloon_pop_game.dart` — 1 candidate lines; e.g. 131: emoji
- [ ] `lib/features/school/widgets/renderers/games/estimate_game.dart` — 1 candidate lines; e.g. 63: emoji
- [ ] `lib/features/school/widgets/renderers/games/mark_words_game.dart` — 1 candidate lines; e.g. 64: emoji
- [ ] `lib/features/school/widgets/renderers/renderer_registry.dart` — 1 candidate lines; e.g. 287: emoji
- [ ] `lib/features/school/widgets/renderers/sorting_renderer.dart` — 1 candidate lines; e.g. 116: emoji
- [ ] `lib/features/school/widgets/renderers/timed_mock_renderer.dart` — 1 candidate lines; e.g. 52: emoji
- [ ] `lib/screens/learning/course_detail_screen.dart` — 1 candidate lines; e.g. 301: bookOpen
- [ ] `lib/screens/learning/courses_screen.dart` — 1 candidate lines; e.g. 255: graduationCap
- [ ] `lib/screens/learning/exercises/matching.dart` — 1 candidate lines; e.g. 232: checkCircle
- [ ] `lib/screens/learning/exercises/speak.dart` — 1 candidate lines; e.g. 207: mic
- [ ] `lib/screens/learning/language_picker_screen.dart` — 1 candidate lines; e.g. 233: graduationCap
- [ ] `lib/screens/learning/matching_exercise_screen.dart` — 1 candidate lines; e.g. 272: checkCircle
- [ ] `lib/screens/learning/speaking_submitted_screen.dart` — 1 candidate lines; e.g. 23: emoji
- [ ] `lib/widgets/learning/daily_goal_widget.dart` — 1 candidate lines; e.g. 37: checkCircle
- [ ] `lib/widgets/learning/hearts_display.dart` — 1 candidate lines; e.g. 24: heart, heart
- [ ] `lib/widgets/learning/legendary_button.dart` — 1 candidate lines; e.g. 50: sparkles
- [ ] `lib/widgets/learning/lesson_card.dart` — 1 candidate lines; e.g. 131: checkCircle
- [ ] `lib/widgets/learning/unit_banner.dart` — 1 candidate lines; e.g. 59: bookOpen
- [ ] `lib/widgets/lesson/lesson_footer.dart` — 1 candidate lines; e.g. 104: checkCircle
- [ ] `lib/widgets/lesson/lesson_header.dart` — 1 candidate lines [partial]; e.g. 82: emoji
- [ ] `lib/widgets/lesson/out_of_hearts_screen.dart` — 1 candidate lines [partial]; e.g. 194: heart
- [ ] `lib/widgets/lesson/slow_audio_button.dart` — 1 candidate lines; e.g. 42: volume2

### 03-chat-reactions

- [ ] `lib/widgets/chat/message_bubble.dart` — 8 candidate lines [partial]; e.g. 16: emoji; 371: star; 674: mic; 726: star; 967: trophy; 968: bookOpen; 969: flame; 970: medal
- [ ] `lib/providers/chat_provider.dart` — 5 candidate lines; e.g. 720: emoji; 722: emoji; 724: emoji; 726: emoji; 728: emoji
- [ ] `lib/screens/chat/chat_list_screen.dart` — 4 candidate lines; e.g. 77: star; 233: messageCircle; 510: star; 672: star
- [ ] `lib/screens/practice/roleplay_chat_screen.dart` — 4 candidate lines; e.g. 232: emoji; 250: star; 624: mapPin; 738: lock
- [ ] `lib/screens/chat/chat_thread_screen.dart` — 3 candidate lines; e.g. 743: star; 804: users; 1161: star
- [ ] `lib/screens/chat/starred_messages_screen.dart` — 3 candidate lines; e.g. 68: star; 73: cloudOff; 129: star
- [ ] `lib/widgets/chat/chat_composer.dart` — 2 candidate lines; e.g. 516: mic; 854: mic
- [ ] `lib/screens/chat/chat_search_screen.dart` — 1 candidate lines; e.g. 140: cloudOff
- [ ] `lib/screens/chat/contact_info_screen.dart` — 1 candidate lines; e.g. 237: messageCircle
- [ ] `lib/screens/chat/create_group_screen.dart` — 1 candidate lines; e.g. 263: checkCircle
- [ ] `lib/screens/chat/manage_members_screen.dart` — 1 candidate lines; e.g. 250: users
- [ ] `lib/widgets/chat/chat_avatar.dart` — 1 candidate lines; e.g. 107: users
- [ ] `lib/widgets/chat/chat_picker_sheet.dart` — 1 candidate lines; e.g. 92: messageCircle

### 04-adventure-games

- [ ] `lib/features/adventure/screens/adventure_home_screen.dart` — 6 candidate lines; e.g. 288: bookOpen; 661: lock; 876: map; 877: shoppingBag; 879: userCircle; 880: library
- [ ] `lib/features/adventure/screens/adventure_shelf_screen.dart` — 5 candidate lines; e.g. 144: wifiOff; 174: bookOpen; 236: volume2; 512: lock; 612: lock
- [ ] `lib/features/adventure/screens/book_map_screen.dart` — 5 candidate lines; e.g. 112: wifiOff; 203: star; 448: lock; 534: star; 661: lock
- [ ] `lib/features/adventure/screens/inventory_screen.dart` — 3 candidate lines; e.g. 75: wifiOff; 128: backpack; 199: emoji
- [ ] `lib/features/adventure/screens/quests_screen.dart` — 3 candidate lines; e.g. 84: wifiOff; 268: star; 270: sparkles
- [ ] `lib/features/adventure/screens/passport_screen.dart` — 2 candidate lines; e.g. 77: wifiOff; 173: map

### 05-marketplace-library

- [ ] `lib/screens/marketplace/widgets/book_card.dart` — 4 candidate lines; e.g. 60: bookOpen; 69: bookOpen; 87: heart; 120: star
- [ ] `lib/screens/marketplace/book_detail_screen.dart` — 2 candidate lines; e.g. 141: heart; 162: bookOpen
- [ ] `lib/screens/marketplace/bundles_screen.dart` — 2 candidate lines; e.g. 55: bookMarked; 88: bookMarked
- [ ] `lib/screens/marketplace/marketplace_home_screen.dart` — 2 candidate lines; e.g. 73: heart; 156: bookOpen
- [ ] `lib/screens/library/audio_pane.dart` — 1 candidate lines; e.g. 109: headphones
- [ ] `lib/screens/marketplace/book_reader_screen.dart` — 1 candidate lines; e.g. 104: bookOpen
- [ ] `lib/screens/marketplace/library_screen.dart` — 1 candidate lines; e.g. 261: bookOpen
- [ ] `lib/screens/marketplace/teachers_screen.dart` — 1 candidate lines; e.g. 54: userCircle
- [ ] `lib/screens/marketplace/wishlist_screen.dart` — 1 candidate lines; e.g. 92: heart

### 06-social-profile

- [ ] `lib/screens/profile/profile_screen.dart` — 18 candidate lines; e.g. 69: wifiOff; 243: zap; 257: trophy; 316: graduationCap; 318: bookOpen; 320: languages; 325: flame; 327: snowflake
- [ ] `lib/screens/profile/user_profile_screen.dart` — 15 candidate lines; e.g. 254: users; 275: messageCircle; 323: flame; 329: zap; 335: gem; 341: award; 357: lock; 391: calendarCheck
- [ ] `lib/screens/social/feed_screen.dart` — 7 candidate lines; e.g. 73: wifiOff; 158: emoji; 160: emoji; 164: emoji; 166: emoji; 168: emoji; 170: emoji
- [ ] `lib/screens/social/social_home_screen.dart` — 5 candidate lines; e.g. 151: users; 374: users; 379: users; 430: flame; 466: sparkles
- [ ] `lib/screens/social/friends_screen.dart` — 3 candidate lines; e.g. 110: wifiOff; 119: users; 235: emoji
- [ ] `lib/screens/profile/phone_verify_screen.dart` — 2 candidate lines; e.g. 251: badgeCheck; 298: checkCircle
- [ ] `lib/screens/profile/security_2fa_screen.dart` — 2 candidate lines; e.g. 419: shieldCheck; 488: shieldCheck
- [ ] `lib/screens/social/requests_screen.dart` — 2 candidate lines; e.g. 72: wifiOff; 176: emoji
- [ ] `lib/models/social.dart` — 1 candidate lines; e.g. 370: emoji
- [ ] `lib/screens/social/add_friend_screen.dart` — 1 candidate lines; e.g. 168: emoji

### 07-practice

- [ ] `lib/screens/practice/roleplay_list_screen.dart` — 2 candidate lines; e.g. 94: wifiOff; 138: emoji
- [ ] `lib/screens/practice/roleplay_summary_screen.dart` — 2 candidate lines; e.g. 271: star; 396: wifiOff

### 08-dashboard-decorations-only

- [ ] `lib/screens/dashboard/dashboard_screen.dart` — 42 candidate lines; e.g. 185: library; 188: bookOpen; 192: ear; 194: languages; 196: bookMarked; 198: mic; 203: radio; 212: graduationCap
- [ ] `lib/screens/dashboard/today_tab.dart` — 11 candidate lines; e.g. 326: flame; 333: gem; 340: heart; 433: languages; 458: graduationCap; 983: checkCircle; 1113: languages; 1336: target
- [ ] `lib/screens/dashboard/ledger_tab.dart` — 9 candidate lines; e.g. 69: cloudOff; 122: star; 128: flame; 134: trophy; 169: graduationCap; 176: bookOpen; 183: star; 190: trophy
- [ ] `lib/screens/dashboard/today_extras.dart` — 7 candidate lines; e.g. 252: checkCircle; 314: ear; 328: radio; 335: mic; 626: compass; 871: bookOpen; 876: bookOpen
- [ ] `lib/screens/dashboard/work_tab.dart` — 4 candidate lines; e.g. 172: sparkles; 195: sparkles; 301: cloudOff; 314: sparkles
- [ ] `lib/screens/dashboard/layout_editor.dart` — 2 candidate lines; e.g. 280: emoji; 317: emoji
- [ ] `lib/screens/dashboard/widgets_tab.dart` — 1 candidate lines; e.g. 126: cloudOff

### 09-onboarding

- [ ] `lib/screens/onboarding/daily_goal_screen.dart` — 6 candidate lines; e.g. 27: emoji; 33: emoji; 39: emoji; 45: emoji; 51: emoji; 97: emoji
- [ ] `lib/screens/onboarding/app_intro_screen.dart` — 5 candidate lines; e.g. 35: calendarCheck; 44: graduationCap; 53: compass; 62: messageCircle; 70: partyPopper
- [ ] `lib/screens/onboarding/setup_screen.dart` — 3 candidate lines; e.g. 311: emoji; 317: emoji; 318: emoji

### 10-other-states

- [ ] `lib/screens/settings/settings_screen.dart` — 10 candidate lines; e.g. 321: userCircle; 327: lock; 333: shieldCheck; 348: volume2; 364: languages; 387: sparkles; 438: emoji; 462: messageCircle
- [ ] `lib/widgets/daybook_ui/daybook_ui.dart` — 10 candidate lines; e.g. 63: target; 69: zap; 72: languages; 75: bookMarked; 78: trophy; 81: shoppingBag; 84: users; 92: award
- [ ] `lib/screens/notifications/notifications_screen.dart` — 4 candidate lines; e.g. 54: messageCircle; 56: graduationCap; 58: users; 60: trophy
- [ ] `lib/features/hear_it/hear_it_button.dart` — 3 candidate lines; e.g. 33: ear; 53: ear; 58: ear
- [ ] `lib/features/hear_it/hear_it_panel.dart` — 2 candidate lines; e.g. 124: wifiOff; 227: languages
- [ ] `lib/screens/auth/register_screen.dart` — 2 candidate lines; e.g. 45: userCircle; 65: lock
- [ ] `lib/features/hear_it/hear_it_screen.dart` — 1 candidate lines; e.g. 98: ear
- [ ] `lib/models/course.dart` — 1 candidate lines; e.g. 19: emoji
- [ ] `lib/models/learn_path.dart` — 1 candidate lines; e.g. 45: emoji
- [ ] `lib/models/side_quest.dart` — 1 candidate lines; e.g. 30: emoji
- [ ] `lib/providers/learn_path_provider.dart` — 1 candidate lines; e.g. 200: emoji
- [ ] `lib/screens/auth/two_fa_challenge_sheet.dart` — 1 candidate lines; e.g. 131: shieldCheck
- [ ] `lib/screens/pro/daily_limit_screen.dart` — 1 candidate lines; e.g. 36: emoji
- [ ] `lib/widgets/common/error_view.dart` — 1 candidate lines; e.g. 20: emoji
- [ ] `lib/widgets/media/duo_audio_button.dart` — 1 candidate lines; e.g. 56: volume2, volume2
- [ ] `lib/screens/search/search_palette_screen.dart` — 20 candidate lines [protected navigation]; e.g. 337: users; 341: messageCircle; 365: users; 380: messageCircle; 621: messageCircle; 622: graduationCap; 624: bookOpen; 625: languages

## Definition of done per screen

1. Verify which tokens are truly decorative before replacing; preserve functional accessibility, icon hit targets and semantics.
2. Use bundled 3D artwork from the common asset registry, or commission original art when a generic emoji asset looks cheap or mismatched.
3. Verify 24/48/96px clarity, dark/light, small device widths, Arabic RTL and high text scaling.
4. Chat payloads remain Unicode text and existing messages/reactions continue to render.
5. Run analyzer/tests (Flutter) or JSX parse/build (React). No deployment before an actual production build and visual smoke test.
6. Add completed replacements to an asset manifest; do not call the app-wide migration complete solely because this checklist has been generated.

