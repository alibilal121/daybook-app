import '../../core/api/api_client.dart';
import '../../core/config/app_config.dart';
import 'clip_models.dart';

/// Thin client for the public "Hear it" endpoints.
class ClipsApi {
  ClipsApi(this._api);
  final ApiClient _api;

  Future<ClipSearchResult> search(String q, String? lang, {int limit = 20, int offset = 0}) async {
    final r = await _api.get('/clips/search', queryParams: {
      'q': q,
      if (lang != null && lang.isNotEmpty) 'lang': lang,
      'limit': limit,
      'offset': offset,
    });
    return ClipSearchResult.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  /// Lines before/after a clip ("More context").
  Future<({List<String> before, List<String> after})> context(int segmentId) async {
    final r = await _api.get('/clips/segments/$segmentId', queryParams: {'context': 2});
    final ctx = Map<String, dynamic>.from((r.data as Map)['context'] as Map? ?? const {});
    List<String> lines(Object? l) =>
        ((l as List?) ?? const []).map((e) => (e as Map)['text']?.toString() ?? '').toList();
    return (before: lines(ctx['before']), after: lines(ctx['after']));
  }

  Future<List<String>> languages() async {
    final r = await _api.get('/clips/languages');
    return ((r.data as List?) ?? const []).map((e) => (e as Map)['lang'].toString()).toList();
  }
}

/// Absolute URL for an uploaded /media/… file (served by the API host).
String clipMediaUrl(String path) {
  if (path.startsWith('http')) return path;
  final api = Uri.parse(AppConfig.apiBaseUrl);
  return '${api.scheme}://${api.host}$path';
}
