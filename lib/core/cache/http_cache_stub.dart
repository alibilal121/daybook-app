/// Web build: keep saved answers in memory for the session only.
class HttpCache {
  static final Map<String, String> _mem = {};

  static Future<String?> get(String key) async => _mem[key];

  static Future<void> put(String key, String body) async {
    if (_mem.length > 300) _mem.remove(_mem.keys.first);
    _mem[key] = body;
  }

  static Future<void> clear() async => _mem.clear();
}
