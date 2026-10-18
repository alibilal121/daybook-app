import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';
import 'services/course_download_manager.dart';

/// Lightweight "manage offline downloads" view for the learn-language
/// feature — a functional list with progress + delete, kept intentionally
/// simple (this is the secondary of two parallel download systems being
/// built right now; polish can come later).
class LearningDownloadsScreen extends StatelessWidget {
  const LearningDownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('auto.offline_downloads'))),
      body: SafeArea(
        child: Consumer<CourseDownloadManager>(
          builder: (context, mgr, _) {
            final items = mgr.downloads;
            if (items.isEmpty) {
              return DbEmptyState(
                icon: LucideIcons.downloadCloud,
                title: context.t('auto.no_downloads_yet'),
                body: context.t(
                    'auto.download_a_lesson_unit_or_course_from_learn_to_use_it_with_n'),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(DbSpace.x4),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x3),
              itemBuilder: (context, i) {
                final d = items[i];
                return _DownloadRow(
                  progress: d,
                  onDelete: () => mgr.deleteDownload(d.lessonId),
                  onRetry: d.status == LearningDownloadStatus.failed
                      ? () => mgr.enqueueLesson(d.lessonId, title: d.title)
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow(
      {required this.progress, required this.onDelete, this.onRetry});

  final LearningDownloadProgress progress;
  final VoidCallback onDelete;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    String statusLabel;
    Color statusColor;
    switch (progress.status) {
      case LearningDownloadStatus.queued:
        statusLabel = context.t('auto.queued');
        statusColor = c.textMuted;
        break;
      case LearningDownloadStatus.downloading:
        statusLabel = progress.mediaTotal > 0
            ? '${context.t('auto.downloading_2')} ${progress.mediaDone}/${progress.mediaTotal}'
            : context.t('auto.downloading_2');
        statusColor = c.primary;
        break;
      case LearningDownloadStatus.complete:
        statusLabel = context.t('auto.downloaded');
        statusColor = c.success;
        break;
      case LearningDownloadStatus.failed:
        statusLabel = progress.error ?? context.t('auto.failed');
        statusColor = c.danger;
        break;
    }

    final indeterminate =
        progress.status == LearningDownloadStatus.downloading &&
            progress.mediaTotal == 0;

    void openLesson() => Navigator.pushNamed(context, '/exercise', arguments: {
          'lessonId': progress.lessonId,
          'lessonTitle': progress.title,
        });
    return DbCard(
      onTap: progress.status == LearningDownloadStatus.complete
          ? openLesson
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (progress.title?.isNotEmpty ?? false)
                      ? progress.title!
                      : progress.lessonId,
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (progress.status == LearningDownloadStatus.complete)
                IconButton(
                  onPressed: openLesson,
                  icon: Icon(LucideIcons.bookOpen, size: 18, color: c.primary),
                  tooltip: context.t('common.open'),
                ),
              if (onRetry != null)
                IconButton(
                  onPressed: onRetry,
                  icon: Icon(LucideIcons.refreshCw, size: 18, color: c.primary),
                  tooltip: context.t('ui.retry_failed_download'),
                  visualDensity: VisualDensity.compact,
                ),
              IconButton(
                onPressed: progress.status == LearningDownloadStatus.downloading
                    ? null
                    : onDelete,
                icon: Icon(LucideIcons.trash2, size: 18, color: c.danger),
                tooltip: context.t('auto.remove_download'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: indeterminate ? null : progress.fraction,
              minHeight: 6,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: DbSpace.x1),
          Text(statusLabel, style: DbType.caption.copyWith(color: statusColor)),
        ],
      ),
    );
  }
}
