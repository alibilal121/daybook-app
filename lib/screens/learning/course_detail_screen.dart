import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';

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
    final p = AppPalette.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }
    if (_error != null || _course == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('page.course'))),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(t.t('common.error')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                child: Text(t.t('common.retry')),
              ),
            ],
          ),
        ),
      );
    }

    final course = _course!;
    final title = _str(course, ['title', 'name', 'title_ar'], t.t('page.course'));
    final description = _str(course, ['description', 'summary', 'description_ar']);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(description,
                  style: TextStyle(color: p.slate, height: 1.5)),
            ),
          ..._units.map((u) => _unitCard(u, t, p)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _unitCard(Map<String, dynamic> u, dynamic t, AppPalette p) {
    final lessons = ((u['lessons'] as List?) ?? []).cast<Map>();
    final title = _str(Map<String, dynamic>.from(u), ['title', 'name', 'title_ar']);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
          const Divider(height: 1),
          ...lessons.map((l) {
            final m = Map<String, dynamic>.from(l);
            final lt = _str(m, ['title', 'name', 'title_ar']);
            final id = _str(m, ['id']);
            return ListTile(
              title: Text(lt),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pushNamed(context, '/exercise', arguments: {
                  'lessonId': id,
                  'lessonTitle': lt,
                  'unitTitle': title,
                });
              },
            );
          }).toList(),
        ],
      ),
    );
  }
}
