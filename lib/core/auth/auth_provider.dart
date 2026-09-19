import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/user.dart';
import '../api/api_client.dart';
import 'social_auth_service.dart';
import 'two_fa_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._prefs) {
    _loadUser();
  }
  final ApiClient _api;
  final SharedPreferences _prefs;
  User? _user;
  bool _isLoading = false;
  String? _pending2FAToken;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get pending2FAToken => _pending2FAToken;

  void _loadUser() {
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
      _prefs.remove('token');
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

      // Safe check for token
      final token = data['token'];
      if (token == null || token is! String || token.isEmpty) {
        debugPrint('Login failed: no token in response');
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Safe check for user
      final userData = data['user'];
      if (userData == null || userData is! Map) {
        debugPrint('Login failed: no user in response');
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Store token first
      await _prefs.setString('token', token);

      // Create user (email is optional, add it if provided)
      final userMap = Map<String, dynamic>.from(userData);
      if (!userMap.containsKey('email') || userMap['email'] == null) {
        userMap['email'] = email; // Use the email from login
      }

      await _prefs.setString('user', json.encode(userMap));

      _user = User.fromJson(userMap);
      _isLoading = false;
      notifyListeners();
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

      await _prefs.setString('token', token);

      final userMap = Map<String, dynamic>.from(userData);
      if (!userMap.containsKey('email') || userMap['email'] == null) {
        userMap['email'] = email;
      }

      await _prefs.setString('user', json.encode(userMap));

      _user = User.fromJson(userMap);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Register error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void logout() async {
    await _prefs.remove('token');
    await _prefs.remove('user');
    _user = null;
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
      return _persistAuthFromResponse(res.data);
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
      return _persistAuthFromResponse(res.data);
    } catch (e) {
      debugPrint('loginWithApple: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  bool _persistAuthFromResponse(dynamic data) {
    if (data is! Map) {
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
    _prefs.setString('token', token);
    _prefs.setString('user', json.encode(newUser.toJson()));
    _user = newUser;
    _isLoading = false;
    notifyListeners();
    return true;
  }

  late final TwoFAService _twoFA = TwoFAService(_api);

  /// Called after login() returns and pending2FAToken is set.
  Future<bool> verify2FA(String code, {bool useBackup = false}) async {
    final tempToken = _pending2FAToken;
    if (tempToken == null) return false;
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _twoFA.verifyLogin(
        tempToken,
        code,
        useBackup: useBackup,
      );
      if (data == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }
      final token = data['token'];
      final user = data['user'];
      if (token is! String || user is! Map) {
        _isLoading = false;
        notifyListeners();
        return false;
      }
      final u = User.fromJson(Map<String, dynamic>.from(user));
      _prefs.setString('token', token);
      _prefs.setString('user', json.encode(u.toJson()));
      _user = u;
      _pending2FAToken = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('verify2FA: $e');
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
