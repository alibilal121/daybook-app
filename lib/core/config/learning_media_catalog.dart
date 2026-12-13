import 'package:daybook_app/core/config/app_config.dart';
import 'package:dio/dio.dart';

/// Media references are authored and published on the Erydu server. The API
/// returns URLs, while static media responses carry their own cache headers.
class LearningMediaCatalog {
  LearningMediaCatalog._(this._data);

  final Map<String, dynamic> _data;
  static Future<LearningMediaCatalog>? _sharedRequest;

  static Future<LearningMediaCatalog> get() =>
      _sharedRequest ??= _load().catchError((Object error) {
        // A transient network failure must not poison the cache for the session.
        _sharedRequest = null;
        throw error;
      });

  static Future<LearningMediaCatalog> _load() async {
    final response = await Dio().get<Map<String, dynamic>>(
      '${AppConfig.apiOrigin}/api/learning/media/manifest',
      options: Options(
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8)),
    );
    final body = response.data;
    if (body == null || body['version'] != 1) {
      throw const FormatException('Invalid learning media catalog');
    }
    return LearningMediaCatalog._(body);
  }

  String? mascotUrl(String state) {
    final mascots = _data['mascot_images'];
    if (mascots is! Map) return null;
    final value = mascots[state];
    return value is String && value.startsWith('https://') ? value : null;
  }

  String? optionImageUrl(String label) {
    final aliases = _data['vocabulary_aliases'];
    final base = _data['vocabulary_image_base_url'];
    if (aliases is! Map ||
        base is! String ||
        !base.startsWith('${AppConfig.websiteOrigin}/lesson-vocabulary/')) {
      return null;
    }
    final normalized = label
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
    final id = aliases[normalized];
    if (id is! String || !RegExp(r'^[a-z0-9-]+$').hasMatch(id)) {
      return null;
    }
    return '$base$id.webp';
  }
}
