/// Saved copies of API answers (GET) so every tab still opens offline.
/// Real sqflite file on phones; in-memory only on web.
library;
export 'http_cache_stub.dart' if (dart.library.io) 'http_cache_native.dart';
