part of 'subject_home_screen.dart';

class _LessonDownloadIcon extends StatelessWidget {
  const _LessonDownloadIcon({required this.lessonId, required this.isAr});
  final String lessonId;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final mgr = context.watch<LessonDownloadManager>();
    final progress = mgr.progressOf(lessonId);

    switch (progress.status) {
      case LessonDlStatus.queued:
      case LessonDlStatus.downloading:
        return SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            value: progress.status == LessonDlStatus.downloading &&
                    progress.percent > 0
                ? progress.percent
                : null,
            color: c.primary,
          ),
        );
      case LessonDlStatus.complete:
        return Icon(LucideIcons.cloudCheck, size: 18, color: c.success);
      case LessonDlStatus.unsupported:
        return Tooltip(
          message: isAr
              ? 'يتطلب اتصالاً بالإنترنت'
              : context.t('auto.requires_internet'),
          child: const EryduArt('offline', size: 23, fallback: '📵'),
        );
      case LessonDlStatus.failed:
        return Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => mgr.retryDownload(lessonId),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Tooltip(
                message: isAr ? 'إعادة المحاولة' : context.t('common.retry'),
                child: Icon(LucideIcons.refreshCw, size: 16, color: c.danger),
              ),
            ),
          ),
        );
      case LessonDlStatus.none:
        return Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              final role = context.read<AuthProvider>().user?.role;
              if (context.read<ProProvider>().isPro ||
                  const {'admin', 'developer', 'teacher'}.contains(role)) {
                mgr.enqueueLesson(lessonId);
              } else {
                Navigator.pushNamed(context, '/pro');
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Tooltip(
                message: isAr
                    ? 'تنزيل للاستخدام دون اتصال'
                    : context.t('auto.download_for_offline'),
                child: const EryduArt('download', size: 22, fallback: '📥'),
              ),
            ),
          ),
        );
    }
  }
}

// ── Value types ────────────────────────────────────────────────────
