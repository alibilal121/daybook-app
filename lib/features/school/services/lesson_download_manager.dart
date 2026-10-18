import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/db/offline_local_db.dart';
import '../models/school_models.dart';
import 'school_api.dart';
import 'school_repository.dart';
import 'school_offline_access.dart';
import 'school_offline_content.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/connectivity_service.dart';

/// UI-facing status of a single lesson's offline download.
enum LessonDlStatus {
  /// Never requested — show the plain cloud-download icon.
  none,

  /// Requested, waiting for a download slot.
  queued,

  /// Actively fetching content/media.
  downloading,

  /// Content + every downloadable media file are on disk.
  complete,

  /// Content is on disk, but the only media referenced was a YouTube
  /// video (never downloadable) — still requires internet to play.
  unsupported,

  /// Something failed; retryable.
  failed,
}

class LessonDlProgress {
  const LessonDlProgress({required this.status, this.percent = 0, this.error});
  final LessonDlStatus status;

  /// 0..1 — meaningful while [status] is [LessonDlStatus.downloading].
  final double percent;
  final String? error;

  static const none = LessonDlProgress(status: LessonDlStatus.none);
}

class _MediaRef {
  _MediaRef({
    required this.blockId,
    required this.url,
    required this.mediaType,
    required this.isYoutube,
  });
  final String blockId;
  final String url;
  final String mediaType; // 'video' | 'audio' | 'image'
  final bool isYoutube;
}

class _Job {
  _Job(this.lessonId, this.lang);
  final String lessonId;
  final String lang;
  String get key => '$lessonId::$lang';
}

/// Drives background downloads of school lesson content + media for
/// offline use. A [ChangeNotifier] so screens can watch per-lesson
/// progress. The in-memory queue is rebuilt from any `school_downloads`
/// rows still `queued`/`downloading` on construction, so an interrupted
/// download (app killed mid-fetch) resumes on next launch.
class LessonDownloadManager extends ChangeNotifier {
  LessonDownloadManager(this._api, [this._connectivity]) {
    _connectivity?.addListener(_onConnectivityChanged);
    unawaited(_resumeInterrupted());
  }

  final SchoolApi _api;
  final ConnectivityService? _connectivity;
  bool _disposed = false;

  void _onConnectivityChanged() {
    if (_connectivity?.isOnline == true) _pump();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivity?.removeListener(_onConnectivityChanged);
    _mediaDio.close(force: true);
    super.dispose();
  }

