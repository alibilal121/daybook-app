import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/content_provider.dart';
import '../../widgets/learning/lesson_path.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

/// Native port of React's CourseDetail.jsx.
///
/// App bar: back · flag emoji · 🌐 · title  (matches React's shared AppBar
/// with `icon: course.icon` and a `titleTrailing` globe).
///
/// Body: one `UnitSection` per unit — emerald banner + winding lesson
/// path. Replaces the older flat `DbListRow` layout.
class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    this.embedded = false,
  });
  final String courseId;

  /// True when shown as the shell's '/learn' tab body (already has an
  /// app bar and the floating bottom nav) — renders bare content instead
  /// of its own Scaffold/AppBar, and reserves space so the unit list
  /// clears the floating nav pill. False (default) keeps this screen's
  /// own Scaffold/AppBar for when it's reached as a standalone push
  /// (e.g. drilling into a course from the "browse all courses" catalog).
  final bool embedded;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Map<String, dynamic>? _course;
  List<Map<String, dynamic>> _units = [];
  bool _loading = true;
  String? _error;
  int _reviewDue = 0;
  final GlobalKey _currentLessonKey = GlobalKey();
  bool _initialPositionReady = false;
  bool _positionScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void didUpdateWidget(covariant CourseDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseId != widget.courseId) {
      _course = null;
      _units = [];
      _loading = true;
      _error = null;
      _reviewDue = 0;
      _initialPositionReady = false;
      _positionScheduled = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    final requestedId = widget.courseId;
    final api = context.read<ApiClient>();
    final lp = context.read<LearningProvider>();
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      // A course is not ready to paint until we know both its lesson path
      // and completion state. Fetch concurrently, then reveal it in one frame.
      final progressFuture = lp.loadProgress(force: lp.progress == null);
      final courseFuture = api.get('/learning/courses/$requestedId');
      final unitsFuture = api.get('/learning/courses/$requestedId/units');
      final courseResponse = await courseFuture;
      final unitResponse = await unitsFuture;
      final course = Map<String, dynamic>.from(courseResponse.data as Map);
      final units = (unitResponse.data as List)
          .map((u) => Map<String, dynamic>.from(u as Map))
          .toList();
      final lessonLists = await Future.wait(units
          .map((u) => lp.loadLessons(u['id']?.toString() ?? '', force: true)));
      await progressFuture;
      if (!mounted || requestedId != widget.courseId) return;
      if (lessonLists.any((lessons) => lessons.isEmpty)) {
        throw StateError(
            'Some lesson lists could not be loaded. Please retry.');
      }
      setState(() {
        _course = course;
        _units = units;
        _loading = false;
        _error = null;
      });
      _loadReviewDue();
      context.read<ContentProvider>().loadStories(requestedId, force: true);
      lp.setLearningCourseId(requestedId);
      if (widget.embedded) {
        lp.setCurrentCourseMeta(
          flag: _str(course, ['icon']),
          title: _str(course, ['title', 'name', 'title_ar'], requestedId),
        );
      }
    } catch (e) {
      if (!mounted || requestedId != widget.courseId) return;
      // The original local repository remains the fallback for a previously
      // downloaded course. No new download or entitlement path is created.
      if (await _loadCachedCourse(requestedId)) return;
      if (!mounted || requestedId != widget.courseId) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  /// Offline index path: never wait for a network timeout if connectivity is
  /// known to be absent. Course/unit/lesson indexes come from SQLite.
  Future<bool> _loadCachedCourse(String requestedId) async {
    try {
      final lp = context.read<LearningProvider>();
      if (lp.courses.isEmpty) await lp.loadCourses();
      final matches = lp.courses.where((c) => c.id == requestedId).toList();
      final cachedUnits = await lp.loadUnits(requestedId);
      if (!mounted || requestedId != widget.courseId) return false;
      if (matches.isNotEmpty && cachedUnits.isNotEmpty) {
        final cachedCourse = matches.first;
        final cachedLessonLists = await Future.wait(
            cachedUnits.map((unit) => lp.loadLessons(unit.id)));
        await lp.loadProgress();
        if (!mounted || requestedId != widget.courseId) return false;
        if (cachedLessonLists.any((lessons) => lessons.isEmpty)) return false;
        setState(() {
          _course = {
            'id': cachedCourse.id,
            'name': cachedCourse.name,
            'description': cachedCourse.description,
            'icon': cachedCourse.icon,
            'level': cachedCourse.level,
            'language': cachedCourse.language,
          };
          _units = cachedUnits
              .map((u) => <String, dynamic>{
                    'id': u.id,
                    'course_id': u.courseId,
                    'title': u.title,
                    'description': u.description,
                    'order_number': u.orderNumber,
                    'vocab_count': u.vocabCount,
                    'illustration_url': u.illustrationUrl,
                  })
              .toList();
          _loading = false;
          _error = null;
        });
        // Stories are course-scoped and do not come from the unit index.
        context.read<ContentProvider>().loadStories(requestedId);
        if (widget.embedded) {
          lp.setCurrentCourseMeta(
              flag: cachedCourse.icon, title: cachedCourse.name);
        }
        return true;
      }
    } catch (offlineError) {
      debugPrint('Could not load offline course path: $offlineError');
    }
    return false;
  }

  /// Duolingo-style progression gating: a unit only unlocks once every
  /// lesson in the one before it is complete — not just lesson-by-lesson
  /// within a single unit, which is all the per-unit `currentIdx` logic in
  /// [CourseUnitSection] already enforced on its own.
  bool _isUnitComplete(LearningProvider lp, Map<String, dynamic> unit) {
    final lessons = lp.lessonsFor(unit['id']?.toString() ?? '');
    if (lessons.isEmpty) return false;
    return lessons.every((l) => lp.isLessonCompleted(l.id));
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

  String _str(Map<String, dynamic> m, List<String> keys,
      [String fallback = '']) {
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
      const loader = CourseDetailSkeleton();
      return widget.embedded
          ? loader
          : Scaffold(
              appBar: AppBar(title: Text(t.t('common.loading'))),
              body: loader,
            );
    }
    if (_error != null || _course == null) {
      final errorBody = DbEmptyState(
        icon: LucideIcons.alertCircle,
        title: t.t('common.error'),
        actionLabel: t.t('common.retry'),
        onAction: _load,
      );
      return widget.embedded
          ? errorBody
          : Scaffold(
              appBar: AppBar(title: Text(t.t('page.course'))),
              body: errorBody,
            );
    }

    final course = _course!;
    final title =
        _str(course, ['title', 'name', 'title_ar'], t.t('page.course'));
    final description =
        _str(course, ['description', 'summary', 'description_ar']);
    final targetTitle = _str(course, ['name_target', 'title_target']);
    final flagEmoji = _str(course, ['icon']);

    final headerRow = Row(
      children: [
        // Language flag — matches React's course.icon next to the title.
        if (flagEmoji.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: Text(
              flagEmoji,
              style: const TextStyle(fontSize: 20, height: 1.0),
            ),
          ),
        // Globe — the "All courses" escape hatch.
        // Routes to /learn with {browse: true}, which tells CoursesScreen
        // to skip the redirect and show the catalog. A normal push (not
        // pushNamedAndRemoveUntil) keeps the stack intact, so the catalog
        // gets a working back button that returns here. Matches React's
        // `/learn?browse=1`.
        IconButton(
          icon: const Icon(LucideIcons.globe, size: 20),
          tooltip: t.t('learn.allCourses').isNotEmpty
              ? t.t('learn.allCourses')
              : context.t('learn.allCourses'),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          onPressed: () {
            Navigator.of(context).pushNamed(
              '/learn',
              arguments: {'browse': true},
            );
          },
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('\u2068$title\u2069', overflow: TextOverflow.ellipsis),
                if (targetTitle.isNotEmpty && targetTitle != title)
                  Text('\u2068$targetTitle\u2069',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis),
              ]),
        ),
      ],
    );

    final content = _units.isEmpty
        ? DbEmptyState(
            icon: LucideIcons.bookOpen,
            title: t.t('auto.no_units_yet'),
            body: description.isNotEmpty ? description : null,
          )
        : Consumer<LearningProvider>(
            builder: (context, lp, _) {
              final allLoaded = _units.every(
                  (u) => lp.lessonsFor(u['id']?.toString() ?? '').isNotEmpty);
              final progressReady = !lp.loadingProgress;
              // Place the viewport on the LAST COMPLETED lesson, without
              // showing a visible scroll. If none is complete, show lesson 1.
              String? focusLessonId;
              String? focusUnitId;
              if (allLoaded && progressReady) {
                for (final unit in _units) {
                  final unitId = unit['id']?.toString() ?? '';
                  for (final lesson in lp.lessonsFor(unitId)) {
                    if (focusLessonId == null ||
                        lp.isLessonCompleted(lesson.id)) {
                      focusLessonId = lesson.id;
                      focusUnitId = unitId;
                    }
                  }
                }
              }
              if (!_initialPositionReady &&
                  !_positionScheduled &&
                  allLoaded &&
                  progressReady) {
                _positionScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  final target = _currentLessonKey.currentContext;
                  if (target != null) {
                    // Instant jump under the shimmer: no animated scrolling
                    // or motion is visible to the learner.
                    Scrollable.ensureVisible(target,
                        duration: Duration.zero, alignment: 0.32);
                  }
                  if (mounted) setState(() => _initialPositionReady = true);
                });
              }
              // Build the complete winding path so the target node is in the
              // tree when ensureVisible runs. ListView's lazily built children
              // never mounted far-away nodes, making the scroll silently fail.
              return Stack(children: [
                IgnorePointer(
                  ignoring: !_initialPositionReady,
                  child: Opacity(
                    opacity: _initialPositionReady ? 1 : 0,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        top: DbSpace.x6,
                        bottom: DbSpace.x8 +
                            (widget.embedded ? kBottomNavReserve : 0),
                      ),
                      child: Column(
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
                                      color: c.info.withValues(alpha: 0.3),
                                      width: 2),
                                ),
                                child: ListTile(
                                  leading: Icon(LucideIcons.rotateCcw,
                                      color: c.info),
                                  title: Text(
                                    t.t('review.words') == 'review.words'
                                        ? context.t('review.words')
                                        : t.t('review.words'),
                                    style: DbType.titleLg
                                        .copyWith(color: c.info, fontSize: 16),
                                  ),
                                  trailing: DbPill(label: '$_reviewDue'),
                                  onTap: () async {
                                    await Navigator.pushNamed(
                                        context, '/learn/review', arguments: {
                                      'courseId': widget.courseId
                                    });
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
                                '\u2068$description\u2069',
                                style: DbType.body
                                    .copyWith(color: c.textMuted, height: 1.5),
                              ),
                            ),
                          for (var i = 0; i < _units.length; i++)
                            Padding(
                              padding:
                                  const EdgeInsets.only(bottom: DbSpace.x8),
                              child: CourseUnitSection(
                                unitId: _units[i]['id']?.toString(),
                                unitIllustrationUrl:
                                    _strOrNull(_units[i], ['illustration_url']),
                                currentLessonKey:
                                    _units[i]['id']?.toString() == focusUnitId
                                        ? _currentLessonKey
                                        : null,
                                focusLessonId: focusLessonId,
                                unitIndex: i + 1,
                                unitTitle: _str(
                                  _units[i],
                                  ['title', 'name', 'title_ar'],
                                  '${t.t('course.unitLabel')} ${i + 1}',
                                ),
                                unitTitleTarget:
                                    _strOrNull(_units[i], ['title_target']),
                                unitDescription: _strOrNull(
                                  _units[i],
                                  ['description', 'summary'],
                                ),
                                stories: context
                                    .watch<ContentProvider>()
                                    .storiesFor(widget.courseId)
                                    .where((s) =>
                                        s.unitId == _units[i]['id']?.toString())
                                    .toList(),
                                onStoryTap: (story) => Navigator.pushNamed(
                                    context, '/story',
                                    arguments: {'storyId': story.id}),
                                lessons: lp.lessonsFor(
                                    _units[i]['id']?.toString() ?? ''),
                                isCompleted: (id) => lp.isLessonCompleted(id),
                                locked: i > 0 &&
                                    !_isUnitComplete(lp, _units[i - 1]),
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
                      ),
                    ),
                  ),
                ),
                if (!_initialPositionReady)
                  const Positioned.fill(child: CourseDetailSkeleton()),
              ]);
            },
          );

    // Embedded (the shell's '/learn' tab): the flag + globe + title now
    // live in the shell's own app bar (see DashboardScreen), so this
    // screen contributes only the unit list, no header of its own.
    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: headerRow,
      ),
      body: content,
    );
  }

  String? _strOrNull(Map<String, dynamic> m, List<String> keys) {
    final v = _str(m, keys);
    return v.isEmpty ? null : v;
  }
}
