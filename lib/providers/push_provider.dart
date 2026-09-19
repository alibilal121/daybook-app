import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/push/firebase_service.dart';

class PushProvider extends ChangeNotifier {
  final ApiClient api;
  final SharedPreferences prefs;

  PushProvider(this.api, this.prefs);

  String? _token;
  bool _registered = false;
  bool _loading = false;

  String? get token => _token;
  bool get registered => _registered;
  bool get loading => _loading;

  static const _tokenKey = 'fcm_token';
  static const _registeredKey = 'fcm_registered';

  /// Called on login (and on app start if already logged in).
  Future<void> registerDevice() async {
    _loading = true;
    notifyListeners();

    try {
      await FirebaseService.init();

      final token = await FirebaseService.requestPermissionAndGetToken();
      if (token == null) {
        _loading = false;
        notifyListeners();
        return;
      }

      _token = token;

      // Send to backend
      try {
        await api.post('/learning/push/register', data: {
          'token': token,
          'platform': kIsWeb ? 'web' : 'mobile',
          'deviceInfo': kIsWeb ? 'Web' : 'Mobile',
        });
        _registered = true;
        await prefs.setString(_tokenKey, token);
        await prefs.setBool(_registeredKey, true);
        debugPrint('✅ Push token registered with backend');
      } catch (e) {
        debugPrint('Push register error: $e');
        _registered = false;
      }

      // Listen for token refresh
      FirebaseService.onTokenRefresh((newToken) async {
        _token = newToken;
        try {
          await api.post('/learning/push/register', data: {
            'token': newToken,
            'platform': kIsWeb ? 'web' : 'mobile',
          });
          await prefs.setString(_tokenKey, newToken);
        } catch (_) {}
      });

      // Foreground message handler
      FirebaseService.onForegroundMessage((message) {
        debugPrint('📬 Foreground push: ${message.notification?.title}');
        // You could show a snackbar here
      });
    } catch (e) {
      debugPrint('Push setup error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Called on logout.
  Future<void> unregisterDevice() async {
    final token = _token ?? prefs.getString(_tokenKey);
    if (token == null) return;

    try {
      await api.post('/learning/push/unregister', data: {'token': token});
      await prefs.remove(_tokenKey);
      await prefs.remove(_registeredKey);
      _token = null;
      _registered = false;
      notifyListeners();
      debugPrint('✅ Push token unregistered');
    } catch (e) {
      debugPrint('Push unregister error: $e');
    }
  }

  /// Called when the user taps a push notification. Routes to the target screen.
  static void handleNotificationTap(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString();
    final convId = int.tryParse(data['conversationId']?.toString() ?? '');
    final msgId = int.tryParse(data['messageId']?.toString() ?? '');

    if (type == 'chat' && convId != null) {
      _pendingChatRoute = {'conversationId': convId, 'messageId': msgId};
      _flushPendingRoute();
    }
  }

  static Map<String, dynamic>? _pendingChatRoute;
  static GlobalKey<NavigatorState>? _navKey;

  static void attachNavigator(GlobalKey<NavigatorState> key) {
    _navKey = key;
    _flushPendingRoute();
  }

  static void _flushPendingRoute() {
    final nav = _navKey?.currentState;
    final route = _pendingChatRoute;
    if (nav == null || route == null) return;
    _pendingChatRoute = null;
    nav.pushNamed('/chat/thread', arguments: route);
  }
}
