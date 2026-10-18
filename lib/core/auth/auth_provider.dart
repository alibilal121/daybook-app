import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user.dart';
import '../api/api_client.dart';
import '../api/api_exception.dart';
import 'social_auth_service.dart';
import 'two_fa_service.dart';
import 'session_token_store.dart';

/// Why a 2FA verification attempt failed, so the UI can show a message that
/// actually matches the cause instead of one generic string for everything.
enum TwoFAErrorKind { invalidCode, network }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._prefs) {
    _api.onUnauthorized = _handleUnauthorized;
    _loadUser();
  }
  final ApiClient _api;
  final SharedPreferences _prefs;

  /// Injected by app composition; unregisters before credentials vanish.
  Future<void> Function()? onBeforeLogout;

  /// Closes active connections and removes account-bound in-memory state.
  Future<void> Function()? onSessionEnded;

  User? _user;
  bool _isLoading = false;
  String? _pending2FAToken;
  TwoFAErrorKind? _last2FAError;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get pending2FAToken => _pending2FAToken;
  TwoFAErrorKind? get last2FAError => _last2FAError;

  /// Called by [ApiClient] whenever a request comes back 401 and the cached
  /// token/user have just been cleared. If we still think we're logged in,
  /// drop that stale in-memory state too so the AuthGate redirects to the
  /// login screen instead of leaving a broken authenticated-looking UI up
  /// with a token that no longer works.
  void _handleUnauthorized() {
    if (_user == null) return;
    _user = null;
    _pending2FAToken = null;
    final cleanup = onSessionEnded?.call();
    if (cleanup != null) {
      unawaited(cleanup.catchError((Object error) {
        debugPrint('Session cleanup failed: $error');
      }));
    }
    notifyListeners();
  }

  void _loadUser() {
    // Cached profile information alone is not a valid signed-in session.
    if (SessionTokenStore.instance.token == null) return;
    try {
      final userJson = _prefs.getString('user');
      if (userJson != null && userJson.isNotEmpty) {
        final decoded = json.decode(userJson);
        if (decoded is Map) {
          _user = User.fromJson(Map<String, dynamic>.from(decoded));
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error loading user: $e');
      _prefs.remove('user');
      unawaited(SessionTokenStore.instance.clear().catchError((Object e) {
        debugPrint('Could not invalidate malformed session: ${e.runtimeType}');
      }));
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _api.post('/users/login', data: {
        'email': email,
        'password': password,
      });

      // ── 2FA branch — server returns 202 when TOTP is required ──
      final statusCode = response.statusCode ?? 200;
      final rdata = response.data;
      if (statusCode == 202 && rdata is Map && rdata['requires2FA'] == true) {
        _pending2FAToken = rdata['tempToken']?.toString();
        _isLoading = false;
        notifyListeners();
        return false;
      }
      // ── /2FA ──

      final data = response.data;

      debugPrint(
          'LOGIN: response keys = ${data is Map ? data.keys.toList() : data.runtimeType}, '
          'bodyBytes=${response.headers.value('content-length')}');

      // Safe check for token
      final token = data['token'];
      if (token == null || token is! String || token.isEmpty) {
        debugPrint(
            'Login failed: no token in response (token type=${token.runtimeType})');
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Safe check for user
      final userData = data['user'];
      if (userData == null || userData is! Map) {
        debugPrint(
            'Login failed: no user in response (user type=${userData.runtimeType})');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      debugPrint('LOGIN: user keys/types = '
          '${userData.map((k, v) => MapEntry(k, v.runtimeType))}');

      // Store token first
      debugPrint('LOGIN_MID: about to save token');
      await SessionTokenStore.instance.save(token);
      debugPrint('LOGIN_MID: token saved');

      // Create user (email is optional, add it if provided)
      final userMap = Map<String, dynamic>.from(userData);
      if (!userMap.containsKey('email') || userMap['email'] == null) {
        userMap['email'] = email; // Use the email from login
      }

      debugPrint('LOGIN_MID: about to save user');
      await _prefs.setString('user', json.encode(userMap));
      debugPrint('LOGIN_MID: user saved');

      _user = User.fromJson(userMap);
      _isLoading = false;
      debugPrint('LOGIN_TAIL: isAuth=$isAuthenticated, isLoading=$_isLoading');
      notifyListeners();
      debugPrint('LOGIN_TAIL: notify returned');
      return true;
    } catch (e) {
      debugPrint('Login error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String username, String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _api.post('/users/register', data: {
        'username': username,
        'email': email,
        'password': password,
      });

      final data = response.data;

      // Safe check for token
      final token = data['token'];
      if (token == null || token is! String || token.isEmpty) {
        debugPrint('Register failed: no token in response');
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Safe check for user
      final userData = data['user'];
      if (userData == null || userData is! Map) {
        debugPrint('Register failed: no user in response');
        _isLoading = false;
        notifyListeners();
        return false;
      }

      debugPrint('LOGIN_MID: about to save token');
      await SessionTokenStore.instance.save(token);
      debugPrint('LOGIN_MID: token saved');

      final userMap = Map<String, dynamic>.from(userData);
      if (!userMap.containsKey('email') || userMap['email'] == null) {
        userMap['email'] = email;
      }

      debugPrint('LOGIN_MID: about to save user');
      await _prefs.setString('user', json.encode(userMap));
      debugPrint('LOGIN_MID: user saved');

      _user = User.fromJson(userMap);
      _isLoading = false;
      debugPrint('LOGIN: about to notifyListeners() — '
          'isAuthenticated will be ${_user != null}');
      notifyListeners();
      debugPrint('LOGIN: notifyListeners() returned');
      return true;
    } catch (e) {
      debugPrint('Register error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await onBeforeLogout?.call();
    } catch (error) {
      debugPrint('Pre-logout cleanup failed: $error');
    }
    try {
      await SessionTokenStore.instance.clear();
    } catch (error) {
      debugPrint('Secure token deletion deferred: ${error.runtimeType}');
    }
    await _prefs.remove('user');
    _user = null;
    _pending2FAToken = null;
    try {
      await onSessionEnded?.call();
    } catch (error) {
      debugPrint('Session cleanup failed: $error');
    }
    notifyListeners();
  }

  /// Replace the local user object + persist. Used after account actions
  /// (e.g. cancel pending deletion) so the UI updates without a full reload.
  Future<void> updateUser(User user) async {
    _user = user;
    await _prefs.setString('user', json.encode(user.toJson()));
    notifyListeners();
  }

  // ── Social sign-in ───────────────────────────────
  late final SocialAuthService _social = SocialAuthService(_api);

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      final idToken = await _social.getGoogleIdToken();
      final res = await _api.post('/auth/google', data: {'idToken': idToken});
      return await _persistAuthFromResponse(res.data);
    } catch (e) {
      debugPrint('loginWithGoogle: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithApple() async {
    _isLoading = true;
    notifyListeners();
    try {
      final payload = await _social.getAppleIdentityToken();
      final res = await _api.post('/auth/apple', data: {
        'identityToken': payload.identityToken,
        'firstName': payload.firstName,
        'lastName': payload.lastName,
      });
      return await _persistAuthFromResponse(res.data);
    } catch (e) {
      debugPrint('loginWithApple: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _persistAuthFromResponse(dynamic data) async {
    if (data is! Map) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
    // Google/Apple account with 2FA on: the server answers 202 with a
    // temp token, exactly like password login. The caller shows the
    // 2FA sheet when pending2FAToken is set.
    if (data['requires2FA'] == true) {
      _pending2FAToken = data['tempToken']?.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
    final token = data['token'];
    final user = data['user'];
    if (token is! String || token.isEmpty || user is! Map) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
    final newUser = User.fromJson(Map<String, dynamic>.from(user));
    // Persist before flipping _user/notifying so the very next API call
    // reads a token that's actually there (see verify2FA for the same fix).
    await SessionTokenStore.instance.save(token);
    await _prefs.setString('user', json.encode(newUser.toJson()));
    _user = newUser;
    _isLoading = false;
    notifyListeners();
    return true;
  }

  late final TwoFAService _twoFA = TwoFAService(_api);

  /// Called after login() returns and pending2FAToken is set.
  ///
  /// On failure, [last2FAError] is set so the caller can tell a rejected
  /// code apart from a network/server failure instead of showing one
  /// generic message for both.
  Future<bool> verify2FA(String code, {bool useBackup = false}) async {
    final tempToken = _pending2FAToken;
    if (tempToken == null) return false;
    _isLoading = true;
    _last2FAError = null;
    notifyListeners();
    try {
      final data = await _twoFA.verifyLogin(
        tempToken,
        code,
        useBackup: useBackup,
      );
      if (data == null) {
        _last2FAError = TwoFAErrorKind.invalidCode;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      final token = data['token'];
      final user = data['user'];
      if (token is! String || user is! Map) {
        _last2FAError = TwoFAErrorKind.invalidCode;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      final u = User.fromJson(Map<String, dynamic>.from(user));
      // Persist before flipping _user/notifying so the very next API call
      // (dashboard load, sync, etc.) reads a token that's actually there.
      debugPrint('LOGIN_MID: about to save token');
      await SessionTokenStore.instance.save(token);
      debugPrint('LOGIN_MID: token saved');
      await _prefs.setString('user', json.encode(u.toJson()));
      _user = u;
      _pending2FAToken = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      debugPrint('verify2FA: $e');
      _last2FAError =
          e.isNetwork ? TwoFAErrorKind.network : TwoFAErrorKind.invalidCode;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('verify2FA: $e');
      _last2FAError = TwoFAErrorKind.network;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void cancel2FA() {
    _pending2FAToken = null;
    notifyListeners();
  }
}
