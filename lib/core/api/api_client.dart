import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../cache/http_cache.dart';
import '../config/app_config.dart';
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
          final token = _prefs.getString(AppConfig.tokenKey);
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
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            _prefs.remove(AppConfig.tokenKey);
            _prefs.remove(AppConfig.userKey);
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
  /// Set by the app once connectivity is known: true when the phone is online.
  /// While it says offline, saved answers are served at once instead of waiting
  /// for a network timeout.
  bool Function()? isOnline;

  /// Paths that must never come from a saved copy (live status, health checks).
  static bool _cacheable(String path) {
    final p = path.split('?').first;
    return !(p == '/health' ||
        p.startsWith('/auth') ||
        p.startsWith('/chat') ||
        p.startsWith('/users/me/email-status') ||
        p.startsWith('/payments/') && p.contains('/checkout'));
  }

  String? _userScope() {
    try {
      final raw = _prefs.getString(AppConfig.userKey);
      if (raw == null || raw.isEmpty) return null;
      final id = (jsonDecode(raw) as Map)['id'];
      return id?.toString();
    } catch (_) {
      return null;
    }
  }

  /// One saved copy per learner, app language, selected course and exact request.
  String _cacheKey(String path, Map<String, dynamic>? q) {
    final query = (q == null || q.isEmpty)
        ? ''
        : '?${(q.keys.toList()..sort()).map((k) => '$k=${q[k]}').join('&')}';
    return '${_userScope() ?? '-'}|$currentLang|${_prefs.getString('learning_course_id') ?? ''}|$path$query';
  }

  Response _fromSaved(String path, Map<String, dynamic>? q, String body) => Response(
        requestOptions: RequestOptions(path: path, queryParameters: q),
        data: jsonDecode(body),
        statusCode: 200,
        headers: Headers.fromMap({'x-from-saved-copy': ['1']}),
      );

  static bool _networkProblem(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return true;
      case DioExceptionType.badResponse:
        final c = e.response?.statusCode ?? 0;
        return c == 502 || c == 503 || c == 504;
      default:
        return e.error != null && e.response == null; // e.g. SocketException
    }
  }

  /// GET with a saved copy: every good answer is kept on the phone, and when the
  /// network is down (or the app knows it is offline) the last saved answer is used.
  Future<Response> get(String path, {Map<String, dynamic>? queryParams}) async {
    final cacheable = _cacheable(path);
    final key = cacheable ? _cacheKey(path, queryParams) : null;
    final offline = isOnline != null && !isOnline!();
    if (key != null && offline) {
      final hit = await HttpCache.get(key);
      if (hit != null) return _fromSaved(path, queryParams, hit);
    }
    try {
      final res = await _dio.get(path, queryParameters: queryParams);
      if (key != null && res.statusCode == 200 && (res.data is Map || res.data is List)) {
        try {
          final body = jsonEncode(res.data);
          if (body.length < 1500000) await HttpCache.put(key, body);
        } catch (_) {}
      }
      return res;
    } on DioException catch (e) {
      if (key != null && _networkProblem(e)) {
        final hit = await HttpCache.get(key);
        if (hit != null) return _fromSaved(path, queryParams, hit);
      }
      throw _mapError(e, path);
    }
  }

  /// Forget every saved answer (used when the learner logs out).
  Future<void> clearSavedCopies() => HttpCache.clear();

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
