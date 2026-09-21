import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({super.key, required this.courseId});
  final String courseId;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Map<String, dynamic>? _course;
  List<Map<String, dynamic>> _units = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    try {
      final r1 = await api.get('/learning/courses/${widget.courseId}');
      final r2 = await api.get('/learning/courses/${widget.courseId}/units');
      if (!mounted) return;
      setState(() {
        _course = Map<String, dynamic>.from(r1.data as Map);
        _units = (r2.data as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _str(Map<String, dynamic> m, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final c = DbColors.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 6),
        ),
      );
    }
    if (_error != null || _course == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('page.course'))),
        body: DbEmptyState(
          icon: LucideIcons.alertCircle,
          title: t.t('common.error'),
          actionLabel: t.t('common.retry'),
          onAction: _load,
        ),
      );
    }

    final course = _course!;
    final title = _str(course, ['title', 'name', 'title_ar'], t.t('page.course'));
    final description = _str(course, ['description', 'summary', 'description_ar']);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(title)),
      body: _units.isEmpty
          ? DbEmptyState(
              icon: LucideIcons.bookOpen,
              title: 'No units yet',
              body: description.isNotEmpty ? description : null,
            )
          : ListView(
              padding: const EdgeInsets.all(DbSpace.x4),
              children: [
                if (description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DbSpace.x4),
                    child: Text(
                      description,
                      style: DbType.body.copyWith(color: c.textMuted, height: 1.5),
                    ),
                  ),
                ..._units.map((u) => _unitCard(u, t, c)),
                const SizedBox(height: DbSpace.x6),
              ],
            ),
    );
  }

  Widget _unitCard(Map<String, dynamic> u, dynamic t, DbColors c) {
    final lessons = ((u['lessons'] as List?) ?? []).cast<Map>();
    final title = _str(Map<String, dynamic>.from(u), ['title', 'name', 'title_ar']);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x4),
      child: DbCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(DbSpace.x4),
              child: Text(title, style: DbType.titleLg.copyWith(color: c.text)),
            ),
            Divider(height: 1, color: c.border),
            for (var i = 0; i < lessons.length; i++) ...[
              Builder(builder: (context) {
                final m = Map<String, dynamic>.from(lessons[i]);
                final lt = _str(m, ['title', 'name', 'title_ar']);
                final id = _str(m, ['id']);
                return DbListRow(
                  title: lt,
                  trailing: Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
                  onTap: () {
                    Navigator.pushNamed(context, '/exercise', arguments: {
                      'lessonId': id,
                      'lessonTitle': lt,
                      'unitTitle': title,
                    });
                  },
                );
              }),
              if (i < lessons.length - 1)
                Divider(height: 1, color: c.border, indent: DbSpace.x4, endIndent: DbSpace.x4),
            ],
          ],
        ),
      ),
    );
  }
}
