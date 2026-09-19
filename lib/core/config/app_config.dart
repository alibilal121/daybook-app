/// Central app configuration — no magic strings anywhere else.
class AppConfig {
  // API
  static const String apiBaseUrl = 'https://realtime.erydu.com/api';
  static const String mediaBaseUrl = 'https://realtime.erydu.com/api';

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
