import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../services/lesson_download_manager.dart';

class _LessonLocation {
  _LessonLocation(this.subjectName, this.unitTitle);
  final String subjectName;
  final String unitTitle;
}

/// Manage every lesson downloaded for offline use — grouped by
/// subject/unit, with size, status, per-item delete/retry, and a
/// "clear all" action.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  final Map<String, _LessonLocation> _locations = {};
  final Map<String, int> _sizeBytes = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final mgr = context.read<LessonDownloadManager>();
    final rows = await mgr.allDownloadRows();

    // Best-effort grouping by subject/unit — reuses SchoolProvider, which
    // is already offline-aware (reads the cached curriculum index when
    // there's no network), so this works offline too.
    try {
      if (!mounted) return;
      final sp = context.read<SchoolProvider>();
      final lang = context.read<LocaleProvider>().locale.languageCode;
      final gradeId = sp.curriculum?['grade_id'] as String?;
      if (gradeId != null) {
        for (final subject in sp.subjects) {
          try {
            final terms = await sp.cachedSubjectTree(gradeId, subject.id, lang);
            for (final term in terms) {
              for (final unit in term.units) {
                for (final lesson in unit.lessons) {
                  _locations[lesson.id] =
                      _LessonLocation(subject.name, unit.title);
                }
              }
            }
          } catch (_) {}
        }
      }
    } catch (_) {}

    for (final row in rows) {
      final lessonId = row['lesson_id'] as String;
      var size = ((row['content_json'] as String?)?.length ?? 0);
      try {
        final media = await mgr.mediaFilesFor(lessonId);
        for (final m in media) {
          size += (m['bytes_total'] as int?) ?? 0;
        }
      } catch (_) {}
      _sizeBytes[lessonId] = size;
    }

    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'complete':
        return isAr ? 'مكتمل' : context.t('auto.downloaded');
      case 'unsupported':
        return isAr
            ? 'يتطلب اتصالاً (فيديو)'
            : context.t('auto.requires_internet_video');
      case 'downloading':
        return isAr ? 'جارٍ التنزيل' : context.t('auto.downloading');
      case 'queued':
        return isAr ? 'في الانتظار' : context.t('auto.queued');
      case 'failed':
        return isAr ? 'فشل' : context.t('auto.failed');
      default:
        return status;
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _confirmDelete(
      String lessonId, String lang, String title, bool isAr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isAr ? 'حذف التنزيل؟' : context.t('auto.delete_download')),
        content: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(isAr ? 'إلغاء' : context.t('common.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(isAr ? 'حذف' : context.t('common.delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context
        .read<LessonDownloadManager>()
        .deleteDownload(lessonId, lang: lang);
    _load();
  }

  Future<void> _confirmClearAll(bool isAr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isAr
            ? 'مسح كل التنزيلات؟'
            : context.t('auto.clear_all_downloads_2')),
        content: Text(isAr
            ? 'سيتم حذف جميع الدروس المنزّلة من هذا الجهاز.'
            : context.t(
                'auto.this_removes_every_downloaded_lesson_from_this_device')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(isAr ? 'إلغاء' : context.t('common.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(isAr ? 'مسح الكل' : context.t('auto.clear_all')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<LessonDownloadManager>().clearAll();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: c.bg,
      appBar:
          AppBar(title: Text(isAr ? 'التنزيلات' : context.t('auto.downloads'))),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(DbSpace.x4),
                  child: DbListSkeleton(rows: 4, showAvatar: false),
                )
              : _rows.isEmpty
                  ? _emptyState(isAr)
                  : _buildList(c, isAr),
        ),
      ),
    );
  }

  Widget _emptyState(bool isAr) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          DbEmptyState(
            icon: LucideIcons.cloudDownload,
            title: isAr
                ? 'لا توجد دروس منزّلة'
                : context.t('auto.no_downloads_yet'),
            body: isAr
                ? 'نزّل الدروس لتتمكن من فتحها دون اتصال بالإنترنت.'
                : context.t(
                    'auto.download_lessons_to_open_them_without_an_internet_connection'),
          ),
        ],
      );

  Widget _buildList(DbColors c, bool isAr) {
    // Group rows by subject → unit, preserving encounter order.
    final grouped = <String, Map<String, List<Map<String, dynamic>>>>{};
    for (final row in _rows) {
      final lessonId = row['lesson_id'] as String;
      final loc = _locations[lessonId];
      final subjectName =
          loc?.subjectName ?? (isAr ? 'أخرى' : context.t('auto.other'));
      final unitTitle = loc?.unitTitle ??
          (isAr ? 'غير مصنّف' : context.t('auto.uncategorized'));
      grouped.putIfAbsent(subjectName, () => {});
      grouped[subjectName]!.putIfAbsent(unitTitle, () => []);
      grouped[subjectName]![unitTitle]!.add(row);
    }

    final totalBytes = _rows.fold<int>(
        0, (n, r) => n + (_sizeBytes[r['lesson_id'] as String] ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        DbCard(
          padding: const EdgeInsets.all(DbSpace.x4),
          child: Row(
            children: [
              Icon(LucideIcons.hardDrive, color: c.textMuted, size: 20),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Text(
                  isAr
                      ? '${_rows.length} درس منزّل · ${_formatBytes(totalBytes)}'
                      : context.t('ui.lesson_downloaded', {
                          'v0': (_rows.length).toString(),
                          'v2': (_formatBytes(totalBytes)).toString()
                        }),
                  style: DbType.body.copyWith(color: c.text),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DbSpace.x5),
        for (final subjectEntry in grouped.entries) ...[
          DbSectionHeader(title: subjectEntry.key),
          for (final unitEntry in subjectEntry.value.entries) ...[
            Padding(
              padding:
                  const EdgeInsets.only(bottom: DbSpace.x2, top: DbSpace.x1),
              child: Text(
                unitEntry.key,
                style: DbType.caption
                    .copyWith(color: c.textFaint, fontWeight: FontWeight.w700),
              ),
            ),
            for (final row in unitEntry.value) ...[
              _downloadRow(c, row, isAr),
              const SizedBox(height: DbSpace.x2),
            ],
          ],
          const SizedBox(height: DbSpace.x3),
        ],
        const SizedBox(height: DbSpace.x4),
        DbButton(
          label:
              isAr ? 'مسح كل التنزيلات' : context.t('auto.clear_all_downloads'),
          variant: DbButtonVariant.danger,
          onPressed: () => _confirmClearAll(isAr),
        ),
      ],
    );
  }

  Widget _downloadRow(DbColors c, Map<String, dynamic> row, bool isAr) {
    final lessonId = row['lesson_id'] as String;
    final rowLang = row['lang'] as String? ?? 'en';
    final title = (row['title'] as String?)?.trim();
    final mgr = context.watch<LessonDownloadManager>();
    final progress = mgr.progressOf(lessonId, lang: rowLang);
    final status = progress.status == LessonDlStatus.none
        ? row['status'] as String? ?? 'queued'
        : progress.status.name;
    final error = progress.error ?? row['error'] as String?;
    final bytes = _sizeBytes[lessonId] ?? 0;
    final inFlight = status == 'downloading' || status == 'queued';

    final canOpen = status == 'complete' || status == 'unsupported';
    return DbCard(
      onTap: canOpen
          ? () => Navigator.pushNamed(context, '/school/lessons',
              arguments: {'lessonId': lessonId, 'lang': rowLang})
          : null,
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (title == null || title.isEmpty) ? lessonId : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.title.copyWith(color: c.text, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_statusLabel(status, isAr)} · ${_formatBytes(bytes)}',
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
                if (inFlight) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: DbRadius.rPill,
                    child: LinearProgressIndicator(
                      value: progress.status == LessonDlStatus.downloading &&
                              progress.percent > 0
                          ? progress.percent
                          : null,
                      minHeight: 4,
                      backgroundColor: c.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation(c.primary),
                    ),
                  ),
                ],
                if (status == 'failed' &&
                    error != null &&
                    error.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(error, style: DbType.caption.copyWith(color: c.danger)),
                ],
              ],
            ),
          ),
          if (canOpen)
            IconButton(
              tooltip: context.t('common.open'),
              onPressed: () => Navigator.pushNamed(context, '/school/lessons',
                  arguments: {'lessonId': lessonId, 'lang': rowLang}),
              icon: Icon(LucideIcons.bookOpen, color: c.primary, size: 18),
            ),
          if (status == 'failed')
            IconButton(
              icon: Icon(LucideIcons.refreshCw, color: c.primary, size: 18),
              tooltip: isAr ? 'إعادة المحاولة' : context.t('common.retry'),
              onPressed: () => mgr.retryDownload(lessonId, lang: rowLang),
            ),
          IconButton(
            icon: Icon(LucideIcons.trash2, color: c.danger, size: 18),
            tooltip: isAr ? 'حذف' : context.t('common.delete'),
            onPressed: () => _confirmDelete(lessonId, rowLang,
                (title == null || title.isEmpty) ? lessonId : title, isAr),
          ),
        ],
      ),
    );
  }
}
