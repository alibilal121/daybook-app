import '../api/api_client.dart';

class TwoFAService {
  TwoFAService(this._api);
  final ApiClient _api;

  Future<bool> status() async {
    try {
      final r = await _api.get('/2fa/status');
      return r.data?['enabled'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Returns (secret, qrDataUrl) or null.
  Future<Map<String, dynamic>?> setup() async {
    try {
      final r = await _api.post('/2fa/setup');
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return null;
    }
  }

  /// Enable 2FA. Returns backup codes list or null.
  Future<List<String>?> enable(String code) async {
    try {
      final r = await _api.post('/2fa/enable', data: {'code': code});
      final codes = r.data?['backupCodes'];
      if (codes is List) return codes.map((e) => e.toString()).toList();
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> disable() async {
    try {
      await _api.post('/2fa/disable');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Complete login with 2FA. Returns full token+user, or null if the
  /// server responded but not with the expected shape.
  ///
  /// Deliberately does NOT catch here: a rejected/expired code and a
  /// network failure both throw (as [ApiException] and other errors
  /// respectively), and the caller (AuthProvider.verify2FA) needs to tell
  /// them apart to show the right message instead of one generic error.
  Future<Map<String, dynamic>?> verifyLogin(
    String tempToken,
    String code, {
    bool useBackup = false,
  }) async {
    final r = await _api.post('/users/login/verify-2fa', data: {
      'tempToken': tempToken,
      'code': code,
      'useBackup': useBackup,
    });
    final data = r.data;
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }
}
