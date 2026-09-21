import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'core/api/api_client.dart';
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
import 'providers/speaking_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/app_settings_provider.dart';
import 'providers/social_provider.dart';
import 'providers/push_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/payment_provider.dart';
import 'providers/legal_provider.dart';
import 'providers/gamification_provider.dart';
import 'providers/health_provider.dart';
import 'providers/layout_provider.dart';
import 'providers/learn_path_provider.dart';
import 'providers/learning_provider.dart';
import 'providers/point_provider.dart';
import 'providers/task_provider.dart';
import 'providers/widget_provider.dart';
import 'providers/win_provider.dart';
import 'core/audio/sound_service.dart';
import 'core/push/firebase_service.dart' as fb_service;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with options from plist
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print('Firebase init error: $e');
  }

  final prefs = await SharedPreferences.getInstance();
  final apiClient = ApiClient(prefs);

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
        ChangeNotifierProvider(create: (_) => AuthProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => WidgetProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => TaskProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => HealthProvider()),
        ChangeNotifierProvider(create: (_) => PointProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => WinProvider()),
        ChangeNotifierProvider(create: (_) => LayoutProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => LearningProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => GamificationProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LearnPathProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => ContentProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PracticeProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PrefsProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LeagueProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => RadioProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => SideQuestProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => ProfileProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => SchoolProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => SpeakingProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LocaleProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider(prefs)),
        ChangeNotifierProvider(create: (_) => SocialProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PushProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => ChatProvider(apiClient, prefs)),
        ChangeNotifierProvider(create: (_) => NotificationProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => PaymentProvider(apiClient)),
        ChangeNotifierProvider(create: (_) => LegalProvider(apiClient)),
      ],
      child: const DaybookApp(),
    ),
  );
}