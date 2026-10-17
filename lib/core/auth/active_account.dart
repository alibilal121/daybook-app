import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'session_token_store.dart';

/// Identifies the signed-in owner of local offline operations.
class ActiveAccount {
  ActiveAccount._();
  static Future<int?> userId() async {
    final prefs = await SharedPreferences.getInstance();
    if (SessionTokenStore.instance.token?.isEmpty ?? true) return null;
    try {
      final user = jsonDecode(prefs.getString('user') ?? '');
      if (user is! Map) return null;
      final value = user['id'];
      final id = value is int
          ? value
          : value is num
              ? value.toInt()
              : value is String
                  ? int.tryParse(value)
                  : null;
      return id != null && id > 0 ? id : null;
    } catch (_) {}
    return null;
  }
}
