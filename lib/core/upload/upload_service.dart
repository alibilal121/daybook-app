import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Uploads a local file to /api/media/upload and returns its public URL.
/// Uses a raw Dio instance so we don't inherit the JSON Content-Type
/// from the shared ApiClient.
class UploadService {
  UploadService._();

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

  /// Upload a file at [path] with the given [token].
  /// Returns the server URL on success, null on failure.
  static Future<UploadResult> upload({
    required String path,
    required String token,
    String? name,
    String? mimeType,
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        return UploadResult.failure('File does not exist');
      }
      final filename = name ?? path.split(Platform.pathSeparator).last;

      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          path,
          filename: filename,
          contentType: mimeType != null ? DioMediaType.parse(mimeType) : null,
        ),
      });

      final res = await _dio.post(
        '/media/upload',
        data: form,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
        onSendProgress: onProgress,
      );

      final data = res.data;
      if (data is Map && data['url'] is String) {
        return UploadResult.success(
          url: data['url'] as String,
          mimeType: (data['mimeType'] ?? mimeType ?? '').toString(),
          size: (data['size'] ?? 0) is int
              ? data['size'] as int
              : int.tryParse(data['size'].toString()) ?? 0,
        );
      }
      return UploadResult.failure('Unexpected response shape');
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response!.data['error']?.toString() ??
              e.message ??
              'Upload failed')
          : (e.message ?? 'Upload failed');
      debugPrint('upload error: $msg');
      return UploadResult.failure(msg);
    } catch (e) {
      return UploadResult.failure(e.toString());
    }
  }
}

class UploadResult {
  UploadResult._({
    required this.ok,
    this.url,
    this.mimeType,
    this.size = 0,
    this.error,
  });

  factory UploadResult.success({
    required String url,
    required String mimeType,
    required int size,
  }) =>
      UploadResult._(ok: true, url: url, mimeType: mimeType, size: size);

  factory UploadResult.failure(String error) =>
      UploadResult._(ok: false, error: error);

  final bool ok;
  final String? url;
  final String? mimeType;
  final int size;
  final String? error;
}

/// Guess the attachment type from a mime string.
String attachmentTypeFromMime(String? mime) {
  if (mime == null) return 'file';
  if (mime.startsWith('image/')) return 'image';
  if (mime.startsWith('audio/')) return 'audio';
  if (mime.startsWith('video/')) return 'video';
  return 'file';
}
