import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import 'subject_home_screen.dart';
import 'mock_exam_list_screen.dart';
import 'mastery_screen.dart';
import 'review_screen.dart';
import '../../../widgets/daybook_ui/day_skeletons.dart';

class SchoolHomeScreen extends StatefulWidget {
  const SchoolHomeScreen({super.key});
  @override
  State<SchoolHomeScreen> createState() => _SchoolHomeScreenState();
}

class _SchoolHomeScreenState extends State<SchoolHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final lang = context.read<LocaleProvider>().locale.languageCode;
    await context.read<SchoolProvider>().load(lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SchoolProvider>();

    Widget child;
    if (p.loading) {
      child = const _SchoolSkeleton(key: ValueKey('loading'));
    } else if (p.error != null) {
      // A failed curriculum request used to look exactly like a school
      // with no grades or books. Surface the problem and permit a retry.
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      child = ListView(
        key: const ValueKey('school-load-error'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          DbEmptyState(
            icon: LucideIcons.wifiOff,
            title: ar
                ? 'تعذّر تحميل الكتب الدراسية'
                : context.t('ui.could_not_load_school_books'),
            body: ar
                ? 'تحقق من الاتصال ثم أعد المحاولة.'
                : context.t('auto.check_your_connection_and_try_again'),
            actionLabel: ar ? 'إعادة المحاولة' : 'Retry',
            onAction: _load,
          ),
        ],
      );
    } else {
      child = KeyedSubtree(
        key: ValueKey(p.isEnrolled ? 'enrolled' : 'picker'),
        child: p.isEnrolled
            ? _buildEnrolled(context, p)
            : _buildPicker(context, p),
      );
    }

    return Column(children: [
      if (p.loading || p.error != null || !p.isEnrolled)
        Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, '/school/downloads'),
              icon: const Icon(LucideIcons.cloudDownload, size: 18),
              label: Text(context.t('auto.downloads')),
            )),
      Expanded(
          child: RefreshIndicator(
        onRefresh: _load,
        child: AnimatedSwitcher(
          duration: DbMotion.base,
          switchInCurve: DbMotion.easeOut,
          switchOutCurve: DbMotion.easeIn,
          child: child,
        ),
      )),
    ]);
  }

  Widget _buildPicker(BuildContext context, SchoolProvider p) {
    final c = DbColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x4,
        DbSpace.x4,
        DbSpace.x4,
        DbSpace.x4 + kBottomNavReserve,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
          child: Text(
            context.t(
                'auto.pick_your_grade_to_start_studying_for_the_ministerial_exams'),
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ),
        const SizedBox(height: DbSpace.x2),
        if (p.grades.isEmpty)
          DbEmptyState(
            icon: LucideIcons.graduationCap,
            title: context.t('auto.no_grades_available'),
            body: context.t('auto.curriculum_content_isnt_published_yet'),
          )
        else
          ...p.grades.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x3),
                child: DbCard(
                  padding: EdgeInsets.zero,
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final isArabic =
                        Localizations.localeOf(context).languageCode == 'ar';
                    try {
                      // enroll() already refreshes the SchoolProvider;
                      // a second _load() caused duplicate requests and
                      // could race while opening the selected grade.
                      await p.enroll(g.id,
                          lang: context
                              .read<LocaleProvider>()
                              .locale
                              .languageCode);
                    } catch (error) {
                      debugPrint('[school] grade enrollment failed: $error');
                      if (!context.mounted) return;
                      messenger.showSnackBar(SnackBar(
                        content: Text(isArabic
                            ? 'تعذّر فتح الصف الدراسي. أعد المحاولة.'
                            : context.t(
                                'ui.could_not_open_this_grade_please_try_again')),
                      ));
                    }
                  },
                  child: DbListRow(
                    title: g.name,
                    leadingIcon:
                        g.isExamYear ? LucideIcons.star : LucideIcons.bookOpen,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (g.isExamYear) ...[
                          DbPill(
                              label: context.t('auto.exam_year'),
                              color: c.accent),
                          const SizedBox(width: DbSpace.x2),
                        ],
                        Icon(LucideIcons.chevronRight,
                            size: 18, color: c.textFaint),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildEnrolled(BuildContext context, SchoolProvider p) {
    final c = DbColors.of(context);
    final gradeId = p.curriculum!['grade_id'] as String;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x4,
        DbSpace.x4,
        DbSpace.x4,
        DbSpace.x4 + kBottomNavReserve,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
          child: Text(
            gradeId.replaceFirst('grade-', 'Grade '),
            style: DbType.heading.copyWith(color: c.text),
          ),
        ),
        const SizedBox(height: DbSpace.x2),

        // ── Mock exams — the primary CTA for this tab ──
        DbCard(
          color: c.primary,
          borderColor: c.primary,
          padding: const EdgeInsets.all(DbSpace.x5),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const MockExamListScreen())),
          child: Row(
            children: [
              const Icon(LucideIcons.clipboardList,
                  color: Colors.white, size: 28),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.t('page.mockExams'),
                      style: DbType.titleLg.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      context.t('auto.timed_exams_like_the_ministerial_format'),
                      style: DbType.caption
                          .copyWith(color: Colors.white.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.arrowRight, color: Colors.white, size: 20),
            ],
          ),
        ),

        const SizedBox(height: DbSpace.x3),
        DbCard(
          padding: const EdgeInsets.all(DbSpace.x4),
          onTap: () => Navigator.pushNamed(context, '/school/downloads'),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: DbRadius.rLg,
                ),
                alignment: Alignment.center,
                child: Icon(LucideIcons.cloudDownload,
                    color: c.textMuted, size: 22),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.t('auto.downloads'),
                        style: DbType.title.copyWith(color: c.text)),
                    const SizedBox(height: 3),
                    Text(
                      context.t('auto.lessons_saved_for_offline_use'),
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
            ],
          ),
        ),

        if (p.reviewDue > 0) ...[
          const SizedBox(height: DbSpace.x3),
          DbCard(
            padding: const EdgeInsets.all(DbSpace.x5),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReviewScreen()),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.accent.withValues(alpha: 0.14),
                    borderRadius: DbRadius.rLg,
                  ),
                  alignment: Alignment.center,
                  child: Icon(LucideIcons.calendarClock,
                      color: c.accent, size: 22),
                ),
                const SizedBox(width: DbSpace.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.t('ui.skill_due_for_review',
                            {'v0': (p.reviewDue).toString()}),
                        style: DbType.title.copyWith(color: c.text),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.t('auto.keep_mastered_skills_sharp'),
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.arrowRight, size: 18, color: c.textMuted),
              ],
            ),
          ),
        ],

        DbSectionHeader(
          title: Localizations.localeOf(context).languageCode == 'ar'
              ? 'كتب أضفتها إلى الصف'
              : 'Books added to my class',
          actionLabel: Localizations.localeOf(context).languageCode == 'ar'
              ? 'إضافة من المكتبة'
              : 'Add from library',
          onAction: () async {
            await Navigator.pushNamed(context, '/marketplace/library');
            if (mounted) await _load();
          },
        ),
        ...((p.curriculum?['library_imports_version'] == 1
                    ? (p.curriculum?['purchased_books'] as List?)
                    : null) ??
                [])
            .whereType<Map>()
            .map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: DbSpace.x3),
                  child: DbCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.menu_book_outlined),
                        title: Text(
                            (Localizations.localeOf(context).languageCode ==
                                            'ar'
                                        ? b['title_ar'] ?? b['title_en']
                                        : b['title_en'] ?? b['title_ar'])
                                    ?.toString() ??
                                ''),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () => Navigator.pushNamed(
                            context, '/school/books',
                            arguments: {'bookId': b['id'].toString()}),
                      )),
                )),

        DbSectionHeader(
          title: context.t('auto.subjects'),
          actionLabel: context.t('auto.my_mastery'),
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasteryScreen()),
          ),
        ),
        if (p.subjects.isEmpty)
          DbEmptyState(
            icon: LucideIcons.bookOpen,
            title: context.t('auto.no_subjects_yet'),
            body: context.t('auto.no_published_content_for_your_grade_yet'),
          )
        else
          ...p.subjects.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x3),
                child: DbCard(
                  padding: EdgeInsets.zero,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubjectHomeScreen(
                          gradeId: gradeId,
                          subjectId: s.id,
                          subjectName: s.name),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x4, vertical: DbSpace.x4),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _hexColor(s.color) ?? c.primary,
                            borderRadius: DbRadius.rLg,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            s.name.isNotEmpty ? s.name[0] : '?',
                            style: DbType.title.copyWith(color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: DbSpace.x3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.name,
                                style: DbType.title.copyWith(color: c.text),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isArabic
                                    ? '${s.lessonCount} درس'
                                    : context.t('ui.lesson',
                                        {'v0': (s.lessonCount).toString()}),
                                style:
                                    DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Icon(LucideIcons.chevronRight,
                            size: 18, color: c.textFaint),
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Color? _hexColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final h = hex.replaceFirst('#', '');
    if (h.length != 6) return null;
    return Color(int.parse('FF$h', radix: 16));
  }
}

class _SchoolSkeleton extends StatelessWidget {
  const _SchoolSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SchoolSkeleton();
}
