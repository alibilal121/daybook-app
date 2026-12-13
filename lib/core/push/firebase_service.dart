import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'web_service_worker_stub.dart'
    if (dart.library.html) 'web_service_worker.dart';

import '../../firebase_options.dart';
import '../../providers/push_provider.dart';

/// Handles Firebase initialization + FCM permission + token retrieval.
class FirebaseService {
  static bool _initialized = false;
  static Future<void>? _initializing;

  /// Initialize once, including when login and push registration race.
  static Future<void> init() => _initializing ??= _initOnce();

  static Future<void> _initOnce() async {
    if (!DefaultFirebaseOptions.configured) return;
    try {
      if (kIsWeb && DefaultFirebaseOptions.webWorkerConfigured) {
        try {
          final base = Uri.base.path.replaceAll(RegExp(r'/$'), '');
          await registerServiceWorker('$base/firebase-messaging-sw.js');
        } catch (e) {
          debugPrint('Service worker registration error: $e');
        }
      }

      // A plist-configured iOS app can already have [DEFAULT] registered.
      // Reuse it instead of trying to configure the same native app twice.
      try {
        Firebase.app();
      } on FirebaseException catch (e) {
        if (e.code != 'no-app') rethrow;
        try {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        } on FirebaseException catch (e) {
          // Some iOS setups initialize the native default while the Dart
          // plugin is attaching. This is benign if the default is readable.
          if (e.code != 'duplicate-app') rethrow;
          Firebase.app();
        }
      }
      _initialized = true;
      debugPrint('Firebase ready');
    } catch (e) {
      _initializing = null;
      debugPrint('Firebase initialization failed: $e');
      rethrow;
    }
  }

  /// Request notification permission (web + iOS).
  /// Returns the FCM token if granted, otherwise null.
  static Future<String?> requestPermissionAndGetToken() async {
    if (!_initialized) await init();
    if (!_initialized) return null;

    try {
      final messaging = FirebaseMessaging.instance;

      // Request permission
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Notification permission denied');
        return null;
      }

      // On iOS, requestPermission() being granted doesn't mean the device's
      // APNs token has actually arrived yet — that's a separate async round
      // trip to Apple's push service. Calling getToken() before it lands
      // throws apns-token-not-set. Wait briefly, then defer FCM registration
      // if Apple has not supplied its token yet.
      if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
        String? apnsToken;
        for (var i = 0; i < 20; i++) {
          apnsToken = await messaging.getAPNSToken();
          if (apnsToken != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        if (apnsToken == null) {
          debugPrint(
              'Apple push registration is still pending; token request deferred.');
          return null;
        }
      }

      // For web: get the FCM token using the VAPID key
      final token = await messaging.getToken(
        vapidKey: kIsWeb && DefaultFirebaseOptions.vapidKey.isNotEmpty
            ? DefaultFirebaseOptions.vapidKey
            : null,
      );

      return token;
    } catch (e) {
      debugPrint('Token request error: $e');
      return null;
    }
  }

  /// Listen for FCM token refreshes.
  static void onTokenRefresh(void Function(String token) callback) {
    if (!_initialized) return;
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      debugPrint('🔄 FCM token refreshed');
      callback(token);
    });
  }

  /// Foreground message handler.
  static void onForegroundMessage(void Function(RemoteMessage) callback) {
    if (!_initialized) return;
    FirebaseMessaging.onMessage.listen(callback);
  }

  /// Background tap handler (returned to app).
  static void onMessageOpenedApp(void Function(RemoteMessage) callback) {
    if (!_initialized) return;
    FirebaseMessaging.onMessageOpenedApp.listen(callback);
  }

  /// Wire FCM tap handlers. Call after Firebase.initializeApp.
  static Future<void> wireNotificationTapHandlers() async {
    if (!_initialized) return;
    try {
      // User tapped a notification while app was in background
      FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        try {
          final data = Map<String, dynamic>.from(msg.data);
          PushProvider.handleNotificationTap(data);
        } catch (_) {}
      });

      // App opened from terminated state via notification tap
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        try {
          final data = Map<String, dynamic>.from(initial.data);
          PushProvider.handleNotificationTap(data);
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('wireNotificationTapHandlers: $e');
    }
  }
}
