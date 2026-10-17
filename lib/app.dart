import 'screens/learning/vocab_review_screen.dart';
import 'dart:async';

import 'screens/splash/splash_screen.dart';
import 'theme/theme.dart';
import 'package:flutter/material.dart';
import 'features/school/screens/assessment_history_screen.dart';
import 'features/school/screens/mock_exam_list_screen.dart';
import 'features/school/screens/mastery_screen.dart';
import 'features/school/screens/school_home_screen.dart';
import 'features/school/screens/review_screen.dart';
import 'features/school/screens/downloads_screen.dart';
import 'features/school/screens/lesson_screen.dart' as school_lesson;
import 'features/school/screens/lesson_webview_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_provider.dart';
import 'core/i18n/l10n.dart';
import 'providers/prefs_provider.dart';
import 'providers/push_provider.dart';
import 'core/push/app_badge_service.dart';
import 'providers/chat_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/app_settings_provider.dart';
import 'core/api/api_client.dart';
import 'core/network/connectivity_service.dart';
import 'features/adventure/services/adventure_api.dart';
import 'features/adventure/services/adventure_sync_runner.dart';
import 'features/adventure/world/world_api.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/gamification/gem_store_screen.dart';
import 'screens/gamification/quest_board_screen.dart';
import 'screens/learning/achievements_screen.dart';
import 'screens/learning/courses_screen.dart';
import 'screens/learning/downloads_screen.dart';
import 'screens/learning/exercise_screen.dart';
import 'screens/learning/language_picker_screen.dart';
import 'screens/learning/lesson_screen.dart';
import 'screens/learning/progress_screen.dart';
import 'screens/learning/result_screen.dart';
import 'screens/learning/stories_screen.dart';
import 'screens/learning/story_reader_screen.dart';
import 'screens/learning/units_screen.dart';
import 'screens/learning/vocabulary_screen.dart';
import 'screens/review/review_hub_screen.dart';
import 'features/hear_it/hear_it_screen.dart';
import 'screens/learning/guidebook_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'screens/gamification/match_madness_screen.dart';
import 'screens/gamification/league_screen.dart';
import 'screens/learning/radio_list_screen.dart';
import 'screens/learning/radio_player_screen.dart';
import 'screens/learning/side_quest_screen.dart';
import 'screens/learning/side_quest_list_screen.dart';
import 'screens/learning/speaking_list_screen.dart';
import 'screens/learning/speaking_prompt_screen.dart';
import 'screens/learning/speaking_submitted_screen.dart';
import 'screens/learning/speaking_review_screen.dart';
import 'screens/learning/side_quest_result_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/user_profile_screen.dart';
import 'screens/profile/security_2fa_screen.dart';
import 'screens/profile/phone_verify_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/settings/blocked_users_screen.dart';
import 'screens/gamification/wager_screen.dart';
import 'screens/gamification/match_leaderboard_screen.dart';
import 'screens/payments/purchases_screen.dart';
import 'screens/pro/pro_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/search/search_palette_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/chat/chat_thread_screen.dart';
import 'screens/chat/contact_info_screen.dart';
import 'screens/chat/new_chat_screen.dart';
import 'screens/chat/create_group_screen.dart';
import 'screens/chat/chat_search_screen.dart';
import 'screens/chat/starred_messages_screen.dart';
import 'screens/chat/manage_members_screen.dart';
import 'screens/social/social_home_screen.dart';
import 'screens/social/friends_screen.dart';
import 'screens/social/add_friend_screen.dart';
import 'screens/social/requests_screen.dart';
import 'screens/social/compare_screen.dart';
import 'screens/social/feed_screen.dart';
import 'screens/settings/language_screen.dart';
import 'screens/practice/roleplay_list_screen.dart';
import 'screens/practice/roleplay_chat_screen.dart';
import 'screens/practice/roleplay_summary_screen.dart';
import 'features/adventure/screens/adventure_shelf_screen.dart';
import 'features/adventure/screens/book_map_screen.dart';
import 'features/adventure/world/adventure_world_screen.dart';
import 'features/adventure/world/choose_stage_screen.dart';
import 'features/adventure/screens/avatar_select_screen.dart';
import 'features/adventure/screens/avatar_customize_screen.dart';
import 'features/adventure/screens/inventory_screen.dart';
import 'features/adventure/screens/quests_screen.dart';
import 'features/adventure/screens/passport_screen.dart';
import 'screens/learning/course_detail_screen.dart';
import 'features/school/screens/study_level_sheet.dart';
import 'screens/marketplace/marketplace_home_screen.dart';
import 'screens/marketplace/book_detail_screen.dart';
import 'screens/marketplace/book_reader_screen.dart';
import 'screens/marketplace/library_screen.dart';
import 'screens/library/my_book_reader_screen.dart';
import 'screens/marketplace/wishlist_screen.dart';
import 'screens/marketplace/categories_screen.dart';
import 'screens/marketplace/teachers_screen.dart';
import 'screens/marketplace/teacher_profile_screen.dart';
import 'screens/marketplace/bundles_screen.dart';
import 'screens/marketplace/bundle_detail_screen.dart';
import 'features/adventure/screens/gate_challenge_screen.dart';
import 'features/adventure/world/broomrider/br_variants.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class DaybookApp extends StatelessWidget {
  const DaybookApp({super.key});

  @override
  Widget build(BuildContext context) {
    PushProvider.attachNavigator(appNavigatorKey);
    return Consumer<LocaleProvider>(
      builder: (context, localeProv, _) {
        // Initial language load is triggered exactly once by `_BootGate`
        // below (guarded with `_initCalled`). Triggering it again here on
        // every rebuild while `loading` is still true caused duplicate,
        // overlapping calls to `/i18n/languages` and `/i18n/translations`
        // at cold start.
        return MaterialApp(
          navigatorKey: appNavigatorKey,
          title: 'Erydu',
          theme: buildDbTheme(
            Brightness.light,
            langCode: context
                .select<LocaleProvider, String>((p) => p.locale.languageCode),
          ),
          darkTheme: buildDbTheme(
            Brightness.dark,
            langCode: context
                .select<LocaleProvider, String>((p) => p.locale.languageCode),
          ),
          themeMode: context
              .select<AppSettingsProvider, ThemeMode>((s) => s.themeMode),

          // ── i18n ──
          locale: localeProv.locale,
          supportedLocales: localeProv.languages.isNotEmpty
              ? localeProv.languages.map((l) => Locale(l.code)).toList()
              : const [Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          home: Consumer<AuthProvider>(
            builder: (context, auth, _) {
              debugPrint('AUTHGATE: Consumer<AuthProvider> rebuilt — '
                  'isLoading=${auth.isLoading} isAuthenticated=${auth.isAuthenticated}');
              return _BootGate(
                authenticated: auth.isAuthenticated,
                accountId: auth.user?.id,
                child: Builder(
                  builder: (context) {
                    if (auth.isAuthenticated) {
                      debugPrint(
                          'AUTHGATE: authenticated branch — building PrefsProvider consumer');
                      return Consumer<PrefsProvider>(
                        builder: (context, prefs, _) {
                          debugPrint(
                              'AUTHGATE: Consumer<PrefsProvider> rebuilt — '
                              'loaded=${prefs.loaded} needsOnboarding=${prefs.loaded ? prefs.needsOnboarding : "n/a"}');
                          if (!prefs.loadedForAccount(auth.user?.id)) {
                            // _BootGate already kicked off prefs.load() (and, at
                            // cold start, holds the splash until it resolves).
                            // For a mid-session sign-in the splash has already
                            // been shown once and won't come back, so just wait
                            // here with nothing visible rather than guessing
                            // needsOnboarding before we actually know it.
                            return const SizedBox.shrink();
                          }
                          if (prefs.needsOnboarding) {
                            return const OnboardingFlow();
                          }
                          // Register device for push once authenticated
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            try {
                              final push = context.read<PushProvider>();
                              if (!push.registered && !push.loading) {
                                push.registerDevice();
                              }
                            } catch (_) {}
                          });
                          // Connect chat socket on app launch (not on chat-list
                          // mount) so live messages arrive even if the user never
                          // opens the chat tab this session. ChatProvider.init()
                          // guards on `_initialized`, so this is safe to call on
                          // every rebuild.
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            try {
                              final uid = context.read<AuthProvider>().user?.id;
                              if (uid != null) {
                                context.read<ChatProvider>().bindUser(uid);
                              }
                            } catch (_) {}
                          });
                          // Note: school + learning offline write-queues
                          // (SchoolSyncRunner / LearningSyncRunner) are wired
                          // from SchoolProvider's / LearningProvider's own
                          // constructors, not here — they need no boot-time
                          // trigger of their own.
                          // Trigger adventure offline sync (wires the runner's
                          // connectivity listener once, then drains now).
                          WidgetsBinding.instance
                              .addPostFrameCallback((_) async {
                            try {
                              final api = context.read<ApiClient>();
                              AdventureSyncRunner.instance.init(
                                adventureApi: AdventureApi(api),
                                worldApi: AdventureWorldApi(api),
                                connectivity:
                                    context.read<ConnectivityService>(),
                              );
                              await AdventureSyncRunner.instance.syncPending();
                            } catch (_) {}
                          });
                          debugPrint('AUTHGATE: returning DashboardScreen');
                          return const DashboardScreen();
                        },
                      );
                    }
                    debugPrint(
                        'AUTHGATE: unauthenticated branch — returning LoginScreen');
                    return const LoginScreen();
                  },
                ),
              );
            },
          ),
          onGenerateRoute: (settings) {
            // ── React-parity path aliases ──────────────────────────
            const reactPathAliases = <String, String>{
              '/': '/dashboard',
              '/gamification/leaderboard': '/league',
              '/gamification/quests': '/quests',
              '/gamification/shop': '/gem-store',
              '/learn/vocabulary': '/vocabulary',
              '/learn/stories': '/stories',
              '/learn/achievements': '/achievements',
              '/practice/match': '/match-madness',
              '/practice/radio': '/radio',
              '/practice/speaking': '/speaking',
              '/practice/quests': '/side-quests',
              '/welcome': '/onboarding',
              '/change-language': '/settings/language',
            };

            final translatedName = reactPathAliases[settings.name];
            final effectiveSettings = translatedName != null
                ? RouteSettings(
                    name: translatedName,
                    arguments: settings.arguments,
                  )
                : settings;

            // ── Prefix route: /school/lessons/<id> ──
            // today_tab.dart pushes URL-style paths with the lesson id
            // in the path. The switch below matches exact names only, so
            // we intercept that shape here and route to LessonScreen.
            final nameStr = effectiveSettings.name ?? '';
            if (nameStr.startsWith('/school/lessons/') &&
                nameStr != '/school/lessons/' &&
                !nameStr.startsWith('/school/lessons/webview')) {
              final lessonId = nameStr.substring('/school/lessons/'.length);
              return MaterialPageRoute(
                builder: (_) => school_lesson.LessonScreen(lessonId: lessonId),
              );
            }

            switch (effectiveSettings.name) {
              case '/forgot-password':
                return MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen());
              case '/reset-password':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ResetPasswordScreen(
                    token: args['token'] as String,
                  ),
                );
              case '/login':
                return MaterialPageRoute(builder: (_) => const LoginScreen());
              case '/register':
                return MaterialPageRoute(
                    builder: (_) => const RegisterScreen());
              case '/school':
                return MaterialPageRoute(
                  // SchoolHomeScreen has no Scaffold of its own (it lives inside
                  // the dashboard). Opened from a notification ("Purchase
                  // confirmed" links to /school) it showed a black page with
                  // yellow "no Material" underlines and no back button.
                  builder: (context) => Scaffold(
                    appBar: AppBar(
                      title: Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'المدرسة'
                            : 'School',
                      ),
                    ),
                    body: const SchoolHomeScreen(),
                  ),
                );
              case '/school/mock-exams':
                return MaterialPageRoute(
                    builder: (_) => const MockExamListScreen());
              case '/school/exam-history':
                return MaterialPageRoute(
                    builder: (_) => const AssessmentHistoryScreen());
              case '/school/mastery':
                return MaterialPageRoute(builder: (_) => const MasteryScreen());
              case '/school/review':
                return MaterialPageRoute(builder: (_) => const ReviewScreen());
              case '/school/downloads':
                return MaterialPageRoute(
                    builder: (_) => const DownloadsScreen());
              case '/adventure/choose':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ChooseStageScreen(
                    baseCode: (args['baseCode'] ?? 'boy').toString(),
                    locations:
                        (args['locations'] as List?)?.cast<ChooseBook>() ??
                            const [],
                    initialSelectedId: args['selectedId']?.toString(),
                    rider: args['rider'] as RiderVariant?,
                    onComplete: args['onComplete'] as void Function(String)?,
                    onCancel: args['onCancel'] as void Function()?,
                  ),
                );
              case '/adventure':
                return MaterialPageRoute(
                    builder: (_) => const AdventureWorldScreen());
              case '/adventure/world':
                return MaterialPageRoute(
                    builder: (_) => const AdventureWorldScreen());
              case '/adventure/select':
                return MaterialPageRoute(
                    builder: (_) => const AvatarSelectScreen());
              case '/adventure/avatar':
                return MaterialPageRoute(
                    builder: (_) => const AvatarCustomizeScreen());
              case '/adventure/inventory':
                return MaterialPageRoute(
                    builder: (_) => const InventoryScreen());
              case '/adventure/quests':
                return MaterialPageRoute(builder: (_) => const QuestsScreen());
              case '/adventure/shelf':
                return MaterialPageRoute(
                    builder: (_) => const AdventureShelfScreen());
              case '/adventure/book':
                final bookArgs =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => BookMapScreen(
                    bookId: bookArgs['bookId'].toString(),
                  ),
                );
              case '/adventure/gate':
                final gateArgs =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => GateChallengeScreen(
                    lessonId: gateArgs['lessonId'].toString(),
                    bookId: gateArgs['bookId']?.toString(),
                  ),
                );
              case '/adventure/passport':
                return MaterialPageRoute(
                    builder: (_) => const PassportScreen());
              case '/dashboard':
                return MaterialPageRoute(
                    builder: (_) => const DashboardScreen());
              case '/learning':
                return MaterialPageRoute(builder: (_) => const CoursesScreen());
              case '/learn/downloads':
                return MaterialPageRoute(
                    builder: (_) => const LearningDownloadsScreen());
              case '/units':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => UnitsScreen(courseId: args['courseId']),
                );
              case '/lessons':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => LessonsScreen(unitId: args['unitId']),
                );
              case '/exercise':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ExerciseScreen(
                    lessonId: args['lessonId'],
                    lessonTitle: args['lessonTitle'],
                    unitTitle: args['unitTitle'],
                    legendary: args['legendary'] == true,
                  ),
                );
              case '/result':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ResultScreen(
                    lessonId: args['lessonId'],
                    xpEarned: args['xpEarned'] ?? 0,
                    offlinePending: args['offlinePending'] == true,
                    correctCount: args['correctCount'] ?? 0,
                    totalCount: args['totalCount'] ?? 0,
                    lessonTitle: args['lessonTitle'] ?? '',
                    unitTitle: args['unitTitle'],
                    bestCombo: args['bestCombo'] ?? 0,
                    leveledUp: args['leveledUp'] == true,
                    levelBefore: args['levelBefore'] ?? 1,
                    levelAfter: args['levelAfter'] ?? 1,
                    newAchievements: (args['newAchievements'] as List?)
                            ?.cast<Map<String, dynamic>>() ??
                        const [],
                  ),
                );
              case '/progress':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ProgressScreen(
                    courseId: args['courseId'],
                    courseName: args['courseName'],
                  ),
                );
              case '/achievements':
                return MaterialPageRoute(
                    builder: (_) => const AchievementsScreen());
              case '/quests':
                return MaterialPageRoute(
                    builder: (_) => const QuestBoardScreen());
              case '/gem-store':
                return MaterialPageRoute(
                    builder: (_) => const GemStoreScreen());

              case '/learn':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  // CoursesScreen has no Scaffold/AppBar of its own — inside
                  // DashboardScreen's shell (the bottom-nav "Learn" tab) it
                  // relies on the shell's Scaffold for that. Reached directly
                  // as a pushed route (e.g. CourseDetailScreen's "All
                  // courses" globe button), it needs its own, or it renders
                  // bare with no app bar/back button.
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: Text(context.t('learn.courses'))),
                    body: CoursesScreen(browse: args['browse'] == true),
                  ),
                );
              case '/courses-picker':
                return MaterialPageRoute(
                  builder: (_) =>
                      const LanguagePickerScreen(fromOnboarding: false),
                );
              case '/onboarding':
                return MaterialPageRoute(
                  builder: (_) =>
                      const LanguagePickerScreen(fromOnboarding: true),
                );
              case '/stories':
                return MaterialPageRoute(builder: (_) => const StoriesScreen());
              case '/story':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => StoryReaderScreen(storyId: args['storyId']),
                );
              case '/vocabulary':
                return MaterialPageRoute(
                    builder: (_) => const VocabularyScreen());
              case '/learn/hear-it':
                final hearArgs =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => HearItScreen(
                    initialQuery: hearArgs['q']?.toString(),
                    initialLang: hearArgs['lang']?.toString(),
                  ),
                  settings: settings,
                );
              // Review hub. /learn/review, /school/review and /practice/mistakes
              // are the pre-hub URLs; they open the matching tab.
              case '/learn/review':
                final languageReviewArgs =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => VocabReviewScreen(
                    courseId: languageReviewArgs['courseId']?.toString(),
                  ),
                  settings: settings,
                );
              case '/review':
                final reviewArgs =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ReviewHubScreen(
                    initialTab: ReviewHub.tabFor(reviewArgs['tab']?.toString()),
                    courseId: reviewArgs['courseId']?.toString(),
                  ),
                  settings: settings,
                );
              case '/practice/roleplay/summary':
                return MaterialPageRoute(
                  builder: (_) => const RoleplaySummaryScreen(),
                  settings: settings,
                );
              case '/practice/roleplay/chat':
                return MaterialPageRoute(
                  builder: (_) => const RoleplayChatScreen(),
                  settings: settings,
                );
              case '/practice/roleplay':
                return MaterialPageRoute(
                    builder: (_) => const RoleplayListScreen());
              case '/practice':
                return MaterialPageRoute(
                    builder: (_) => const ReviewHubScreen(initialTab: 2));
              case '/practice/mistakes':
                return MaterialPageRoute(
                    builder: (_) => const ReviewHubScreen(initialTab: 2));
              case '/guidebook':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => GuidebookScreen(
                    unitId: args['unitId'],
                    unitTitle: args['unitTitle'],
                  ),
                );
              case '/match-madness':
                return MaterialPageRoute(
                    builder: (_) => const MatchMadnessScreen());
              case '/league':
                return MaterialPageRoute(builder: (_) => const LeagueScreen());
              case '/radio':
                return MaterialPageRoute(
                    builder: (_) => const RadioListScreen());
              case '/radio/episode':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) =>
                      RadioPlayerScreen(episodeId: args['episodeId']),
                );
              case '/side-quests':
                return MaterialPageRoute(
                    builder: (_) => const SideQuestListScreen());
              case '/side-quest':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => SideQuestScreen(questId: args['questId']),
                );
              case '/side-quest/result':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => SideQuestResultScreen(
                    result: args['result'] as dynamic,
                    quest: args['quest'] as dynamic,
                    correct: (args['correct'] is num
                        ? (args['correct'] as num).toInt()
                        : int.tryParse(args['correct']?.toString() ?? '') ?? 0),
                    total: (args['total'] is num
                        ? (args['total'] as num).toInt()
                        : int.tryParse(args['total']?.toString() ?? '') ?? 0),
                  ),
                );
              case '/speaking':
                return MaterialPageRoute(
                    builder: (_) => const SpeakingListScreen());
              case '/speaking/prompt':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) =>
                      SpeakingPromptScreen(promptId: args['promptId']),
                );
              case '/speaking/review':
                return MaterialPageRoute(
                    builder: (_) => const SpeakingReviewScreen());
              case '/speaking/submitted':
                return MaterialPageRoute(
                    builder: (_) => const SpeakingSubmittedScreen());

              case '/social':
                return MaterialPageRoute(
                    builder: (_) => const SocialHomeScreen());
              case '/social/friends':
                return MaterialPageRoute(builder: (_) => const FriendsScreen());
              case '/social/add':
                return MaterialPageRoute(
                    builder: (_) => const AddFriendScreen());
              case '/social/requests':
                return MaterialPageRoute(
                    builder: (_) => const RequestsScreen());
              case '/social/compare':
                return MaterialPageRoute(builder: (_) => const CompareScreen());
              case '/social/feed':
                return MaterialPageRoute(builder: (_) => const FeedScreen());
              case '/settings/language':
                return MaterialPageRoute(
                    builder: (_) => const LanguageScreen());

              case '/chat':
                return MaterialPageRoute(
                    builder: (_) => const ChatListScreen());
              case '/chat/thread':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                final convRaw = args['conversationId'] ?? args['chatId'];
                final convId = convRaw is num
                    ? convRaw.toInt()
                    : int.tryParse(convRaw?.toString() ?? '') ?? 0;
                final msgRaw = args['messageId'];
                final msgId = msgRaw is num
                    ? msgRaw.toInt()
                    : int.tryParse(msgRaw?.toString() ?? '') ?? 0;
                return MaterialPageRoute(
                  builder: (_) => ChatThreadScreen(
                    conversationId: convId,
                    messageId: msgId,
                  ),
                );
              case '/chat/info':
                final args = settings.arguments;
                final chatIdRaw = args is Map
                    ? args['chatId'] ?? args['conversationId']
                    : null;
                final convId = chatIdRaw is num
                    ? chatIdRaw.toInt()
                    : int.tryParse(chatIdRaw?.toString() ?? '');
                if (convId == null) return null;
                return MaterialPageRoute(
                  builder: (_) => ContactInfoScreen(conversationId: convId),
                );
              case '/chat/manage':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => ManageMembersScreen(
                    conversationId: (args['conversationId'] is num
                        ? (args['conversationId'] as num).toInt()
                        : int.tryParse(
                                args['conversationId']?.toString() ?? '') ??
                            0),
                  ),
                );
              case '/chat/new':
                return MaterialPageRoute(builder: (_) => const NewChatScreen());
              case '/chat/group':
                return MaterialPageRoute(
                    builder: (_) => const CreateGroupScreen());
              case '/chat/search':
                return MaterialPageRoute(
                    builder: (_) => const ChatSearchScreen());
              case '/chat/starred':
                return MaterialPageRoute(
                    builder: (_) => const StarredMessagesScreen());
              case '/search':
                return MaterialPageRoute(
                    builder: (_) => const SearchPaletteScreen());
              case '/notifications':
                return MaterialPageRoute(
                    builder: (_) => const NotificationsScreen());
              case '/payments/purchases':
                return MaterialPageRoute(
                    builder: (_) => const PurchasesScreen());
              case '/pro':
                return MaterialPageRoute(builder: (_) => const ProScreen());
              case '/wager':
                return MaterialPageRoute(builder: (_) => const WagerScreen());
              case '/match-leaderboard':
                return MaterialPageRoute(
                    builder: (_) => const MatchLeaderboardScreen());
              case '/settings':
                return MaterialPageRoute(
                    builder: (_) => const SettingsScreen());
              case '/settings/blocked':
                return MaterialPageRoute(
                    builder: (_) => const BlockedUsersScreen());
              case '/profile/phone':
                return MaterialPageRoute(
                    builder: (_) => const PhoneVerifyScreen());
              case '/profile/security':
                return MaterialPageRoute(
                    builder: (_) => const Security2FAScreen());
              case '/profile/view':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                final uidRaw = args['userId'];
                final uid = uidRaw is num
                    ? uidRaw.toInt()
                    : int.tryParse(uidRaw?.toString() ?? '') ?? 0;
                return MaterialPageRoute(
                  builder: (_) => UserProfileScreen(userId: uid),
                );
              case '/profile':
                return MaterialPageRoute(
                  // ProfileScreen has no Scaffold of its own (it lives inside
                  // the dashboard shell). Pushed directly - e.g. from a
                  // notification - it rendered on a black background with
                  // yellow "no Material" underlines and no back button.
                  builder: (context) => Scaffold(
                    appBar: AppBar(
                      title: Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'الملف الشخصي'
                            : 'Profile',
                      ),
                    ),
                    body: const ProfileScreen(),
                  ),
                );
              case '/learn/course':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(
                    courseId: args['courseId'].toString(),
                  ),
                );
              case '/school/study-level':
                return MaterialPageRoute(
                  builder: (_) => const StudyLevelSheet(),
                );
              case '/marketplace/books':
                return MaterialPageRoute(
                    builder: (_) => const MarketplaceHomeScreen());
              case '/school/lessons/webview':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => LessonWebViewScreen(
                    lessonId: args['lessonId'].toString(),
                  ),
                );
              case '/school/lessons':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => school_lesson.LessonScreen(
                    lessonId: args['lessonId'].toString(),
                    mode: args['mode'] as String?,
                  ),
                );
              case '/school/books':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => BookReaderScreen(
                    bookId: args['bookId'].toString(),
                  ),
                );
              case '/marketplace/book':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => BookDetailScreen(
                    bookId: args['bookId'].toString(),
                  ),
                );
              case '/library/mine':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) =>
                      MyBookReaderScreen(bookId: args['bookId'].toString()),
                );
              case '/marketplace/library':
                return MaterialPageRoute(builder: (_) => const LibraryScreen());
              case '/marketplace/wishlist':
                return MaterialPageRoute(
                    builder: (_) => const WishlistScreen());
              case '/marketplace/categories':
                return MaterialPageRoute(
                    builder: (_) => const CategoriesScreen());
              case '/marketplace/teachers':
                return MaterialPageRoute(
                    builder: (_) => const TeachersScreen());
              case '/marketplace/teacher':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => TeacherProfileScreen(
                    teacherId: args['teacherId'].toString(),
                  ),
                );
              case '/marketplace/bundles':
                return MaterialPageRoute(builder: (_) => const BundlesScreen());
              case '/marketplace/bundle':
                final args =
                    Map<String, dynamic>.from(settings.arguments as Map? ?? {});
                return MaterialPageRoute(
                  builder: (_) => BundleDetailScreen(
                    bundleId: args['bundleId'].toString(),
                  ),
                );
              default:
                // Unknown path (e.g. a server-supplied notification link):
                // show a friendly page instead of a blank black screen.
                return MaterialPageRoute(
                  settings: effectiveSettings,
                  builder: (_) => const _RouteNotFoundScreen(),
                );
            }
          },
        );
      },
    );
  }
}

