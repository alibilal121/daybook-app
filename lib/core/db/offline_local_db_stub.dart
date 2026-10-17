/// Web / unsupported platforms — in-memory no-op.
/// Keeps the same API so callers compile everywhere.
library;

class OfflineLocalDb {
  static Future<OfflineLocalDb> open() async => OfflineLocalDb._();
  OfflineLocalDb._();

  Future<void> close() async {}

  // ── Curriculum index ────────────────────────────────────────────
  Future<void> upsertGrades(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getGrades({required String lang}) async =>
      [];
  Future<void> upsertSubjects(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getSubjects(String gradeId,
          {required String lang}) async =>
      [];
  Future<void> upsertTerms(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getTerms(String subjectId,
          {required String lang}) async =>
      [];
  Future<void> upsertUnits(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getUnits(String termId,
          {required String lang}) async =>
      [];
  Future<void> upsertLessonsIndex(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getLessonsIndex(String unitId,
          {required String lang}) async =>
      [];

  // ── Downloaded lesson content ───────────────────────────────────
  Future<void> upsertDownload(Map<String, dynamic> row) async {}
  Future<Map<String, dynamic>?> getDownload(String lessonId,
          {required String lang}) async =>
      null;
  Future<List<Map<String, dynamic>>> getAllDownloads() async => [];
  Future<void> updateDownloadFields(
      String lessonId, String lang, Map<String, dynamic> fields) async {}
  Future<void> deleteDownload(String lessonId, {required String lang}) async {}
  Future<void> clearAllDownloads() async {}

  // ── Media files ──────────────────────────────────────────────────
  Future<void> upsertMediaFile(Map<String, dynamic> row) async {}
  Future<List<Map<String, dynamic>>> getMediaFiles(String lessonId) async => [];
  Future<void> updateMediaFileFields(
      int id, Map<String, dynamic> fields) async {}
  Future<bool> hasOtherReferences(
          String localPath, String excludeLessonId) async =>
      false;

  // ── Adventure cache (generic k/v) ───────────────────────────────
  Future<void> setCache(String key, dynamic value) async {}
  Future<dynamic> getCache(String key) async => null;
  Future<DateTime?> getCacheSyncedAt(String key) async => null;

  // ── Pending writes queue ────────────────────────────────────────
  Future<void> enqueueWrite({
    required String feature,
    required String opType,
    required Map<String, dynamic> payload,
    bool coalesce = false,
    bool ambiguousOutcome = false,
    String? expectedSessionToken,
  }) async {}
  Future<void> requeueInterruptedLearningWrites() async {}
  Future<void> requeueInterruptedWrites({
    required String feature,
    required int ownerUserId,
  }) async {}
  Future<List<Map<String, dynamic>>> getPendingWrites({
    String? feature,
    int? ownerUserId,
  }) async =>
      [];
  Future<int> countPendingWrites({String? feature}) async => 0;
  Future<void> markWriteSyncing(int id) async {}
  Future<void> removeWrite(int id) async {}
  Future<void> markWriteFailed(int id, String error) async {}
  Future<void> bumpWriteAttempt(int id) async {}
  Future<void> markWritePending(int id) async {}

  // ── Learning (language-course) curriculum index ─────────────────
  Future<void> upsertLearningCourses(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getLearningCourses() async => [];
  Future<void> upsertLearningUnits(List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getLearningUnits(String courseId) async =>
      [];
  Future<void> upsertLearningLessonsIndex(
      List<Map<String, dynamic>> rows) async {}
  Future<List<Map<String, dynamic>>> getLearningLessonsIndex(
          String unitId) async =>
      [];

  // ── Downloaded lesson content (learning feature) ────────────────
  Future<void> upsertLearningDownload(Map<String, dynamic> row) async {}
  Future<Map<String, dynamic>?> getLearningDownload(String lessonId) async =>
      null;
  Future<List<Map<String, dynamic>>> getAllLearningDownloads() async => [];
  Future<void> updateLearningDownloadFields(
      String lessonId, Map<String, dynamic> fields) async {}
  Future<void> deleteLearningDownload(String lessonId) async {}
  Future<void> clearAllLearningDownloads() async {}

  // ── Media files (learning feature) ───────────────────────────────
  Future<void> upsertLearningMediaFile(Map<String, dynamic> row) async {}
  Future<List<Map<String, dynamic>>> getLearningMediaFiles(
          String lessonId) async =>
      [];
  Future<void> updateLearningMediaFileFields(
      int id, Map<String, dynamic> fields) async {}
  Future<bool> hasOtherLearningReferences(
          String localPath, String excludeLessonId) async =>
      false;

  // ── Maintenance (learning feature) ──────────────────────────────
  Future<void> clearAllLearningData() async {}

  // ── Maintenance ──────────────────────────────────────────────────
  Future<void> clearAll() async {}
}
