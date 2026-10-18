import 'core/navigation/route_aliases.dart';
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

part 'app_route_factory.part.dart';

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
          onGenerateRoute: generateAppRoute,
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
                    : context.t('ui.this_page_is_not_available_in_the_app'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(ar ? 'رجوع' : context.t('lesson.goBack')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
