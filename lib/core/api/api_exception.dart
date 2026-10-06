class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.endpoint, this.code});
  final String message;
  final int? statusCode;
  final String? endpoint;

  /// Machine-readable reason from the server (e.g. STORY_UNIT_LOCKED), when sent.
  final String? code;

  bool get isAuth => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServerError => statusCode != null && statusCode! >= 500;
  bool get isNetwork => statusCode == null && message.contains('Network');

  @override
  String toString() => 'ApiException($statusCode): $message';
}
