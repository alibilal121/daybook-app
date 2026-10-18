import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../auth/active_account.dart';
import '../auth/session_token_store.dart';

/// Small navigation/answer snapshots. Content downloads stay in SQLite.
/// Never adopt another account's snapshot or save a response after logout.
class AccountSnapshotCache {
  static Future<dynamic> read(String key) async {
    try {
      final token = SessionTokenStore.instance.token;
      final owner = await ActiveAccount.userId();
      if (owner == null) return null;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('offline_snapshot_v1:$owner:$key');
      if (token != SessionTokenStore.instance.token) return null;
      return raw == null ? null : jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String key, dynamic value,
      {required String? expectedToken}) async {
    try {
      final owner = await ActiveAccount.userId();
      if (owner == null ||
          expectedToken == null ||
          SessionTokenStore.instance.token != expectedToken) {
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      if (SessionTokenStore.instance.token != expectedToken) {
        return;
      }
      await prefs.setString(
          'offline_snapshot_v1:$owner:$key', jsonEncode(value));
    } catch (_) {
      // Optional caching must not turn a successful live read into an error.
    }
  }
}
