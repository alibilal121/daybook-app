import '../../../core/auth/session_token_store.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A bounded, user-scoped offline capability issued after a server-side Pro
/// check. This is not DRM: downloaded device files can be copied outside the
/// app, but the School UI does not expose cached lessons after the lease ends.
class SchoolOfflineAccess {
  SchoolOfflineAccess._();

  static Future<String?> _key() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(SessionTokenStore.instance.token?.isNotEmpty ?? false)) return null;
    final raw = prefs.getString('user');
    if (raw == null) return null;
    try {
      final user = jsonDecode(raw);
      final id = user is Map ? user['id'] : null;
      if (id == null) return null;
      return 'school_pro_offline_lease_${id.toString()}';
    } catch (_) {
      return null;
    }
  }

  static Future<bool> allowed() async {
    final key = await _key();
    if (key == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.tryParse(prefs.getString(key) ?? '');
    return until != null && until.isAfter(DateTime.now().toUtc());
  }

  /// Called only with the authenticated /school/offline-access response.
  static Future<void> update(Map<String, dynamic> response) async {
    final key = await _key();
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.tryParse(
      response['offline_valid_until']?.toString() ?? '',
    );
    if (response['can_download'] == true &&
        until != null &&
        until.isAfter(DateTime.now().toUtc())) {
      await prefs.setString(key, until.toUtc().toIso8601String());
    } else {
      await prefs.remove(key);
    }
  }
}
