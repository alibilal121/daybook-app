import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import 'subject_home_screen.dart';
import 'mock_exam_list_screen.dart';
import 'mastery_screen.dart';
import 'review_screen.dart';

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

  void _load() {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    context.read<SchoolProvider>().load(lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SchoolProvider>();

    Widget child;
    if (p.loading) {
      child = const _SchoolSkeleton(key: ValueKey('loading'));
    } else {
      child = KeyedSubtree(
        key: ValueKey(p.isEnrolled ? 'enrolled' : 'picker'),
        child: p.isEnrolled
            ? _buildEnrolled(context, p)
            : _buildPicker(context, p),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: child,
      ),
    );
  }

  Widget _buildPicker(BuildContext context, SchoolProvider p) {
    final c = DbColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x4),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
          child: Text(
            'Pick your grade to start studying for the ministerial exams.',
            style: DbType.body.copyWith(color: c.textMuted),
          ),
        ),
        const SizedBox(height: DbSpace.x2),
        if (p.grades.isEmpty)
          const DbEmptyState(
            icon: LucideIcons.graduationCap,
            title: 'No grades available',
            body: 'Curriculum content isn\'t published yet.',
          )
        else
          ...p.grades.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: DbSpace.x3),
                child: DbCard(
                  padding: EdgeInsets.zero,
                  onTap: () async {
                    await p.enroll(g.id);
                    if (context.mounted) _load();
                  },
                  child: DbListRow(
                    title: g.name,
                    leadingIcon: g.isExamYear ? LucideIcons.star : LucideIcons.bookOpen,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (g.isExamYear) ...[
                          DbPill(label: 'Exam year', color: c.accent),
                          const SizedBox(width: DbSpace.x2),
                        ],
                        Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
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
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x4),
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
              const Icon(LucideIcons.clipboardList, color: Colors.white, size: 28),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Mock exams',
                      style: DbType.titleLg.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Timed exams like the ministerial format',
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
                  child: Icon(LucideIcons.calendarClock, color: c.accent, size: 22),
                ),
                const SizedBox(width: DbSpace.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${p.reviewDue} skill${p.reviewDue == 1 ? '' : 's'} due for review',
                        style: DbType.title.copyWith(color: c.text),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Keep mastered skills sharp',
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
          title: 'Subjects',
          actionLabel: 'My mastery',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasteryScreen()),
          ),
        ),
        if (p.subjects.isEmpty)
          const DbEmptyState(
            icon: LucideIcons.bookOpen,
            title: 'No subjects yet',
            body: 'No published content for your grade yet.',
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
                          gradeId: gradeId, subjectId: s.id, subjectName: s.name),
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
                                '${s.lessonCount} lesson${s.lessonCount == 1 ? '' : 's'}',
                                style: DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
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
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x4),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        DbCourseCardSkeleton(),
        SizedBox(height: DbSpace.x3),
        DbCourseCardSkeleton(),
        SizedBox(height: DbSpace.x5),
        DbListSkeleton(rows: 4, showAvatar: true),
      ],
    );
  }
}
