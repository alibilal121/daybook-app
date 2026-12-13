import 'package:daybook_app/core/config/app_config.dart';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

/// Bounded-scope on-disk cache for publicly published Erydu learning artwork.
/// Identical URLs share a download. Versioned URLs refresh when media changes,
/// without requiring a mobile release. Previously downloaded images are
/// available if the user returns while offline.
class LearningMediaFileCache {
  LearningMediaFileCache._();

  static final Map<String, Future<File?>> _requests = {};

  static Future<File?> get(String url) {
    final previous = _requests[url];
    if (previous != null) return previous;
    final request = _fetch(url);
    _requests[url] = request;
    request.then((file) {
      if (file == null) _requests.remove(url);
    });
    return request;
  }

  static bool isAllowedUrl(String url) {
    final uri = Uri.tryParse(url);
    final origin = Uri.tryParse(AppConfig.websiteOrigin);
    return uri != null &&
        origin != null &&
        uri.scheme == origin.scheme &&
        uri.host == origin.host &&
        uri.userInfo.isEmpty &&
        uri.port == origin.port &&
        (uri.path.startsWith('/course-unit-illustrations/') ||
            uri.path.startsWith('/lesson-vocabulary/') ||
            uri.path.startsWith('/story-covers/')) &&
        url.length <= 170;
  }

  static Future<File?> _fetch(String url) async {
    if (!isAllowedUrl(url)) return null;
    final uri = Uri.parse(url);

    File? existing;
    try {
      final support = await getApplicationSupportDirectory();
      final directory = Directory('${support.path}/erydu-learning-media');
      await directory.create(recursive: true);
      final key = base64UrlEncode(utf8.encode(url)).replaceAll('=', '');
      final target = File('${directory.path}/$key.bin');
      final available = await target.exists() && await target.length() > 0;
      if (available) {
        existing = target;
        final updated = await target.lastModified();
        final maxAge = uri.queryParameters.containsKey('v')
            ? const Duration(days: 365)
            : const Duration(days: 7);
        if (DateTime.now().difference(updated) < maxAge) {
          return target;
        }
      }

      final response = await Dio().get<List<int>>(url,
          options: Options(
              responseType: ResponseType.bytes,
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15)));
      final bytes = response.data;
      if (response.statusCode != 200 ||
          bytes == null ||
          bytes.isEmpty ||
          bytes.length > 8 * 1024 * 1024) {
        return existing;
      }
      final temp = File('${target.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
      return target;
    } catch (_) {
      return existing;
    }
  }
}
