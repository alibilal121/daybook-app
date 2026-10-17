import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/auth/session_token_store.dart';
import '../core/push/firebase_service.dart';

class PushProvider extends ChangeNotifier {
  final ApiClient api;
  final SharedPreferences prefs;

  PushProvider(this.api, this.prefs);

  String? _token;
  bool _registered = false;
  bool _loading = false;
  int _sessionGeneration = 0;

  String? get token => _token;
  bool get registered => _registered;
  bool get loading => _loading;

  static const _tokenKey = 'fcm_token';
  static const _registeredKey = 'fcm_registered';

  /// Called on login (and on app start if already logged in).
  Future<void> registerDevice() async {
    final generation = _sessionGeneration;
    if (SessionTokenStore.instance.token == null) {
      return;
    }
    _loading = true;
    notifyListeners();

    try {
      await FirebaseService.init();

      final token = await FirebaseService.requestPermissionAndGetToken();
      if (generation != _sessionGeneration ||
          SessionTokenStore.instance.token == null) {
        return;
      }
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
        if (generation != _sessionGeneration ||
            SessionTokenStore.instance.token == null) {
          return;
        }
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
        if (generation != _sessionGeneration ||
            SessionTokenStore.instance.token == null) {
          return;
        }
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
      if (generation == _sessionGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Drop account-bound UI and force registration for the next account.
  /// Never route an old notification into a freshly signed-in session.
  void clearSession() {
    _sessionGeneration++;
    _registered = false;
    _loading = false;
    _token = null;
    _pendingChatRoute = null;
    notifyListeners();
  }

  /// Called while the old session is still authenticated.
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
      _pendingChatRoute = {'chatId': convId, 'messageId': msgId};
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
    if (SessionTokenStore.instance.token == null) {
      _pendingChatRoute = null;
      return;
    }
    final nav = _navKey?.currentState;
    final route = _pendingChatRoute;
    if (nav == null || route == null) return;
    _pendingChatRoute = null;
    nav.pushNamed('/chat/thread', arguments: route);
  }
}
