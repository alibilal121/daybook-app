class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.endpoint});
  final String message;
  final int? statusCode;
  final String? endpoint;

  bool get isAuth => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServerError => statusCode != null && statusCode! >= 500;
  bool get isNetwork => statusCode == null && message.contains('Network');

  @override
  String toString() => 'ApiException($statusCode): $message';
}
