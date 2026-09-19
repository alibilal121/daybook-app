import 'package:shared_preferences/shared_preferences.dart';

/// Reads the auth token from whatever storage the app already uses.
/// Adjust the key names if yours differ.
class TokenBridge {
  static const _keys = ['auth_token', 'token', 'access_token', 'jwt'];

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in _keys) {
      final v = prefs.getString(k);
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }
}
