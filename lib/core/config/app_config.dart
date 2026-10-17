/// Central app configuration — no magic strings anywhere else.
class AppConfig {
  // API
  static const String apiBaseUrl = String.fromEnvironment('ERYDU_API_BASE_URL',
      defaultValue: 'https://realtime.erydu.com/api');
  static const String mediaBaseUrl = String.fromEnvironment(
      'ERYDU_MEDIA_BASE_URL',
      defaultValue: 'https://realtime.erydu.com/api');

  // User-uploaded media (avatars, covers, clip thumbnails, ...) is served
  // straight off the domain root by the web server, not through the API
  // app -- e.g. a stored path of "/media/images/x.jpg" resolves to
  // https://realtime.erydu.com/media/images/x.jpg, NOT .../api/media/....
  // That second form 401s: it never reaches the static file handler.
  static const String assetOrigin = String.fromEnvironment('ERYDU_ASSET_ORIGIN',
      defaultValue: 'https://realtime.erydu.com');

  /// Turns a stored relative path like "/media/images/x.jpg" into the
  /// absolute URL it's actually served at. Already-absolute URLs (or
  /// null/empty ones) pass through unchanged.
  static String? resolveAssetUrl(String? path) {
    if (path == null || path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    if (path.startsWith('/story-covers/')) return 'https://erydu.com$path';
    return path.startsWith('/') ? '$assetOrigin$path' : '$assetOrigin/$path';
  }

  // Auth
  static const String tokenKey = 'token';
  static const String userKey = 'user';
  static const String adminTokenKey = 'admin_token';

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);

  // Feature flags (add here, flip from one place)
  static const bool enableStories = true;
  static const bool enableVocab = true;
  static const bool enableMarketplace = true;
}
