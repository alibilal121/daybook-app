import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../models/exercise.dart';
import 'learning_repository.dart';

enum LearningDownloadStatus { queued, downloading, complete, failed }

LearningDownloadStatus _statusFromRow(String? s) {
  switch (s) {
    case 'complete':
      return LearningDownloadStatus.complete;
    case 'downloading':
      return LearningDownloadStatus.downloading;
    case 'failed':
      return LearningDownloadStatus.failed;
    default:
      return LearningDownloadStatus.queued;
  }
}

/// Snapshot of a single lesson's download state — surfaced to the UI via
/// [CourseDownloadManager.downloads] / [CourseDownloadManager.progressOf].
class LearningDownloadProgress {
  const LearningDownloadProgress({
    required this.lessonId,
    required this.status,
    this.title,
    this.mediaTotal = 0,
    this.mediaDone = 0,
    this.mediaFailed = 0,
    this.bytesTotal = 0,
    this.bytesDone = 0,
    this.error,
  });

  factory LearningDownloadProgress.fromRow(Map<String, dynamic> row) =>
      LearningDownloadProgress(
        lessonId: row['lesson_id'] as String,
        status: _statusFromRow(row['status'] as String?),
        title: row['title'] as String?,
        mediaTotal: (row['media_total'] as int?) ?? 0,
        mediaDone: (row['media_done'] as int?) ?? 0,
        mediaFailed: (row['media_failed'] as int?) ?? 0,
        bytesTotal: (row['bytes_total'] as int?) ?? 0,
        bytesDone: (row['bytes_done'] as int?) ?? 0,
        error: row['error'] as String?,
      );

  final String lessonId;
  final LearningDownloadStatus status;
  final String? title;
  final int mediaTotal;
  final int mediaDone;
  final int mediaFailed;
  final int bytesTotal;
  final int bytesDone;
  final String? error;

  /// 0..1 completion estimate, driven by media-file count (byte counts
  /// aren't known ahead of a file's own download, so they're informational
  /// only — shown as "x of y files" / total bytes, not used for the bar).
  double get fraction {
    if (status == LearningDownloadStatus.complete) return 1;
    if (mediaTotal > 0) return (mediaDone / mediaTotal).clamp(0, 1);
    return status == LearningDownloadStatus.downloading ? 0.05 : 0;
  }

  LearningDownloadProgress copyWith({
    LearningDownloadStatus? status,
    String? title,
    int? mediaTotal,
    int? mediaDone,
    int? mediaFailed,
    int? bytesTotal,
    int? bytesDone,
    String? error,
    bool clearError = false,
  }) =>
      LearningDownloadProgress(
        lessonId: lessonId,
        status: status ?? this.status,
        title: title ?? this.title,
        mediaTotal: mediaTotal ?? this.mediaTotal,
        mediaDone: mediaDone ?? this.mediaDone,
        mediaFailed: mediaFailed ?? this.mediaFailed,
        bytesTotal: bytesTotal ?? this.bytesTotal,
        bytesDone: bytesDone ?? this.bytesDone,
        error: clearError ? null : (error ?? this.error),
      );
}

class _MediaTarget {
  const _MediaTarget({
    required this.exerciseId,
    required this.type,
    required this.url,
  });
  final String exerciseId;
  final String type; // 'audio' | 'image'
  final String url;
}

/// Queues and executes downloads of full lesson content — exercises plus
/// their audio/image media (`Exercise.audioUrl`/`.imageUrl`) — so a student
/// can open and complete a "learn language" lesson with zero network.
///
/// This is additive to, and independent of, `LessonCache`
/// (`lib/core/cache/`), which only opportunistically caches content for
/// lessons never explicitly downloaded. Lesson-completion/answer-submit
/// offline queuing lives in `pending_writes` (feature `learning`), replayed
/// by `LearningSyncRunner` — leave that mechanism alone. This manager is
/// the pre-download path: once a lesson is downloaded,
/// `LearningProvider.loadExercises` serves it from here instead of making
/// a live call.
class CourseDownloadManager extends ChangeNotifier {
  CourseDownloadManager(this._api, this._repo, [this._connectivity]) {
    _connectivity?.addListener(_onConnectivityChanged);
    _resume();
  }

  static const _maxConcurrent = 2;

