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

  /// Complete login with 2FA. Returns full token+user or null.
  Future<Map<String, dynamic>?> verifyLogin(
    String tempToken,
    String code, {
    bool useBackup = false,
  }) async {
    try {
      final r = await _api.post('/users/login/verify-2fa', data: {
        'tempToken': tempToken,
        'code': code,
        'useBackup': useBackup,
      });
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return null;
    }
  }
}
