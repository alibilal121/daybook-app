import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Saved copies of API answers, one row per request, kept in a small sqflite file.
/// Oldest rows are dropped once there are more than [maxRows].
class HttpCache {
  static const maxRows = 700;
  static Future<Database>? _db;

  static Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      '$dir/http_cache.db',
      version: 1,
      onCreate: (db, _) => db.execute(
          'CREATE TABLE http_cache (k TEXT PRIMARY KEY, body TEXT NOT NULL, ts INTEGER NOT NULL)'),
    );
  }

  static Future<Database> get _database => _db ??= _open();

  static Future<String?> get(String key) async {
    try {
      final db = await _database;
      final rows = await db.query('http_cache', columns: ['body'], where: 'k = ?', whereArgs: [key], limit: 1);
      return rows.isEmpty ? null : rows.first['body'] as String?;
    } catch (e) {
      debugPrint('HttpCache.get: $e');
      return null;
    }
  }

  static Future<void> put(String key, String body) async {
    try {
      final db = await _database;
      await db.insert(
        'http_cache',
        {'k': key, 'body': body, 'ts': DateTime.now().millisecondsSinceEpoch},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      final n = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM http_cache')) ?? 0;
      if (n > maxRows) {
        await db.execute(
            'DELETE FROM http_cache WHERE k IN (SELECT k FROM http_cache ORDER BY ts ASC LIMIT ?)', [n - maxRows + 50]);
      }
    } catch (e) {
      debugPrint('HttpCache.put: $e');
    }
  }

  static Future<void> clear() async {
    try {
      final db = await _database;
      await db.delete('http_cache');
    } catch (e) {
      debugPrint('HttpCache.clear: $e');
    }
  }
}
