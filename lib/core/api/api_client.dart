import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
          return handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            _prefs.remove(AppConfig.tokenKey);
            _prefs.remove(AppConfig.userKey);
          }
          return handler.next(error);
        },
      ),
    );
  }
  final Dio _dio;
  final SharedPreferences _prefs;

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
      msg = 'Network error';
    } else {
      msg = e.message ?? 'Unknown error';
    }
    return ApiException(msg, statusCode: status, endpoint: endpoint);
  }
}
