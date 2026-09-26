import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../models/lesson.dart';
import '../../providers/locale_provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/learning/lesson_path.dart';

/// Native port of React's CourseDetail.jsx.
///
/// App bar: back · flag emoji · 🌐 · title  (matches React's shared AppBar
/// with `icon: course.icon` and a `titleTrailing` globe).
///
/// Body: one `UnitSection` per unit — emerald banner + winding lesson
/// path. Replaces the older flat `DbListRow` layout.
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
  int _reviewDue = 0;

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
      _loadReviewDue();
      // Persist for the next cold start — mirrors React's setLearningCourseId.
      if (mounted) {
        context
            .read<LearningProvider>()
            .setLearningCourseId(widget.courseId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  // Spaced-repetition words due in this course (0 when none / not signed in).
  Future<void> _loadReviewDue() async {
    try {
      final r = await context.read<ApiClient>().get('/learning/review/count',
          queryParams: {'courseId': widget.courseId});
      final n = r.data is Map ? (r.data['due'] as num?)?.toInt() ?? 0 : 0;
      if (mounted) setState(() => _reviewDue = n);
    } catch (_) {}
  }

  String _str(Map<String, dynamic> m, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return fallback;
  }

  /// Converts one raw lesson map from the units payload into a `Lesson`.
  /// The API returns lessons nested inside each unit (`unit.lessons`),
  /// and `Lesson.fromJson` already understands the server's field names.
  Lesson _toLesson(Map<String, dynamic> raw) {
    try {
      return Lesson.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      // Defensive fallback — should not happen in normal traffic.
      return Lesson(
        id: raw['id']?.toString() ?? '',
        unitId: raw['unit_id']?.toString() ?? '',
        title: raw['title']?.toString() ?? '',
        description: raw['description']?.toString() ?? '',
        orderNumber: (raw['order_number'] as num?)?.toInt() ?? 0,
        type: raw['type']?.toString() ?? 'lesson',
        xpReward: (raw['xp_reward'] as num?)?.toInt() ?? 0,
        estimatedTime: (raw['estimated_time'] as num?)?.toInt() ?? 0,
      );
    }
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
    final flagEmoji = _str(course, ['icon']);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            // Language flag — matches React's course.icon next to the title.
            if (flagEmoji.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  flagEmoji,
                  style: const TextStyle(fontSize: 20, height: 1.0),
                ),
              ),
            // Globe — the "All courses" escape hatch.
            // Routes to /learn with {browse: true}, which tells CoursesScreen
            // to skip the redirect and show the catalog. pushNamedAndRemoveUntil
            // clears the stack so back from the catalog goes home, not the
            // course we just left. Matches React's `/learn?browse=1`.
            IconButton(
              icon: const Icon(LucideIcons.globe, size: 20),
              tooltip: t.t('learn.allCourses').isNotEmpty
                  ? t.t('learn.allCourses')
                  : 'All courses',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: () {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/learn',
                  (route) => false,
                  arguments: {'browse': true},
                );
              },
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: _units.isEmpty
          ? DbEmptyState(
              icon: LucideIcons.bookOpen,
              title: t.t('auto.no_units_yet'),
              body: description.isNotEmpty ? description : null,
            )
          : Consumer<LearningProvider>(
              builder: (context, lp, _) {
                return ListView(
                  padding: const EdgeInsets.only(
                    top: DbSpace.x6,
                    bottom: DbSpace.x8,
                  ),
                  children: [
                    if (_reviewDue > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            DbSpace.x4, 0, DbSpace.x4, DbSpace.x4),
                        child: Material(
                          color: c.info.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: DbRadius.rXl,
                            side: BorderSide(
                                color: c.info.withValues(alpha: 0.3), width: 2),
                          ),
                          child: ListTile(
                            leading: Icon(LucideIcons.rotateCcw, color: c.info),
                            title: Text(
                              t.t('review.words') == 'review.words'
                                  ? 'Word review'
                                  : t.t('review.words'),
                              style: DbType.titleLg
                                  .copyWith(color: c.info, fontSize: 16),
                            ),
                            trailing: DbPill(label: '$_reviewDue'),
                            onTap: () async {
                              await Navigator.pushNamed(context, '/learn/review',
                                  arguments: {'courseId': widget.courseId});
                              _loadReviewDue();
                            },
                          ),
                        ),
                      ),
                    if (description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          DbSpace.x4,
                          0,
                          DbSpace.x4,
                          DbSpace.x4,
                        ),
                        child: Text(
                          description,
                          style: DbType.body
                              .copyWith(color: c.textMuted, height: 1.5),
                        ),
                      ),
                    for (var i = 0; i < _units.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DbSpace.x8),
                        child: CourseUnitSection(
                          unitIndex: i + 1,
                          unitTitle: _str(
                            _units[i],
                            ['title', 'name', 'title_ar'],
                            'Unit ${i + 1}',
                          ),
                          unitDescription: _strOrNull(
                            _units[i],
                            ['description', 'summary'],
                          ),
                          lessons: ((_units[i]['lessons'] as List?) ?? [])
                              .cast<Map>()
                              .map((m) =>
                                  _toLesson(Map<String, dynamic>.from(m)))
                              .toList(),
                          isCompleted: (id) => lp.isLessonCompleted(id),
                          onLessonTap: (lesson) {
                            Navigator.pushNamed(context, '/exercise',
                                arguments: {
                                  'lessonId': lesson.id,
                                  'lessonTitle': lesson.title,
                                  'unitTitle': _str(
                                    _units[i],
                                    ['title', 'name'],
                                    '',
                                  ),
                                });
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }

  String? _strOrNull(Map<String, dynamic> m, List<String> keys) {
    final v = _str(m, keys);
    return v.isEmpty ? null : v;
  }
}
