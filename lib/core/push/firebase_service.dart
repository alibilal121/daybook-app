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

  /// Call once at app startup.
  static Future<void> init() async {
    if (_initialized) return;

    try {
      // Register the FCM service worker on web
      if (kIsWeb) {
        try {
          // The path is relative to the base-href.
          // For local dev (base '/') it's /firebase-messaging-sw.js
          // For deploy (base '/app/') it's /app/firebase-messaging-sw.js
          final base = Uri.base.path.replaceAll(RegExp(r'/$'), '');
          final swPath = '$base/firebase-messaging-sw.js';
          // ignore: avoid_web_libraries_in_flutter
          await registerServiceWorker(swPath);
          debugPrint('🔧 Service worker registered: $swPath');
        } catch (e) {
          debugPrint('Service worker registration error: $e');
        }
      }

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      debugPrint('🔥 Firebase initialized');
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }
  }

  /// Request notification permission (web + iOS).
  /// Returns the FCM token if granted, otherwise null.
  static Future<String?> requestPermissionAndGetToken() async {
    if (!_initialized) await init();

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
      // throws apns-token-not-set. Poll briefly for it; on the Simulator
      // (which never gets a real APNs token) this just times out and falls
      // through, same as before.
      if (!kIsWeb && Platform.isIOS) {
        for (var i = 0; i < 10; i++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      // For web: get the FCM token using the VAPID key
      final token = await messaging.getToken(
        vapidKey: kIsWeb
            ? 'BMnJZBGrF66OtsO_Y3P0yw-r6200exIoi-QwkI7rWjwJGQcW-emwrAg93KuCMZVqPtbRMqskmP3GRMVO_7Pd3CQ'
            : null,
      );

      debugPrint('📱 FCM token: ${token?.substring(0, 20)}...');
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
