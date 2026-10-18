import 'providers/auto_steps_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/auth/session_token_store.dart';
import 'core/network/connectivity_service.dart';
import 'core/rewards/rewards_service.dart';
import 'core/api/extra_api.dart';
import 'core/auth/auth_provider.dart';
import 'providers/content_provider.dart';
import 'providers/practice_provider.dart';
import 'providers/prefs_provider.dart';
import 'providers/league_provider.dart';
import 'providers/radio_provider.dart';
import 'providers/side_quest_provider.dart';
import 'providers/profile_provider.dart';
import 'features/school/providers/school_provider.dart';
import 'features/school/services/school_api.dart';
import 'features/school/services/lesson_download_manager.dart';
import 'providers/speaking_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/app_settings_provider.dart';
import 'providers/social_provider.dart';
import 'providers/push_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/payment_provider.dart';
import 'providers/pro_provider.dart';
import 'providers/legal_provider.dart';
import 'providers/gamification_provider.dart';
import 'providers/health_provider.dart';
import 'providers/layout_provider.dart';
import 'providers/learn_path_provider.dart';
import 'providers/learning_provider.dart';
import 'screens/learning/services/course_download_manager.dart';
import 'screens/learning/services/learning_repository.dart';
import 'providers/point_provider.dart';
import 'providers/task_provider.dart';
import 'providers/widget_provider.dart';
import 'providers/win_provider.dart';
import 'core/audio/sound_service.dart';
import 'core/push/firebase_service.dart' as fb_service;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // debugPrint still writes to the device log in release builds, and many

  // calls log API payloads and chat messages. Silence it outside debug.
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};

  // All Firebase consumers share one guarded initialization pathway.
  // Push must not prevent the entire app from starting when FCM is offline
  // or the local Firebase configuration needs attention.
  try {
    await fb_service.FirebaseService.init();
  } catch (e) {
    debugPrint('Firebase startup deferred: $e');
  }

  // Warm the shared rewards config — one table rules every XP value.
  await RewardsService.instance.warmUp();

  final prefs = await SharedPreferences.getInstance();
  try {
    await SessionTokenStore.instance.initialize(prefs);
  } catch (error) {
    // Never fall back to saving bearer credentials in ordinary preferences.
    // The login screen remains available if the native keychain is locked.
    debugPrint('Secure session storage unavailable: ${error.runtimeType}');
  }
  final apiClient = ApiClient(prefs);
  final connectivity = ConnectivityService();
  final chatProvider = ChatProvider(apiClient, prefs, connectivity);
  final authProvider = AuthProvider(apiClient, prefs);
  LearningProvider? learningProvider;
  SchoolProvider? schoolProvider;
  PushProvider? pushProvider;
  NotificationProvider? notificationProvider;
  authProvider.onBeforeLogout = () async {
    // Best-effort unregistration while the old token can still authorize it.
    await pushProvider?.unregisterDevice().timeout(const Duration(seconds: 4));
  };
  authProvider.onSessionEnded = () async {
    await chatProvider.endSession();
    pushProvider?.clearSession();
    notificationProvider?.clearSession();
    learningProvider?.clear();
    schoolProvider?.clearSession();
  };

  // Preload sound effects (non-blocking)
  SoundService.preload();

  // Wire notification tap handlers
  fb_service.FirebaseService.wireNotificationTapHandlers();

  runApp(
    MultiProvider(
      providers: [
        Provider<SharedPreferences>.value(value: prefs),
        Provider<ApiClient>.value(value: apiClient),
        Provider<ExtraApi>(create: (_) => ExtraApi(apiClient)),
        ChangeNotifierProvider<ConnectivityService>(
            create: (_) => connectivity),
        ChangeNotifierProvider<AuthProvider>(create: (_) => authProvider),
        ChangeNotifierProvider(create: (_) => WidgetProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => TaskProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => HealthProvider()),
        ChangeNotifierProvider(
            create: (_) => AutoStepsProvider(apiClient, prefs)..init()),
        ChangeNotifierProvider(create: (_) => PointProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => WinProvider()),
        ChangeNotifierProvider(create: (_) => LayoutProvider(apiClient, prefs)),
        ChangeNotifierProvider(
          create: (ctx) => learningProvider =
              LearningProvider(apiClient, ctx.read<ConnectivityService>()),
        ),
        ChangeNotifierProvider(
          create: (ctx) => CourseDownloadManager(
            apiClient,
            LearningRepository(apiClient),
            ctx.read<ConnectivityService>(),
          ),
        ),
        ChangeNotifierProvider(create: (_) => GamificationProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LearnPathProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => ContentProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PracticeProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PrefsProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LeagueProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => RadioProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => SideQuestProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => ProfileProvider(apiClient)),
        ChangeNotifierProvider(
          create: (ctx) => schoolProvider =
              SchoolProvider(apiClient, ctx.read<ConnectivityService>()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              LessonDownloadManager(SchoolApi(apiClient), connectivity),
        ),
        ChangeNotifierProvider(create: (_) => SpeakingProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LocaleProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider(prefs)),
        ChangeNotifierProvider(create: (_) => SocialProvider(apiClient)),
        ChangeNotifierProvider(
            create: (_) => pushProvider = PushProvider(apiClient, prefs)),
        ChangeNotifierProvider<ChatProvider>(create: (_) => chatProvider),
        ChangeNotifierProvider(
            create: (_) =>
                notificationProvider = NotificationProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PaymentProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => ProProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LegalProvider(apiClient)),
      ],
      child: const DaybookApp(),
    ),
  );
}