  final Dio _mediaDio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(minutes: 5),
  ));

  Future<OfflineLocalDb> get _db => SchoolOfflineDb.instance();

  static const _maxConcurrentJobs = 2;
  static const _maxConcurrentMedia = 2;

  /// Device locale used for the `lang` column. Screens should call
  /// [setLanguage] once (e.g. from `LocaleProvider`) before enqueuing;
  /// every enqueue/progress method also accepts an explicit override.
  String _lang = 'en';
  void setLanguage(String lang) {
    if (lang.isNotEmpty) _lang = lang;
  }

  int _active = 0;
  final List<_Job> _queue = [];
  final Set<String> _canceledKeys = {};
  final Map<String, LessonDlProgress> _progress = {};

  String _key(String lessonId, String lang) => '$lessonId::$lang';

  // ── Public API ───────────────────────────────────────────────────
  LessonDlProgress progressOf(String lessonId, {String? lang}) {
    return _progress[_key(lessonId, lang ?? _lang)] ?? LessonDlProgress.none;
  }

  bool isDownloaded(String lessonId, {String? lang}) {
    final s = progressOf(lessonId, lang: lang).status;
    return s == LessonDlStatus.complete || s == LessonDlStatus.unsupported;
  }

  Future<void> enqueueLesson(String lessonId, {String? lang}) async {
    final useLang = lang ?? _lang;
    _lang = useLang;
    final key = _key(lessonId, useLang);
    final current = _progress[key];
    if (current != null &&
        (current.status == LessonDlStatus.downloading ||
            current.status == LessonDlStatus.queued)) {
      return;
    }

    // Free learners cannot use offline school downloads. A Pro session
    // obtains a bounded offline lease before any content is stored.
    try {
      final access = await _api.offlineAccess();
      await SchoolOfflineAccess.update(access);
      if (access['can_download'] != true) {
        _progress[key] = const LessonDlProgress(
          status: LessonDlStatus.failed,
          error: 'Erydu Pro is required for offline lessons.',
        );
        notifyListeners();
        return;
      }
    } catch (error) {
      _progress[key] = LessonDlProgress(
        status: LessonDlStatus.failed,
        error: 'Cannot verify offline access: $error',
      );
      notifyListeners();
      return;
    }

    final db = await _db;
    final existing = await db.getDownload(lessonId, lang: useLang);
    if (existing != null && existing['status'] == 'complete') {
      _progress[key] =
          const LessonDlProgress(status: LessonDlStatus.complete, percent: 1);
      notifyListeners();
      return;
    }

    _progress[key] = const LessonDlProgress(status: LessonDlStatus.queued);
    notifyListeners();

    await db.upsertDownload({
      'lesson_id': lessonId,
      'lang': useLang,
      'status': 'queued',
      'title': existing?['title'],
      'content_json': existing?['content_json'],
      'layout_html': existing?['layout_html'],
      'layout_css': existing?['layout_css'],
      'has_layout': existing?['has_layout'] ?? 0,
      'media_total': 0,
      'media_done': 0,
      'media_failed': 0,
      'bytes_total': 0,
      'bytes_done': 0,
      'error': null,
      'requested_at': DateTime.now().toIso8601String(),
      'completed_at': null,
    });

    _queue.add(_Job(lessonId, useLang));
    _pump();
  }

  Future<void> enqueueUnit(List<String> lessonIds) async {
    for (final id in lessonIds) {
      await enqueueLesson(id);
    }
  }

  Future<void> enqueueSubject(List<String> lessonIds) => enqueueUnit(lessonIds);

  /// Re-attempts a failed (or interrupted) download. Just re-enqueues —
  /// already-downloaded media files are detected on disk and skipped.
  Future<void> retryDownload(String lessonId, {String? lang}) =>
      enqueueLesson(lessonId, lang: lang);

  void cancelDownload(String lessonId, {String? lang}) {
    final useLang = lang ?? _lang;
    final key = _key(lessonId, useLang);
    _canceledKeys.add(key);
    _queue.removeWhere((j) => j.key == key);
    _progress[key] = const LessonDlProgress(
        status: LessonDlStatus.failed, error: 'Canceled');
    notifyListeners();
    unawaited(() async {
      try {
        final db = await _db;
        await db.updateDownloadFields(lessonId, useLang, {
          'status': 'failed',
          'error': 'Canceled',
        });
      } catch (_) {}
    }());
  }

  Future<void> deleteDownload(String lessonId, {String? lang}) async {
    final useLang = lang ?? _lang;
    final key = _key(lessonId, useLang);
    _canceledKeys.add(key);
    _queue.removeWhere((j) => j.key == key);

    final db = await _db;
    if (!kIsWeb) {
      try {
        final mediaRows = await db.getMediaFiles(lessonId);
        for (final row in mediaRows) {
          final localPath = row['local_path'] as String?;
          if (localPath == null || localPath.isEmpty) continue;
          final stillReferenced =
              await db.hasOtherReferences(localPath, lessonId);
          if (stillReferenced) continue;
          try {
            final f = File(localPath);
            if (await f.exists()) await f.delete();
          } catch (_) {}
        }
      } catch (_) {}
    }

    await db.deleteDownload(lessonId, lang: useLang);
    _progress.remove(key);
    notifyListeners();
  }

  /// Deletes every downloaded lesson (and their physical media files).
  Future<void> clearAll() async {
    final db = await _db;
    final rows = await db.getAllDownloads();
    for (final row in rows) {
      await deleteDownload(row['lesson_id'] as String,
          lang: row['lang'] as String);
    }
  }

  Future<List<Map<String, dynamic>>> allDownloadRows() async {
    final db = await _db;
    return db.getAllDownloads();
  }

  Future<List<Map<String, dynamic>>> mediaFilesFor(String lessonId) async {
    final db = await _db;
    return db.getMediaFiles(lessonId);
  }

  // ── Resume-on-launch ─────────────────────────────────────────────
  Future<void> _resumeInterrupted() async {
    try {
      final db = await _db;
      final rows = await db.getAllDownloads();
      for (final row in rows) {
        final status = row['status'] as String? ?? 'queued';
        final lessonId = row['lesson_id'] as String;
        final lang = row['lang'] as String;
        final key = _key(lessonId, lang);
        if (status == 'complete' || status == 'unsupported') {
          final media = await db.getMediaFiles(lessonId);
          var missing = row['content_json'] == null;
          for (final file in media) {
            if (file['is_youtube'] == 1) continue;
            final path = file['local_path'] as String?;
            if (file['status'] != 'complete' ||
                path == null ||
                !await File(path).exists() ||
                await File(path).length() == 0) {
              missing = true;
              break;
            }
          }
          if (missing) {
            const message =
                'Offline files are missing. Retry the download when connected.';
            await db.updateDownloadFields(
                lessonId, lang, {'status': 'failed', 'error': message});
            _progress[key] = const LessonDlProgress(
                status: LessonDlStatus.failed, error: message);
            continue;
          }
        }
        switch (status) {
          case 'complete':
            _progress[key] = const LessonDlProgress(
                status: LessonDlStatus.complete, percent: 1);
            break;
          case 'unsupported':
            _progress[key] = const LessonDlProgress(
                status: LessonDlStatus.unsupported, percent: 1);
            break;
          case 'failed':
            _progress[key] = LessonDlProgress(
                status: LessonDlStatus.failed, error: row['error'] as String?);
            break;
          default:
            _progress[key] =
                const LessonDlProgress(status: LessonDlStatus.queued);
            _queue.add(_Job(lessonId, lang));
        }
      }
      notifyListeners();
      _pump();
    } catch (e) {
      debugPrint('[LessonDownloadManager] resume failed: $e');
    }
  }

  // ── Queue runner ─────────────────────────────────────────────────
  void _pump() {
    if (_disposed || _connectivity?.isOnline == false) return;
    while (_active < _maxConcurrentJobs && _queue.isNotEmpty) {
      final job = _queue.removeAt(0);
      _active++;
      _runJob(job).whenComplete(() {
        _active--;
        _pump();
      });
    }
  }

  Future<void> _runJob(_Job job) async {
    final key = job.key;
    if (_canceledKeys.remove(key)) return;

    if (kIsWeb) {
      await _fail(job, 'Downloads are not supported on web.');
      return;
    }

    _progress[key] =
        const LessonDlProgress(status: LessonDlStatus.downloading, percent: 0);
    notifyListeners();

    final db = await _db;
    try {
      await db.updateDownloadFields(
          job.lessonId, job.lang, {'status': 'downloading'});

      // Resumed queues must revalidate membership; an earlier queued
      // download must not start after Pro has expired or been revoked.
      final access = await _api.offlineAccess();
      await SchoolOfflineAccess.update(access);
      if (access['can_download'] != true) {
        throw StateError('Erydu Pro is required for offline lessons.');
      }
      final row = await _api.getLesson(job.lessonId, job.lang);
      if (_canceledKeys.remove(key)) return;

      final title = (row['title'] ??
              row['title_en'] ??
              row['title_ar'] ??
              row['title_ku'] ??
              '')
          .toString();
      final contentJsonStr = packSchoolOfflineContent(row);
      final lesson = SchoolLessonDetail.fromJson(row);
      if (lesson.notPublished) {
        throw StateError('This lesson is not published yet.');
      }

      await db.updateDownloadFields(job.lessonId, job.lang, {
        'title': title,
        'content_json': contentJsonStr,
        'layout_html': lesson.layout?.html,
        'layout_css': lesson.layout?.css,
        'has_layout': lesson.hasLayout ? 1 : 0,
      });

      final refs =
          schoolOfflineMediaUrls(jsonDecode(contentJsonStr)).map((url) {
        final resolved = AppConfig.resolveAssetUrl(url) ?? url;
        return _MediaRef(
            blockId: 'document',
            url: resolved,
            mediaType: _classify('', _extOf(resolved)),
            isYoutube: _extractYouTubeId(resolved) != null);
      }).toList();
      final downloadable = refs.where((r) => !r.isYoutube).toList();
      final youtubeRefs = refs.where((r) => r.isYoutube).toList();

      await db.updateDownloadFields(job.lessonId, job.lang, {
        'media_total': downloadable.length,
        'media_done': 0,
        'media_failed': 0,
        'bytes_total': 0,
        'bytes_done': 0,
      });

      for (final yt in youtubeRefs) {
        await db.upsertMediaFile({
          'lesson_id': job.lessonId,
          'block_id': yt.blockId,
          'media_type': yt.mediaType,
          'remote_url': yt.url,
          'local_path': null,
          'status': 'unsupported',
          'is_youtube': 1,
          'bytes_total': 0,
          'bytes_done': 0,
          'error': null,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }

      final replacements = <String, String>{};
      var done = 0;
      var failed = 0;
      var bytesTotal = 0;

      Future<void> downloadOne(_MediaRef ref) async {
        if (_canceledKeys.contains(key)) return;
        final localPath = await _localPathFor(ref.url, ref.mediaType);
        final file = File(localPath);
        try {
          final exists = await file.exists();
          final size = exists ? await file.length() : 0;
          if (!exists || size <= 0) {
            await db.upsertMediaFile({
              'lesson_id': job.lessonId,
              'block_id': ref.blockId,
              'media_type': ref.mediaType,
              'remote_url': ref.url,
              'local_path': null,
              'status': 'downloading',
              'is_youtube': 0,
              'bytes_total': 0,
              'bytes_done': 0,
              'error': null,
              'updated_at': DateTime.now().toIso8601String(),
            });
            // Download to a `.part` sibling and rename only on success —
            // if the app is killed mid-download, the file left at
            // `localPath` is never a truncated/corrupt one, so a resumed
            // download can't mistake it for already-complete.
            final tmpPath = '$localPath.part';
            await _mediaDio.download(
              ref.url,
              tmpPath,
              onReceiveProgress: (_, __) => notifyListeners(),
            );
            final tmp = File(tmpPath);
            if (!await tmp.exists()) {
              throw StateError('Download produced no file for ${ref.url}');
            }
            if (await tmp.length() == 0) {
              await tmp.delete();
              throw StateError('Empty media download');
            }
            await tmp.rename(localPath);
          }
          final finalSize = await file.length();
          bytesTotal += finalSize;
          replacements[ref.url] = 'file://$localPath';
          done++;
          await db.upsertMediaFile({
            'lesson_id': job.lessonId,
            'block_id': ref.blockId,
            'media_type': ref.mediaType,
            'remote_url': ref.url,
            'local_path': localPath,
            'status': 'complete',
            'is_youtube': 0,
            'bytes_total': finalSize,
            'bytes_done': finalSize,
            'error': null,
            'updated_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          failed++;
          await db.upsertMediaFile({
            'lesson_id': job.lessonId,
            'block_id': ref.blockId,
            'media_type': ref.mediaType,
            'remote_url': ref.url,
            'local_path': null,
            'status': 'failed',
            'is_youtube': 0,
            'bytes_total': 0,
            'bytes_done': 0,
            'error': e.toString(),
            'updated_at': DateTime.now().toIso8601String(),
          });
        }

        final total = downloadable.length;
        final settled = done + failed;
        final percent = total == 0 ? 1.0 : settled / total;
        _progress[key] = LessonDlProgress(
            status: LessonDlStatus.downloading, percent: percent);
        notifyListeners();
        await db.updateDownloadFields(job.lessonId, job.lang, {
          'media_done': done,
          'media_failed': failed,
          'bytes_total': bytesTotal,
          'bytes_done': bytesTotal,
        });
      }

      var idx = 0;
      while (idx < downloadable.length) {
        if (_canceledKeys.contains(key)) break;
        final batch = downloadable.skip(idx).take(_maxConcurrentMedia).toList();
        await Future.wait(batch.map(downloadOne));
        idx += batch.length;
      }

      if (_canceledKeys.remove(key)) {
        await db.updateDownloadFields(
            job.lessonId, job.lang, {'status': 'failed', 'error': 'Canceled'});
        _progress[key] = const LessonDlProgress(
            status: LessonDlStatus.failed, error: 'Canceled');
        notifyListeners();
        return;
      }

      // Include original relative URLs as well as their resolved media URLs.
      final allReplacements = <String, String>{...replacements};
      for (final url in schoolOfflineMediaUrls(jsonDecode(contentJsonStr))) {
        final resolved = AppConfig.resolveAssetUrl(url) ?? url;
        if (replacements.containsKey(resolved)) {
          allReplacements[url] = replacements[resolved]!;
        }
      }
      final finalContent = packSchoolOfflineContent(row, allReplacements);

      if (failed > 0 && _connectivity?.isOnline == false) {
        throw StateError('Download paused while offline');
      }
      final youtubeOnly = downloadable.isEmpty && youtubeRefs.isNotEmpty;
      final hasFailures = failed > 0;
      final finalStatus =
          hasFailures ? 'failed' : (youtubeOnly ? 'unsupported' : 'complete');

      await db.updateDownloadFields(job.lessonId, job.lang, {
        'content_json': finalContent,
        'status': finalStatus,
        'error': hasFailures
            ? '$failed of ${downloadable.length} media file(s) failed to download.'
            : null,
        'completed_at': DateTime.now().toIso8601String(),
      });

      _progress[key] = hasFailures
          ? LessonDlProgress(
              status: LessonDlStatus.failed,
              error: '$failed of ${downloadable.length} media file(s) failed.')
          : LessonDlProgress(
              status: youtubeOnly
                  ? LessonDlStatus.unsupported
                  : LessonDlStatus.complete,
              percent: 1);
      notifyListeners();
    } catch (e) {
      if (!_disposed && _connectivity?.isOnline == false) {
        await db
            .updateDownloadFields(job.lessonId, job.lang, {'status': 'queued'});
        _progress[key] = const LessonDlProgress(status: LessonDlStatus.queued);
        if (!_queue.any((pending) => pending.key == key)) _queue.add(job);
        notifyListeners();
      } else {
        await _fail(job, e.toString());
      }
    }
  }

  Future<void> _fail(_Job job, String error) async {
    final key = job.key;
    _progress[key] =
        LessonDlProgress(status: LessonDlStatus.failed, error: error);
    notifyListeners();
    try {
      final db = await _db;
      await db.updateDownloadFields(
          job.lessonId, job.lang, {'status': 'failed', 'error': error});
    } catch (_) {}
  }

  // ── Media helpers ───────────────────────────────────────────────
  static const _videoExts = {'mp4', 'webm', 'mov', 'm3u8', 'mkv'};
  static const _audioExts = {'mp3', 'wav', 'm4a', 'ogg', 'aac'};
  static const _imageExts = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'svg'};

  String? _extOf(String url) {
    final path = Uri.tryParse(url)?.path ?? url;
    final m = RegExp(r'\.([A-Za-z0-9]{2,5})$').firstMatch(path);
    return m?.group(1)?.toLowerCase();
  }

  String _classify(String keyHint, String? ext) {
    if (ext != null) {
      if (_videoExts.contains(ext)) return 'video';
      if (_audioExts.contains(ext)) return 'audio';
      if (_imageExts.contains(ext)) return 'image';
    }
    if (keyHint.contains('video')) return 'video';
    if (keyHint.contains('audio')) return 'audio';
    return 'image';
  }

  /// Identical regex to `VideoBlock._extractYouTubeId` — kept in sync so
  /// the scanner flags exactly the URLs the renderer treats as YouTube.
  static String? _extractYouTubeId(String url) {
    if (url.isEmpty) return null;
    final m = RegExp(
      r'(?:youtube(?:-nocookie)?\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/|v/)|youtu\.be/)([A-Za-z0-9_-]{11})',
    ).firstMatch(url);
    return m?.group(1);
  }

  // ── Local storage ────────────────────────────────────────────────
  Future<String> _localMediaDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'lesson_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  String _extFor(String url, String mediaType) {
    final ext = _extOf(url);
    if (ext != null) return ext;
    switch (mediaType) {
      case 'video':
        return 'mp4';
      case 'audio':
        return 'mp3';
      default:
        return 'jpg';
    }
  }

  Future<String> _localPathFor(String url, String mediaType) async {
    final dir = await _localMediaDir();
    final hash = stableSchoolMediaHash(url);
    final ext = _extFor(url, mediaType);
    return p.join(dir, '$hash.$ext');
  }
}
