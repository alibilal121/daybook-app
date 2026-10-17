import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../auth/session_token_store.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient(this._prefs)
      : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.apiTimeout,
            receiveTimeout: AppConfig.apiTimeout,
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = SessionTokenStore.instance.token;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          // Tell the server the app language, so course, unit and lesson
          // titles come back in it (the API reads `x-lang`: 'ar' or 'en').
          // Arabic is the default until the user picks another language.
          final lang = _prefs.getString('ui_locale_code');
          options.headers['x-lang'] =
              (lang != null && lang.isNotEmpty) ? lang : 'ar';
          // The selected learning course scopes stories, radio, speaking,
          // roleplay, match and vocabulary on the server.
          final course = _prefs.getString('learning_course_id');
          if (course != null &&
              course.isNotEmpty &&
              !options.headers.containsKey('x-learning-course')) {
            options.headers['x-learning-course'] = course;
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          final path = response.requestOptions.path.split('?').first;
          if ((path == '/learning/courses' || path == '/learning/courses/') &&
              response.data is List) {
            response.data = (response.data as List)
                .where((row) => row is! Map || row['id'] != 'school')
                .toList();
          }
          return handler.next(response);
        },
        onError: (error, handler) async {
          final auth =
              error.requestOptions.headers['Authorization']?.toString();
          final sentToken = auth != null && auth.startsWith('Bearer ')
              ? auth.substring(7)
              : null;
          if (error.response?.statusCode == 401 &&
              await SessionTokenStore.instance.clearIfCurrent(sentToken)) {
            await _prefs.remove(AppConfig.userKey);
            onUnauthorized?.call();
          }
          return handler.next(error);
        },
      ),
    );
  }
  final Dio _dio;
  final SharedPreferences _prefs;

  /// The app language the server is told about ('ar' until the learner picks another).
  String get currentLang {
    final v = _prefs.getString('ui_locale_code');
    return (v != null && v.isNotEmpty) ? v : 'ar';
  }

  /// Invoked right after a 401 response causes the cached token/user to be
  /// cleared. Lets session-owning code (AuthProvider) drop its in-memory
  /// user state too, so the UI stops showing an authenticated screen whose
  /// token has actually gone invalid (e.g. expired or revoked mid-session).
  void Function()? onUnauthorized;

  Dio get dio => _dio;

  // ── Wrapped methods that throw ApiException ──
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    try {
      return await _dio.get(path, queryParameters: queryParams);
    } on DioException catch (e) {
      throw _mapError(e, path);
    }
  }

  Future<Response> post(String path, {dynamic data}) async {
    try {
      return await _dio.post(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e, path);
    }
  }

  Future<Response> put(String path, {dynamic data}) async {
    try {
      return await _dio.put(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e, path);
    }
  }

  Future<Response> delete(String path) async {
    try {
      return await _dio.delete(path);
    } on DioException catch (e) {
      throw _mapError(e, path);
    }
  }

  ApiException _mapError(DioException e, String endpoint) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String msg;
    if (data is Map && data['error'] != null) {
      msg = data['error'].toString();
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      msg = 'Request timed out';
    } else if (e.type == DioExceptionType.connectionError) {
      // Keep the user-facing error generic, but expose the actual transport
      // failure in debug builds (DNS, TLS, socket, offline, etc.). Previously
      // only 'Network error' was logged, making device-only failures opaque.
      if (kDebugMode) {
        debugPrint(
          'API transport failure on $endpoint: ${e.type}; '
          'cause=${e.error?.runtimeType}: ${e.error}',
        );
      }
      msg = 'Network error';
    } else {
      msg = e.message ?? 'Unknown error';
    }
    return ApiException(msg,
        statusCode: status,
        endpoint: endpoint,
        code: data is Map ? data['code']?.toString() : null);
  }
}
