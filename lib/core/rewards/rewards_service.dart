// lib/core/rewards/rewards_service.dart
// Unified rewards config — one table in the DB rules every XP value.
// Warmed up once at boot; get() is sync everywhere after.
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class RewardsService {
  RewardsService._();
  static final RewardsService instance = RewardsService._();

  Map<String, int> _cache = const {};
  Future<void>? _pending;

  Future<void> warmUp() async {
    if (_cache.isNotEmpty) return;
    if (_pending != null) return _pending;
    _pending = _fetch();
    try {
      await _pending;
    } finally {
      _pending = null;
    }
  }

  Future<void> _fetch() async {
    try {
      final dio = Dio(BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      ));
      final res = await dio.get('/rewards/config');
      final raw = res.data;
      if (raw is Map) {
        final out = <String, int>{};
        raw.forEach((k, v) {
          out[k.toString()] = v is int ? v : int.tryParse('$v') ?? 0;
        });
        _cache = out;
      }
    } catch (_) {
      // Silent — fallbacks keep the UI sane if the network is down.
    }
  }

  int get(String key, [int fallback = 0]) => _cache[key] ?? fallback;

  Map<String, int> get all => _cache;

  Future<void> reload() async {
    _cache = const {};
    await warmUp();
  }
}
