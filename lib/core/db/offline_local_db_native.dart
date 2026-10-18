/// Native (iOS / Android) local DB for offline school lessons + adventure
/// state, using sqflite. Mirrors the shape of chat_local_db_native.dart:
/// a sync_state-style timestamp per synced collection, and a `status`
/// column on rows that need to be replayed to the server.
library;

import 'dart:convert';
import '../auth/active_account.dart';
import '../auth/session_token_store.dart';
import 'offline_write_policy.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const _dbName = 'daybook_offline.db';
const _dbVersion = 3;

class OfflineLocalDb {
  OfflineLocalDb._(this._db);
  final Database _db;

  static Future<OfflineLocalDb> open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, _dbName);
    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return OfflineLocalDb._(db);
  }

  /// Version-gated migrations for existing installs. `onCreate` only ever
  /// runs for a brand-new database file, so every future schema change
  /// (new column, new table, new index) must add an `if (oldVersion < N)`
  /// case here — bumping `_dbVersion` without one crashes every upgrading
  /// user with no migration path. Nothing to migrate yet (still v1).
  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE learning_units ADD COLUMN illustration_url TEXT');
    }
    if (oldVersion < 3) {
      await db.execute(
          'ALTER TABLE pending_writes ADD COLUMN owner_user_id INTEGER');
      // Older learning payloads already record the owner. Older school and
      // adventure writes cannot be confidently attributed to an account.
      final rows = await db
          .query('pending_writes', columns: ['id', 'feature', 'payload_json']);
      final batch = db.batch();
      for (final row in rows) {
        if (row['feature'] != 'learning') continue;
        try {
          final payload = jsonDecode(row['payload_json'] as String);
          if (payload is! Map) continue;
          final value = payload['user_id'];
          final id = value is int
              ? value
              : value is String
                  ? int.tryParse(value)
                  : null;
          if (id == null) continue;
          batch.update('pending_writes', {'owner_user_id': id},
              where: 'id = ?', whereArgs: [row['id']]);
        } catch (_) {}
      }
      await batch.commit(noResult: true);
      await db.execute('CREATE INDEX idx_pending_writes_owner '
          'ON pending_writes (feature, owner_user_id, status)');
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    // ── Curriculum index — browsable offline ──────────────────────
    await db.execute('''
      CREATE TABLE school_grades (
        id TEXT PRIMARY KEY,
        code TEXT,
        name TEXT,
        rank_order INTEGER NOT NULL DEFAULT 0,
        is_exam_year INTEGER NOT NULL DEFAULT 0,
        lang TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE school_subjects (
        id TEXT PRIMARY KEY,
        grade_id TEXT NOT NULL,
        code TEXT,
        name TEXT,
        color TEXT,
        lesson_count INTEGER NOT NULL DEFAULT 0,
        lang TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_school_subjects_grade ON school_subjects (grade_id)',
    );
    await db.execute('''
      CREATE TABLE school_terms (
        id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        name TEXT,
        rank_order INTEGER NOT NULL DEFAULT 0,
        lang TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_school_terms_subject ON school_terms (subject_id)',
    );
    await db.execute('''
      CREATE TABLE school_units (
        id TEXT PRIMARY KEY,
        term_id TEXT NOT NULL,
        code TEXT,
        title TEXT,
        lesson_count INTEGER NOT NULL DEFAULT 0,
        done_count INTEGER NOT NULL DEFAULT 0,
        in_progress_count INTEGER NOT NULL DEFAULT 0,
        unit_progress REAL NOT NULL DEFAULT 0,
        rank_order INTEGER NOT NULL DEFAULT 0,
        lang TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_school_units_term ON school_units (term_id)',
    );
    await db.execute('''
      CREATE TABLE school_lessons_index (
        id TEXT PRIMARY KEY,
        unit_id TEXT NOT NULL,
        code TEXT,
        title TEXT,
        summary TEXT,
        estimated_minutes INTEGER NOT NULL DEFAULT 10,
        item_count INTEGER NOT NULL DEFAULT 0,
        block_count INTEGER NOT NULL DEFAULT 0,
        exercise_block_count INTEGER NOT NULL DEFAULT 0,
        has_custom_layout INTEGER NOT NULL DEFAULT 0,
        answered_count INTEGER NOT NULL DEFAULT 0,
        progress_status TEXT NOT NULL DEFAULT 'new',
        progress_pct REAL NOT NULL DEFAULT 0,
        last_answered_at TEXT,
        rank_order INTEGER NOT NULL DEFAULT 0,
        lang TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_school_lessons_unit ON school_lessons_index (unit_id)',
    );

    // ── Downloaded lesson content + media ──────────────────────────
    await db.execute('''
      CREATE TABLE school_downloads (
        lesson_id TEXT NOT NULL,
        lang TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'queued',
        title TEXT,
        content_json TEXT,
        layout_html TEXT,
        layout_css TEXT,
        has_layout INTEGER NOT NULL DEFAULT 0,
        media_total INTEGER NOT NULL DEFAULT 0,
        media_done INTEGER NOT NULL DEFAULT 0,
        media_failed INTEGER NOT NULL DEFAULT 0,
        bytes_total INTEGER NOT NULL DEFAULT 0,
        bytes_done INTEGER NOT NULL DEFAULT 0,
        error TEXT,
        requested_at TEXT NOT NULL,
        completed_at TEXT,
        PRIMARY KEY (lesson_id, lang)
      )
    ''');
    await db.execute('''
      CREATE TABLE school_media_files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lesson_id TEXT NOT NULL,
        block_id TEXT,
        media_type TEXT NOT NULL,
        remote_url TEXT NOT NULL,
        local_path TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        is_youtube INTEGER NOT NULL DEFAULT 0,
        bytes_total INTEGER NOT NULL DEFAULT 0,
        bytes_done INTEGER NOT NULL DEFAULT 0,
        error TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE (lesson_id, remote_url)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_school_media_lesson ON school_media_files (lesson_id)',
    );
    await db.execute(
      'CREATE INDEX idx_school_media_path ON school_media_files (local_path)',
    );

    // ── Adventure cache — generic key/value ────────────────────────
    await db.execute('''
      CREATE TABLE adventure_cache (
        cache_key TEXT PRIMARY KEY,
        json TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');

    // ── Pending writes — polymorphic outbound queue ────────────────
    await db.execute('''
      CREATE TABLE pending_writes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        feature TEXT NOT NULL,
        op_type TEXT NOT NULL,
        owner_user_id INTEGER,
        payload_json TEXT NOT NULL,
        idempotency_key TEXT UNIQUE NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        attempt_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_pending_writes_status ON pending_writes (status)',
    );
    await db.execute('CREATE INDEX idx_pending_writes_owner '
        'ON pending_writes (feature, owner_user_id, status)');

    // ── Learning (language-course) curriculum index — browsable offline ──
    // Separate, additive feature: pre-downloading "learn language" course
    // content (courses → units → lessons → exercises) so a lesson can be
    // opened and completed with zero network. Independent of the
    // `school_*` tables above (a different feature) and of
    // `LessonCache` (which only opportunistically caches exercise content).
    await db.execute('''
      CREATE TABLE learning_courses (
        id TEXT PRIMARY KEY,
        language TEXT,
        name TEXT,
        description TEXT,
        icon TEXT,
        level TEXT,
        image_url TEXT,
        audio_url TEXT,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE learning_units (
        id TEXT PRIMARY KEY,
        course_id TEXT NOT NULL,
        title TEXT,
        description TEXT,
        order_number INTEGER NOT NULL DEFAULT 0,
        vocab_count INTEGER NOT NULL DEFAULT 0,
        illustration_url TEXT,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_learning_units_course ON learning_units (course_id)',
    );
    await db.execute('''
      CREATE TABLE learning_lessons_index (
        id TEXT PRIMARY KEY,
        unit_id TEXT NOT NULL,
        title TEXT,
        description TEXT,
        order_number INTEGER NOT NULL DEFAULT 0,
        type TEXT,
        xp_reward INTEGER NOT NULL DEFAULT 10,
        estimated_time INTEGER NOT NULL DEFAULT 5,
        synced_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_learning_lessons_unit ON learning_lessons_index (unit_id)',
    );

    // ── Downloaded lesson content + media (learning feature) ───────────
    await db.execute('''
      CREATE TABLE learning_downloads (
        lesson_id TEXT PRIMARY KEY,
        status TEXT NOT NULL DEFAULT 'queued',
        title TEXT,
        exercises_json TEXT,
        media_total INTEGER NOT NULL DEFAULT 0,
        media_done INTEGER NOT NULL DEFAULT 0,
        media_failed INTEGER NOT NULL DEFAULT 0,
        bytes_total INTEGER NOT NULL DEFAULT 0,
        bytes_done INTEGER NOT NULL DEFAULT 0,
        error TEXT,
        requested_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE learning_media_files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lesson_id TEXT NOT NULL,
        exercise_id TEXT,
        media_type TEXT NOT NULL,
        remote_url TEXT NOT NULL,
        local_path TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        bytes_total INTEGER NOT NULL DEFAULT 0,
        bytes_done INTEGER NOT NULL DEFAULT 0,
        error TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE (lesson_id, remote_url)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_learning_media_lesson ON learning_media_files (lesson_id)',
    );
    await db.execute(
      'CREATE INDEX idx_learning_media_path ON learning_media_files (local_path)',
    );
  }

  Future<void> close() => _db.close();

  // ── Curriculum index ────────────────────────────────────────────
  Future<void> upsertGrades(List<Map<String, dynamic>> rows) =>
      _upsertAll('school_grades', rows);
  Future<List<Map<String, dynamic>>> getGrades({required String lang}) =>
      _db.query('school_grades',
          where: 'lang = ?', whereArgs: [lang], orderBy: 'rank_order ASC');

  Future<void> upsertSubjects(List<Map<String, dynamic>> rows) =>
      _upsertAll('school_subjects', rows);
  Future<List<Map<String, dynamic>>> getSubjects(String gradeId,
          {required String lang}) =>
      _db.query('school_subjects',
          where: 'grade_id = ? AND lang = ?', whereArgs: [gradeId, lang]);

  Future<void> upsertTerms(List<Map<String, dynamic>> rows) =>
      _upsertAll('school_terms', rows);
  Future<List<Map<String, dynamic>>> getTerms(String subjectId,
          {required String lang}) =>
      _db.query('school_terms',
          where: 'subject_id = ? AND lang = ?',
          whereArgs: [subjectId, lang],
          orderBy: 'rank_order ASC');

  Future<void> upsertUnits(List<Map<String, dynamic>> rows) =>
      _upsertAll('school_units', rows);
  Future<List<Map<String, dynamic>>> getUnits(String termId,
          {required String lang}) =>
      _db.query('school_units',
          where: 'term_id = ? AND lang = ?',
          whereArgs: [termId, lang],
          orderBy: 'rank_order ASC');

  Future<void> upsertLessonsIndex(List<Map<String, dynamic>> rows) =>
      _upsertAll('school_lessons_index', rows);
  Future<List<Map<String, dynamic>>> getLessonsIndex(String unitId,
          {required String lang}) =>
      _db.query('school_lessons_index',
          where: 'unit_id = ? AND lang = ?',
          whereArgs: [unitId, lang],
          orderBy: 'rank_order ASC');

  Future<void> _upsertAll(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    final batch = _db.batch();
    for (final row in rows) {
      batch.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  // ── Downloaded lesson content ───────────────────────────────────
  Future<void> upsertDownload(Map<String, dynamic> row) => _db.insert(
        'school_downloads',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<Map<String, dynamic>?> getDownload(String lessonId,
      {required String lang}) async {
    final rows = await _db.query(
      'school_downloads',
      where: 'lesson_id = ? AND lang = ?',
      whereArgs: [lessonId, lang],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getAllDownloads() =>
      _db.query('school_downloads', orderBy: 'requested_at DESC');

  Future<void> updateDownloadFields(
    String lessonId,
    String lang,
    Map<String, dynamic> fields,
  ) =>
      _db.update(
        'school_downloads',
        fields,
        where: 'lesson_id = ? AND lang = ?',
        whereArgs: [lessonId, lang],
      );

  Future<void> deleteDownload(String lessonId, {required String lang}) async {
    await _db.delete('school_downloads',
        where: 'lesson_id = ? AND lang = ?', whereArgs: [lessonId, lang]);
    await _db.delete('school_media_files',
        where: 'lesson_id = ?', whereArgs: [lessonId]);
  }

  Future<void> clearAllDownloads() async {
    await _db.delete('school_downloads');
    await _db.delete('school_media_files');
  }

  // ── Media files ──────────────────────────────────────────────────
  Future<void> upsertMediaFile(Map<String, dynamic> row) => _db.insert(
        'school_media_files',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Map<String, dynamic>>> getMediaFiles(String lessonId) =>
      _db.query('school_media_files',
          where: 'lesson_id = ?', whereArgs: [lessonId]);

  Future<void> updateMediaFileFields(int id, Map<String, dynamic> fields) => _db
      .update('school_media_files', fields, where: 'id = ?', whereArgs: [id]);

  /// Whether any *other* lesson's media row still points at [localPath] —
  /// used to decide if it's safe to delete the physical file.
  Future<bool> hasOtherReferences(
      String localPath, String excludeLessonId) async {
    final rows = await _db.query(
      'school_media_files',
      where: 'local_path = ? AND lesson_id != ?',
      whereArgs: [localPath, excludeLessonId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  // ── Learning (language-course) curriculum index ─────────────────
  // Methods are prefixed `...Learning...` to avoid colliding with the
  // school-feature methods above, which operate on different tables.
  Future<void> upsertLearningCourses(List<Map<String, dynamic>> rows) =>
      _upsertAll('learning_courses', rows);
  Future<List<Map<String, dynamic>>> getLearningCourses() =>
      _db.query('learning_courses', orderBy: 'name ASC');

  Future<void> upsertLearningUnits(List<Map<String, dynamic>> rows) =>
      _upsertAll('learning_units', rows);
  Future<List<Map<String, dynamic>>> getLearningUnits(String courseId) =>
      _db.query('learning_units',
          where: 'course_id = ?',
          whereArgs: [courseId],
          orderBy: 'order_number ASC');

  Future<void> upsertLearningLessonsIndex(List<Map<String, dynamic>> rows) =>
      _upsertAll('learning_lessons_index', rows);
  Future<List<Map<String, dynamic>>> getLearningLessonsIndex(String unitId) =>
      _db.query('learning_lessons_index',
          where: 'unit_id = ?',
          whereArgs: [unitId],
          orderBy: 'order_number ASC');

  // ── Downloaded lesson content (learning feature) ────────────────
  Future<void> upsertLearningDownload(Map<String, dynamic> row) => _db.insert(
        'learning_downloads',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<Map<String, dynamic>?> getLearningDownload(String lessonId) async {
    final rows = await _db.query(
      'learning_downloads',
      where: 'lesson_id = ?',
      whereArgs: [lessonId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getAllLearningDownloads() =>
      _db.query('learning_downloads', orderBy: 'requested_at DESC');

  Future<void> updateLearningDownloadFields(
    String lessonId,
    Map<String, dynamic> fields,
  ) =>
      _db.update(
        'learning_downloads',
        fields,
        where: 'lesson_id = ?',
        whereArgs: [lessonId],
      );

  Future<void> deleteLearningDownload(String lessonId) async {
    await _db.delete('learning_downloads',
        where: 'lesson_id = ?', whereArgs: [lessonId]);
    await _db.delete('learning_media_files',
        where: 'lesson_id = ?', whereArgs: [lessonId]);
  }

  Future<void> clearAllLearningDownloads() async {
    await _db.delete('learning_downloads');
    await _db.delete('learning_media_files');
  }

  // ── Media files (learning feature) ───────────────────────────────
  Future<void> upsertLearningMediaFile(Map<String, dynamic> row) => _db.insert(
        'learning_media_files',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Map<String, dynamic>>> getLearningMediaFiles(String lessonId) =>
      _db.query('learning_media_files',
          where: 'lesson_id = ?', whereArgs: [lessonId]);

  Future<void> updateLearningMediaFileFields(
          int id, Map<String, dynamic> fields) =>
      _db.update('learning_media_files', fields,
          where: 'id = ?', whereArgs: [id]);

  /// Whether any *other* lesson's media row still points at [localPath] —
  /// used to decide if it's safe to delete the physical file.
  Future<bool> hasOtherLearningReferences(
      String localPath, String excludeLessonId) async {
    final rows = await _db.query(
      'learning_media_files',
      where: 'local_path = ? AND lesson_id != ?',
      whereArgs: [localPath, excludeLessonId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  // ── Adventure cache (per-account k/v) ──────────────────────────
  /// Leave old, unowned cache keys intact instead of assigning them to a
  /// newly signed-in user. Offline state belongs to an account, not a device.
  Future<String> _ownedCacheKey(String key) async {
    final userId = await ActiveAccount.userId();
    if (userId == null) {
      throw StateError('Cannot access private cache without an account');
    }
    return 'user:$userId:$key';
  }

  Future<void> setCache(String key, dynamic value) async {
    final scopedKey = await _ownedCacheKey(key);
    await _db.insert(
      'adventure_cache',
      {
        'cache_key': scopedKey,
        'json': jsonEncode(value),
        'synced_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<dynamic> getCache(String key) async {
    final scopedKey = await _ownedCacheKey(key);
    final rows = await _db.query(
      'adventure_cache',
      where: 'cache_key = ?',
      whereArgs: [scopedKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      return jsonDecode(rows.first['json'] as String);
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> getCacheSyncedAt(String key) async {
    final scopedKey = await _ownedCacheKey(key);
    final rows = await _db.query(
      'adventure_cache',
      where: 'cache_key = ?',
      whereArgs: [scopedKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['synced_at'] as String);
  }

  // ── Pending writes queue ────────────────────────────────────────
  /// Enqueue a write. When [coalesce] is true, any existing pending/failed
  /// row for the same [feature]+[opType] is replaced (only the latest
  /// matters — e.g. avatar equip/select). Additive ops (progress advance,
  /// quest claim) should pass `coalesce: false` so every event survives.
  Future<void> enqueueWrite({
    required String feature,
    required String opType,
    required Map<String, dynamic> payload,
    bool coalesce = false,
    bool ambiguousOutcome = false,
    String? expectedSessionToken,
  }) async {
    final ownerUserId = await ActiveAccount.userId();
    if (expectedSessionToken != null &&
        SessionTokenStore.instance.token != expectedSessionToken) {
      throw StateError('Session changed before offline write was queued');
    }
    if (ownerUserId == null) {
      throw StateError('Cannot queue offline work without an active account');
    }
    if (coalesce) {
      await _db.delete(
        'pending_writes',
        where: "feature = ? AND op_type = ? AND owner_user_id = ? "
            "AND status != 'syncing'",
        whereArgs: [feature, opType, ownerUserId],
      );
    }
    if (expectedSessionToken != null &&
        SessionTokenStore.instance.token != expectedSessionToken) {
      throw StateError('Session changed while offline write was prepared');
    }
    final now = DateTime.now();
    await _db.insert('pending_writes', {
      'feature': feature,
      'op_type': opType,
      'owner_user_id': ownerUserId,
      'payload_json': jsonEncode(payload),
      'idempotency_key': '${now.microsecondsSinceEpoch}_${payload.hashCode}',
      'status': ambiguousOutcome &&
              !OfflineWritePolicy.canRetry(feature: feature, opType: opType)
          ? 'failed'
          : 'pending',
      'last_error': ambiguousOutcome &&
              !OfflineWritePolicy.canRetry(feature: feature, opType: opType)
          ? OfflineWritePolicy.uncertainOutcome
          : null,
      'attempt_count': 0,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
  }

  /// Recover only the signed-in account's interrupted operations.
  /// Legacy unowned writes remain held for explicit reconciliation.
  Future<void> requeueInterruptedWrites({
    required String feature,
    required int ownerUserId,
  }) async {
    final interrupted = await _db.query('pending_writes',
        columns: ['id', 'op_type'],
        where: "feature = ? AND owner_user_id = ? AND status = 'syncing'",
        whereArgs: [feature, ownerUserId]);
    final timestamp = DateTime.now().toIso8601String();
    for (final row in interrupted) {
      final operation = row['op_type'] as String;
      // A request can have reached the server before an app crash.
      final repeatable =
          OfflineWritePolicy.canRetry(feature: feature, opType: operation);
      await _db.update(
          'pending_writes',
          {
            'status': repeatable ? 'pending' : 'failed',
            'last_error':
                repeatable ? null : OfflineWritePolicy.uncertainOutcome,
            'updated_at': timestamp,
          },
          where: 'id = ?',
          whereArgs: [row['id']]);
    }
  }

  Future<void> requeueInterruptedLearningWrites() async {
    final id = await ActiveAccount.userId();
    if (id != null) {
      await requeueInterruptedWrites(feature: 'learning', ownerUserId: id);
    }
  }

  Future<List<Map<String, dynamic>>> getPendingWrites({
    String? feature,
    int? ownerUserId,
  }) {
    final clauses = <String>["status IN ('pending','failed')"];
    final args = <Object>[];
    if (feature != null) {
      clauses.add('feature = ?');
      args.add(feature);
    }
    if (ownerUserId != null) {
      clauses.add('owner_user_id = ?');
      args.add(ownerUserId);
    }
    return _db.query('pending_writes',
        where: clauses.join(' AND '),
        whereArgs: args,
        orderBy: 'created_at ASC');
  }

  Future<int> countPendingWrites({String? feature}) async {
    final rows = await getPendingWrites(feature: feature);
    return rows.length;
  }

  Future<void> markWriteSyncing(int id) => _db.update(
        'pending_writes',
        {'status': 'syncing', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> removeWrite(int id) =>
      _db.delete('pending_writes', where: 'id = ?', whereArgs: [id]);

  Future<void> markWriteFailed(int id, String error) => _db.update(
        'pending_writes',
        {
          'status': 'failed',
          'last_error': error,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<void> bumpWriteAttempt(int id) async {
    await _db.rawUpdate(
      'UPDATE pending_writes SET attempt_count = attempt_count + 1, '
      'updated_at = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), id],
    );
  }

  Future<void> markWritePending(int id) => _db.update(
        'pending_writes',
        {'status': 'pending', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );

  // ── Maintenance (learning feature) ──────────────────────────────
  /// Clears only the learning-feature tables added above. Additive —
  /// separate from [clearAll], which is owned by the school/adventure
  /// tables and left untouched.
  Future<void> clearAllLearningData() async {
    await _db.delete('learning_courses');
    await _db.delete('learning_units');
    await _db.delete('learning_lessons_index');
    await _db.delete('learning_downloads');
    await _db.delete('learning_media_files');
  }

  // ── Maintenance ──────────────────────────────────────────────────
  Future<void> clearAll() async {
    await _db.delete('school_grades');
    await _db.delete('school_subjects');
    await _db.delete('school_terms');
    await _db.delete('school_units');
    await _db.delete('school_lessons_index');
    await _db.delete('school_downloads');
    await _db.delete('school_media_files');
    await _db.delete('adventure_cache');
    await _db.delete('pending_writes');
  }
}