  final ApiClient _api;
  final LearningRepository _repo;
  final ConnectivityService? _connectivity;
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 45),
  ));

  Future<OfflineLocalDb> get _database => LearningOfflineDb.instance();

  Directory? _mediaDir;

  final List<String> _queue = [];
  final Set<String> _active = {};
  final Map<String, LearningDownloadProgress> _progress = {};

  List<LearningDownloadProgress> get downloads => _progress.values.toList()
    ..sort((a, b) => a.lessonId.compareTo(b.lessonId));

  LearningDownloadProgress? progressOf(String lessonId) => _progress[lessonId];

  bool isDownloaded(String lessonId) =>
      _progress[lessonId]?.status == LearningDownloadStatus.complete;

  @override
  void dispose() {
    _connectivity?.removeListener(_onConnectivityChanged);
    super.dispose();
  }

  void _onConnectivityChanged() {
    if (_connectivity?.isOnline == true) _pump();
  }

  // ── Resume in-flight/queued rows on start ───────────────────────
  Future<void> _resume() async {
    final db = await _database;
    final rows = await db.getAllLearningDownloads();
    for (final row in rows) {
      var prog = LearningDownloadProgress.fromRow(row);
      if (prog.status == LearningDownloadStatus.complete) {
        // OS restores and disk-cleanup tools may remove files independently
        // of our SQLite manifest. Revalidate before showing "Downloaded".
        final files = await db.getLearningMediaFiles(prog.lessonId);
        var missing = false;
        for (final media in files) {
          final localPath = media['local_path'] as String?;
          if (media['status'] != 'complete' ||
              localPath == null ||
              !await File(localPath).exists()) {
            missing = true;
            break;
          }
        }
        if (missing) {
          const message =
              'Some offline media files are missing. Retry the download.';
          await db.updateLearningDownloadFields(
              prog.lessonId, {'status': 'failed', 'error': message});
          prog = prog.copyWith(
              status: LearningDownloadStatus.failed, error: message);
        }
      }
      _progress[prog.lessonId] = prog;
      if (prog.status == LearningDownloadStatus.queued ||
          prog.status == LearningDownloadStatus.downloading) {
        _queue.add(prog.lessonId);
      }
    }
    notifyListeners();
    _pump();
  }

  // ── Public enqueue API ──────────────────────────────────────────
  Future<void> enqueueLesson(String lessonId, {String? title}) async {
    if (_progress[lessonId]?.status == LearningDownloadStatus.complete) return;
    if (_queue.contains(lessonId) || _active.contains(lessonId)) return;

    final db = await _database;
    final now = DateTime.now().toIso8601String();
    await db.upsertLearningDownload({
      'lesson_id': lessonId,
      'status': 'queued',
      'title': title,
      'exercises_json': null,
      'media_total': 0,
      'media_done': 0,
      'media_failed': 0,
      'bytes_total': 0,
      'bytes_done': 0,
      'error': null,
      'requested_at': now,
      'completed_at': null,
    });
    _progress[lessonId] = LearningDownloadProgress(
      lessonId: lessonId,
      status: LearningDownloadStatus.queued,
      title: title,
    );
    _queue.add(lessonId);
    notifyListeners();
    _pump();
  }

  /// Enqueues every lesson in [unitId] (fetched via [LearningRepository],
  /// so it works from the offline unit/lesson index when cached). No-ops
  /// (logging only) if the list can't be fetched live or from cache.
  Future<void> enqueueUnit(String unitId) async {
    try {
      final lessons = await _repo.getLessons(unitId);
      for (final l in lessons) {
        await enqueueLesson(l.id, title: l.title);
      }
    } catch (e) {
      debugPrint('enqueueUnit($unitId) error: $e');
    }
  }

  /// Enqueues every lesson in every unit of [courseId].
  Future<void> enqueueCourse(String courseId) async {
    // Download is an explicit paid action; never use a stale local Pro flag.
    // Check the account's current subscription OR purchased-course access.
    final response = await _api.get(
        '/learning/courses/${Uri.encodeComponent(courseId)}/offline-access');
    if (response.data is! Map || response.data['can_download'] != true) {
      throw StateError('Offline downloads require Pro or a purchased course.');
    }
    await _repo.getCourses();
    final units = await _repo.getUnits(courseId);
    if (units.isEmpty) {
      throw StateError('This course has no lessons to download.');
    }
    for (final unit in units) {
      await enqueueUnit(unit.id);
    }
  }

  // ── Delete ────────────────────────────────────────────────────
  Future<void> deleteDownload(String lessonId) async {
    // Never delete a file being written by an in-flight download.
    if (_active.contains(lessonId)) return;
    final db = await _database;
    final mediaFiles = await db.getLearningMediaFiles(lessonId);
    for (final row in mediaFiles) {
      final localPath = row['local_path'] as String?;
      if (localPath == null || localPath.isEmpty) continue;
      final stillReferenced =
          await db.hasOtherLearningReferences(localPath, lessonId);
      if (!stillReferenced) {
        try {
          final f = File(localPath);
          if (await f.exists()) await f.delete();
        } catch (_) {
          // Best effort — a stray file on disk is harmless.
        }
      }
    }
    await db.deleteLearningDownload(lessonId);
    _progress.remove(lessonId);
    _queue.remove(lessonId);
    notifyListeners();
  }

  // ── Worker loop ──────────────────────────────────────────────────
  void _pump() {
    if (_connectivity != null && !_connectivity!.isOnline) return;
    while (_active.length < _maxConcurrent && _queue.isNotEmpty) {
      final lessonId = _queue.removeAt(0);
      if (_active.contains(lessonId)) continue;
      if (_progress[lessonId]?.status == LearningDownloadStatus.complete) {
        continue;
      }
      _active.add(lessonId);
      _downloadLesson(lessonId);
    }
  }

  Future<void> _downloadLesson(String lessonId) async {
    final db = await _database;
    _setProgress(
      lessonId,
      (_progress[lessonId] ??
              LearningDownloadProgress(
                  lessonId: lessonId, status: LearningDownloadStatus.queued))
          .copyWith(
              status: LearningDownloadStatus.downloading, clearError: true),
    );
    await db.updateLearningDownloadFields(lessonId, {'status': 'downloading'});

    try {
      final res = await _api.get('/learning/lessons/$lessonId/exercises');
      final rawList = (res.data as List)
          .map((j) => Map<String, dynamic>.from(j as Map))
          .toList();
      final exercises = rawList.map(Exercise.fromJson).toList();

      final targets = <_MediaTarget>[];
      for (final ex in exercises) {
        final audio = ex.audioUrl;
        if (audio != null && audio.isNotEmpty && !audio.startsWith('file://')) {
          targets
              .add(_MediaTarget(exerciseId: ex.id, type: 'audio', url: audio));
        }
        final optionAudio = ex.metadata['option_audio'];
        if (optionAudio is List) {
          for (final entry in optionAudio) {
            if (entry is! Map || entry['reviewed'] != true) continue;
            final url = entry['audio_url']?.toString() ?? '';
            if (url.isNotEmpty && !url.startsWith('file://')) {
              targets.add(
                  _MediaTarget(exerciseId: ex.id, type: 'audio', url: url));
            }
          }
        }
        final image = ex.imageUrl;
        if (image != null && image.isNotEmpty && !image.startsWith('file://')) {
          targets
              .add(_MediaTarget(exerciseId: ex.id, type: 'image', url: image));
        }
      }

      await db.updateLearningDownloadFields(
          lessonId, {'media_total': targets.length});
      _setProgress(
          lessonId, _progress[lessonId]!.copyWith(mediaTotal: targets.length));

      final localByUrl = <String, String>{};
      var done = 0;
      var failed = 0;
      var bytesDone = 0;

      for (final target in targets) {
        try {
          final result = await _downloadMedia(lessonId, target);
          localByUrl[target.url] = result.localPath;
          bytesDone += result.bytes;
          done++;
        } catch (e) {
          failed++;
          await db.upsertLearningMediaFile({
            'lesson_id': lessonId,
            'exercise_id': target.exerciseId,
            'media_type': target.type,
            'remote_url': target.url,
            'local_path': null,
            'status': 'failed',
            'bytes_total': 0,
            'bytes_done': 0,
            'error': e.toString(),
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
        await db.updateLearningDownloadFields(lessonId, {
          'media_done': done,
          'media_failed': failed,
          'bytes_done': bytesDone,
          'bytes_total': bytesDone,
        });
        _setProgress(
          lessonId,
          _progress[lessonId]!.copyWith(
            mediaDone: done,
            mediaFailed: failed,
            bytesDone: bytesDone,
            bytesTotal: bytesDone,
          ),
        );
      }

      final rewritten = rawList.map((j) {
        final m = Map<String, dynamic>.from(j);
        for (final key in ['audioUrl', 'audio_url', 'imageUrl', 'image_url']) {
          final v = m[key];
          if (v is String && localByUrl.containsKey(v)) {
            m[key] = 'file://${localByUrl[v]}';
          }
        }
        final metadataRaw = m['metadata'];
        Map<String, dynamic>? metadata;
        if (metadataRaw is Map) {
          metadata = Map<String, dynamic>.from(metadataRaw);
        } else if (metadataRaw is String) {
          try {
            final decoded = jsonDecode(metadataRaw);
            if (decoded is Map) metadata = Map<String, dynamic>.from(decoded);
          } catch (_) {}
        }
        if (metadata != null && metadata['option_audio'] is List) {
          metadata['option_audio'] =
              (metadata['option_audio'] as List).map((entry) {
            if (entry is! Map) return entry;
            final option = Map<String, dynamic>.from(entry);
            final url = option['audio_url'];
            if (url is String && localByUrl.containsKey(url)) {
              option['audio_url'] = 'file://${localByUrl[url]}';
            }
            return option;
          }).toList();
          m['metadata'] = metadata;
        }
        return m;
      }).toList();

      // An incomplete media pack must not appear as fully offline-ready.
      final incomplete = failed > 0;
      final now = DateTime.now().toIso8601String();
      final error =
          failed > 0 ? '$failed of ${targets.length} media files failed' : null;

      await db.updateLearningDownloadFields(lessonId, {
        'status': incomplete ? 'failed' : 'complete',
        'exercises_json': jsonEncode(rewritten),
        'completed_at': now,
        'error': error,
      });
      _setProgress(
        lessonId,
        _progress[lessonId]!.copyWith(
          status: incomplete
              ? LearningDownloadStatus.failed
              : LearningDownloadStatus.complete,
          error: error,
          clearError: error == null,
        ),
      );
    } catch (e) {
      await db.updateLearningDownloadFields(
          lessonId, {'status': 'failed', 'error': e.toString()});
      _setProgress(
        lessonId,
        (_progress[lessonId] ??
                LearningDownloadProgress(
                    lessonId: lessonId, status: LearningDownloadStatus.failed))
            .copyWith(
                status: LearningDownloadStatus.failed, error: e.toString()),
      );
    } finally {
      _active.remove(lessonId);
      _pump();
    }
  }

  void _setProgress(String lessonId, LearningDownloadProgress prog) {
    _progress[lessonId] = prog;
    notifyListeners();
  }

  Future<_MediaResult> _downloadMedia(
    String lessonId,
    _MediaTarget target,
  ) async {
    final db = await _database;
    final dir = await _mediaDirectory();
    final ext = _extensionFor(target.url, target.type);
    // Dart String.hashCode can change between processes. Use a stable FNV-1a
    // hash so media survives app restarts and avoids collisions by URL.
    final filename = '${_stableMediaHash(_resolveUrl(target.url))}$ext';
    final file = File(p.join(dir.path, filename));

    if (await file.exists()) {
      final size = await file.length();
      if (size > 0) {
        await db.upsertLearningMediaFile({
          'lesson_id': lessonId,
          'exercise_id': target.exerciseId,
          'media_type': target.type,
          'remote_url': target.url,
          'local_path': file.path,
          'status': 'complete',
          'bytes_total': size,
          'bytes_done': size,
          'error': null,
          'updated_at': DateTime.now().toIso8601String(),
        });
        return _MediaResult(file.path, size);
      }
    }

    // Parallel lessons may share a URL; each job gets its own temporary file.
    final tmpPath = '${file.path}.${_stableMediaHash(lessonId)}.part';
    try {
      await _dio.download(_resolveUrl(target.url), tmpPath,
          options: Options(followRedirects: true));
    } catch (_) {
      final partial = File(tmpPath);
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
    final tmp = File(tmpPath);
    if (!await tmp.exists()) {
      throw StateError('Download produced no file for ${target.url}');
    }
    final downloadedBytes = await tmp.length();
    if (downloadedBytes == 0) {
      await tmp.delete();
      throw StateError('Empty media download for ${target.url}');
    }
    await tmp.rename(file.path);
    final size = await file.length();

    await db.upsertLearningMediaFile({
      'lesson_id': lessonId,
      'exercise_id': target.exerciseId,
      'media_type': target.type,
      'remote_url': target.url,
      'local_path': file.path,
      'status': 'complete',
      'bytes_total': size,
      'bytes_done': size,
      'error': null,
      'updated_at': DateTime.now().toIso8601String(),
    });
    return _MediaResult(file.path, size);
  }

  Future<Directory> _mediaDirectory() async {
    final cached = _mediaDir;
    if (cached != null) return cached;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'learning_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    _mediaDir = dir;
    return dir;
  }

  String _resolveUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return AppConfig.resolveAssetUrl(url) ?? url;
  }

  String _stableMediaHash(String value) {
    // FNV-1a 64 bit using BigInt: exact in both Dart VM and dart2js.
    // The original 64-bit integer literals cannot be represented by JS.
    final mask = BigInt.parse('ffffffffffffffff', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    var hash = BigInt.parse('cbf29ce484222325', radix: 16);
    for (final byte in utf8.encode(value)) {
      hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  String _extensionFor(String url, String mediaType) {
    final uri = Uri.tryParse(url);
    final last = (uri != null && uri.pathSegments.isNotEmpty)
        ? uri.pathSegments.last
        : '';
    final dot = last.lastIndexOf('.');
    if (dot != -1 && dot < last.length - 1 && last.length - dot <= 6) {
      return last.substring(dot);
    }
    return mediaType == 'audio' ? '.mp3' : '.jpg';
  }
}

class _MediaResult {
  const _MediaResult(this.localPath, this.bytes);
  final String localPath;
  final int bytes;
}
