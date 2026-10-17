import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// Secure bearer-token storage with a synchronous in-memory read for Dio and
/// Socket.IO. [initialize] must complete before the first authenticated call.
class SessionTokenStore {
  SessionTokenStore._();

  static final SessionTokenStore instance = SessionTokenStore._();
  static const _storageKey = 'erydu_session_token_v1';
  static const _signedOutKey = 'erydu_session_signed_out_locally';

  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  String? _token;
  String? get token => _token;

  // Native secure-storage operations must be ordered. Otherwise a slow
  // logout delete can erase a newer login's token from the Keychain.
  Future<void> _storageTail = Future<void>.value();
  int _changeVersion = 0;

  Future<void> _serialize(Future<void> Function() operation) {
    final next = _storageTail.then((_) => operation());
    _storageTail =
        next.then<void>((_) {}, onError: (Object error, StackTrace stack) {});
    return next;
  }

  /// Migrate only after the native secure write succeeds. A failed write
  /// leaves the old preference intact, avoiding an irreversible sign-out.
  Future<void> initialize(SharedPreferences prefs) async {
    // If native deletion failed at logout, never restore that old token.
    if (prefs.getBool(_signedOutKey) == true) {
      _token = null;
      await prefs.remove(AppConfig.tokenKey);
      try {
        await _secure.delete(key: _storageKey);
        await prefs.remove(_signedOutKey);
      } catch (_) {
        // Keep the revocation marker for a later startup.
      }
      return;
    }
    final secured = await _secure.read(key: _storageKey);
    final legacy = prefs.getString(AppConfig.tokenKey);
    if (secured != null && secured.isNotEmpty) {
      _token = secured;
    } else if (legacy != null && legacy.isNotEmpty) {
      await _secure.write(key: _storageKey, value: legacy);
      _token = legacy;
    } else {
      _token = null;
    }
    if (legacy != null) {
      await prefs.remove(AppConfig.tokenKey);
    }
  }

  Future<void> save(String token) {
    final version = ++_changeVersion;
    return _serialize(() async {
      await _secure.write(key: _storageKey, value: token);
      if (version == _changeVersion) _token = token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConfig.tokenKey);
      await prefs.remove(_signedOutKey);
    });
  }

  /// Invalidate outgoing requests immediately; serialize persistent cleanup.
  Future<void> clear() {
    ++_changeVersion;
    _token = null;
    return _serialize(() async {
      final prefs = await SharedPreferences.getInstance();
      // Keep a crash-safe marker until the native deletion succeeds.
      await prefs.setBool(_signedOutKey, true);
      await _secure.delete(key: _storageKey);
      await prefs.remove(_signedOutKey);
    });
  }

  /// A 401 for an older request must not sign out a newer session.
  Future<bool> clearIfCurrent(String? rejectedToken) async {
    if (rejectedToken == null ||
        rejectedToken.isEmpty ||
        _token != rejectedToken) {
      return false;
    }
    try {
      await clear();
    } catch (_) {
      // The in-memory token is already invalidated. The persistent marker
      // prevents restoration even if the Keychain is temporarily unavailable.
    }
    return true;
  }
}