/// Shows the animated splash until (a) the animation completes, (b)
/// LocaleProvider has finished its first load, AND (c) — if a user is
/// logged in — PrefsProvider has finished its first load too. There is no
/// separate loading/spinner screen: the splash simply holds (it already
/// breathes gently while waiting) until everything the next screen needs
/// is ready, then swaps straight to it.
class _BootGate extends StatefulWidget {
  const _BootGate(
      {required this.child,
      required this.authenticated,
      required this.accountId});
  final Widget child;
  final bool authenticated;
  final int? accountId;

  @override
  State<_BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<_BootGate> {
  @override
  void didUpdateWidget(covariant _BootGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Signing out and signing in again must fetch the account's own prefs.
    // Clear previous state after this frame, not in build(). This also
    // discards any in-flight result from the preceding account.
    if (oldWidget.accountId != widget.accountId) {
      final accountId = widget.accountId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.accountId != accountId) return;
        final prefs = context.read<PrefsProvider>();
        prefs.resetForAccount(accountId);
        if (accountId != null) prefs.load(userId: accountId);
      });
    }
  }

  bool _animationDone = false;
  bool _splashDone = false;
  bool _initCalled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initCalled && mounted) {
        _initCalled = true;
        context.read<LocaleProvider>().init();
        if (widget.authenticated) {
          context.read<PrefsProvider>().load(userId: widget.accountId);
        }
        // The chat socket carries general notification events too (see
        // ChatProvider.onNotification) — bridge it to the bell's provider
        // so the unread count updates live instead of only on cold start.
        final chat = context.read<ChatProvider>();
        final notifications = context.read<NotificationProvider>();
        chat.onNotification = () => notifications.refreshCount();

        // Home-screen icon badge — total of chat unread + general
        // notifications, kept in sync with both providers for the rest of
        // the app's lifetime (this widget lives as long as the app does).
        void updateBadge() {
          unawaited(AppBadgeService.update(
              chat.unreadCount + notifications.unreadCount));
        }

        chat.addListener(updateBadge);
        notifications.addListener(updateBadge);
        updateBadge();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final prefs = context.watch<PrefsProvider>();
    // A user who just signed in this session (past the initial boot) may
    // not have had prefs loaded yet either — fire it off the same way,
    // idempotently (PrefsProvider.load() no-ops once loaded or in flight).
    if (widget.authenticated &&
        !prefs.loadedForAccount(widget.accountId) &&
        !prefs.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.authenticated &&
            !prefs.loadedForAccount(widget.accountId) &&
            !prefs.loading) {
          prefs.load(userId: widget.accountId);
        }
      });
    }
    final ready = !locale.loading &&
        (!widget.authenticated || prefs.loadedForAccount(widget.accountId));

    // One-way latch: once we've left the splash for real content, never
    // show it again, no matter how `ready` fluctuates later (e.g. a user
    // who signs in mid-session and needs a fresh, separate prefs load —
    // that must NOT replay the splash's entrance animation from scratch).
    if (!_splashDone && _animationDone && ready) {
      _splashDone = true;
    }
    debugPrint(
        'AUTHGATE: _BootGateState.build() — splashDone=$_splashDone ready=$ready');

    if (_splashDone) {
      return KeyedSubtree(
        key: const ValueKey('home'),
        child: widget.child,
      );
    }
    return SplashScreen(
      key: const ValueKey('splash'),
      holdUntilReady: !ready,
      onAnimationComplete: () {
        if (mounted) setState(() => _animationDone = true);
      },
    );
  }
}

/// Shown when a route name is not known to the app (for example an old or
/// web-only notification link). Keeps the user in the app with a way back.
class _RouteNotFoundScreen extends StatelessWidget {
  const _RouteNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off_rounded,
                  size: 56, color: theme.colorScheme.outline),
              const SizedBox(height: 16),
              Text(
                ar
                    ? 'هذه الصفحة غير متاحة في التطبيق'
                    : 'This page is not available in the app',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(ar ? 'رجوع' : 'Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
