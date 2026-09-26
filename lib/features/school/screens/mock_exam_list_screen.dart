import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import 'mock_exam_runner_screen.dart';

class MockExamListScreen extends StatefulWidget {
  const MockExamListScreen({super.key});
  @override
  State<MockExamListScreen> createState() => _MockExamListScreenState();
}

class _MockExamListScreenState extends State<MockExamListScreen> {
  List<Map<String, dynamic>>? _exams;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = false);
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final sp = context.read<SchoolProvider>();
    final cur = sp.curriculum;
    final gradeId = cur?['grade_id'] as String?;
    if (gradeId == null) {
      setState(() => _exams = []);
      return;
    }
    try {
      final exams = await sp.listAssessments(gradeId, lang);
      if (mounted) setState(() => _exams = exams);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Widget body;
    if (_error) {
      body = DbEmptyState(
        key: const ValueKey('error'),
        icon: LucideIcons.cloudOff,
        title: context.t('auto.couldnt_load_mock_exams'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      );
    } else if (_exams == null) {
      body = const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.all(DbSpace.x4),
        child: Column(
          children: [
            DbCourseCardSkeleton(),
            SizedBox(height: DbSpace.x3),
            DbCourseCardSkeleton(),
          ],
        ),
      );
    } else if (_exams!.isEmpty) {
      body = DbEmptyState(
        key: ValueKey('empty'),
        icon: LucideIcons.clipboardList,
        title: context.t('auto.no_mock_exams_yet'),
        body: context.t('auto.no_mock_exams_published_yet_for_your_grade'),
      );
    } else {
      body = ListView.builder(
        key: const ValueKey('loaded'),
        padding: const EdgeInsets.all(DbSpace.x4),
        itemCount: _exams!.length,
        itemBuilder: (_, i) {
          final e = _exams![i];
          return Padding(
            padding: const EdgeInsets.only(bottom: DbSpace.x3),
            child: DbCard(
              padding: const EdgeInsets.all(DbSpace.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (e['kind'] ?? '').toString().toUpperCase(),
                    style: DbType.label.copyWith(color: c.textFaint),
                  ),
                  const SizedBox(height: DbSpace.x2),
                  Text(
                      (e['title'] ?? e['title_en'] ?? e['code'] ?? '')
                          .toString(),
                      style: DbType.titleLg.copyWith(color: c.text)),
                  const SizedBox(height: DbSpace.x3),
                  Row(children: [
                    Icon(LucideIcons.timer, size: 14, color: c.textMuted),
                    const SizedBox(width: 4),
                    Text('${e['duration_minutes']} min',
                        style: DbType.caption.copyWith(color: c.textMuted)),
                    const SizedBox(width: DbSpace.x4),
                    Icon(LucideIcons.barChart, size: 14, color: c.textMuted),
                    const SizedBox(width: 4),
                    Text('${e['blueprint_count']} sections',
                        style: DbType.caption.copyWith(color: c.textMuted)),
                  ]),
                  const SizedBox(height: DbSpace.x4),
                  DbButton(
                    label: context.t('auto.start_exam'),
                    expand: true,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MockExamRunnerScreen(
                        assessmentId: e['id'].toString(),
                        durationMinutes: (e['duration_minutes'] as num?)?.toInt(),
                      ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('page.mockExams')),
        actions: [
          // Exam history lives here now that it's no longer a nav item.
          IconButton(
            tooltip: context.t('page.examHistory'),
            icon: const Icon(LucideIcons.history),
            onPressed: () => Navigator.pushNamed(context, '/school/exam-history'),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: body,
      ),
    );
  }
}
