import '../../../widgets/brand/erydu_icons.dart';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../providers/pro_provider.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../widgets/db/db.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
import '../services/lesson_download_manager.dart';

class SubjectHomeScreen extends StatefulWidget {
  const SubjectHomeScreen({
    super.key,
    required this.gradeId,
    required this.subjectId,
    required this.subjectName,
  });

  final String gradeId;
  final String subjectId;
  final String subjectName;

  @override
  State<SubjectHomeScreen> createState() => _SubjectHomeScreenState();
}

class _SubjectHomeScreenState extends State<SubjectHomeScreen> {
  List<SchoolTerm>? _terms;
  bool _loading = true;
  bool _loadFailed = false;
  String _filter = 'all';
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();
  // Per-unit expansion: keyed by unit.id; null means "use default"
  final Map<String, bool> _openUnits = {};

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    if (!kIsWeb) context.read<LessonDownloadManager>().setLanguage(lang);
    if (mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final terms = await context
          .read<SchoolProvider>()
          .loadSubjectTree(widget.gradeId, widget.subjectId, lang);
      if (!mounted) return;
      setState(() {
        _terms = terms;
        _loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('[school] could not load subject tree: $error');
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  bool _canDownload(BuildContext context) {
    final role = context.read<AuthProvider>().user?.role;
    return context.read<ProProvider>().isPro ||
        const {'admin', 'developer', 'teacher'}.contains(role);
  }

  Future<void> _confirmDownloadSubject(
      BuildContext context, String lang, bool isAr) async {
    if (!_canDownload(context)) {
      Navigator.pushNamed(context, '/pro');
      return;
    }
    final lessonIds = _allLessons.map((l) => l.id).toList();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title:
            Text(isAr ? 'تنزيل المادة؟' : context.t('auto.download_subject_2')),
        content: Text(isAr
            ? 'سيتم تنزيل ${lessonIds.length} درس للاستخدام دون اتصال بالإنترنت.'
            : 'This downloads ${lessonIds.length} lesson${lessonIds.length == 1 ? '' : 's'} for offline use.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(isAr ? 'إلغاء' : context.t('common.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(isAr ? 'تنزيل' : 'Download'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final mgr = context.read<LessonDownloadManager>();
    mgr.setLanguage(lang);
    mgr.enqueueSubject(lessonIds);
  }

  void _downloadUnit(BuildContext context, SchoolUnit unit) {
    if (!_canDownload(context)) {
      Navigator.pushNamed(context, '/pro');
      return;
    }
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final ids = unit.lessons.map((l) => l.id).toList();
    final mgr = context.read<LessonDownloadManager>();
    mgr.setLanguage(lang);
    mgr.enqueueUnit(ids);
  }

  List<SchoolLesson> get _allLessons =>
      (_terms ?? []).expand((t) => t.units).expand((u) => u.lessons).toList();

  Map<String, int> get _stats {
    final all = _allLessons;
    final total = all.length;
    final done = all.where((l) => l.progressStatus == 'done').length;
    final inProgress =
        all.where((l) => l.progressStatus == 'in_progress').length;
    final notStarted = total - done - inProgress;
    final pct =
        total == 0 ? 0 : (((done + inProgress * 0.5) / total) * 100).round();
    return {
      'total': total,
      'done': done,
      'inProgress': inProgress,
      'notStarted': notStarted,
      'pct': pct,
    };
  }

  SchoolLesson? get _continueLesson {
    final candidates = _allLessons
        .where((l) =>
            l.progressStatus == 'in_progress' && l.lastAnsweredAt != null)
        .toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.lastAnsweredAt!.compareTo(a.lastAnsweredAt!));
    return candidates.first;
  }

  List<_FilteredTerm> get _filtered {
    final q = _query.trim().toLowerCase();
    final result = <_FilteredTerm>[];
    for (final t in _terms ?? []) {
      final units = <_FilteredUnit>[];
      for (final u in t.units) {
        final numbered = <_NumberedLesson>[];
        for (var i = 0; i < u.lessons.length; i++) {
          final l = u.lessons[i];
          if (_filter == 'new' && l.progressStatus != 'new') continue;
          if (_filter == 'in_progress' && l.progressStatus != 'in_progress') {
            continue;
          }
          if (_filter == 'done' && l.progressStatus != 'done') continue;
          if (q.isNotEmpty) {
            final hay = '${l.title} ${l.code}'.toLowerCase();
            if (!hay.contains(q)) continue;
          }
          numbered.add(_NumberedLesson(lesson: l, number: i + 1));
        }
        if (numbered.isNotEmpty) {
          units.add(_FilteredUnit(unit: u, lessons: numbered));
        }
      }
      if (units.isNotEmpty) result.add(_FilteredTerm(term: t, units: units));
    }
    return result;
  }

  bool get _narrowing => _filter != 'all' || _query.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(widget.subjectName),
        actions: [
          if (!kIsWeb && _allLessons.isNotEmpty)
            IconButton(
              icon: const Icon(LucideIcons.cloudDownload),
              tooltip:
                  isAr ? 'تنزيل المادة' : context.t('auto.download_subject'),
              onPressed: () => _confirmDownloadSubject(context, lang, isAr),
            ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AnimatedSwitcher(
          duration: DbMotion.base,
          switchInCurve: DbMotion.easeOut,
          switchOutCurve: DbMotion.easeIn,
          child: _loading
              ? const Padding(
                  key: ValueKey('loading'),
                  padding: EdgeInsets.all(DbSpace.x4),
                  child: Column(
                    children: [
                      DbCourseCardSkeleton(),
                      SizedBox(height: DbSpace.x4),
                      DbListSkeleton(rows: 4, showAvatar: false),
                    ],
                  ),
                )
              : _loadFailed
                  ? DbEmptyState(
                      key: const ValueKey('school-subject-load-error'),
                      icon: LucideIcons.wifiOff,
                      title: isAr
                          ? 'تعذّر تحميل الدروس'
                          : 'Could not load lessons',
                      body: isAr
                          ? 'تحقق من الاتصال ثم أعد المحاولة.'
                          : 'Check your connection and try again.',
                      actionLabel: isAr ? 'إعادة المحاولة' : 'Retry',
                      onAction: _load,
                    )
                  : (_terms == null || _terms!.isEmpty)
                      ? _emptyState(c, isAr)
                      : _buildBody(c, isAr),
        ),
      ),
    );
  }

  Widget _emptyState(DbColors c, bool isAr) => DbEmptyState(
        key: const ValueKey('empty'),
        icon: LucideIcons.bookOpen,
        title: isAr
            ? 'لا يوجد محتوى منشور بعد'
            : context.t('auto.no_content_published_yet'),
        body: isAr
            ? 'ستظهر الدروس هنا بعد نشرها.'
            : context.t(
                'auto.lessons_for_this_subject_will_appear_here_once_published'),
      );

  Widget _buildBody(DbColors c, bool isAr) {
    final stats = _stats;
    final cont = _continueLesson;
    final filtered = _filtered;

    return ListView(
      key: const ValueKey('loaded'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Hero
        _heroCard(c, stats, isAr),
        const SizedBox(height: DbSpace.x2),
        _lessonAccessStrip(c, isAr),
        const SizedBox(height: DbSpace.x4),

        // Continue card
        if (cont != null) ...[
          _continueCard(c, cont, isAr),
          const SizedBox(height: DbSpace.x4),
        ],

        // Search + filters
        if (stats['total']! > 0) ...[
          _searchField(c, isAr),
          const SizedBox(height: DbSpace.x2 + 2),
          _filterRow(c, stats, isAr),
          const SizedBox(height: DbSpace.x5),
        ],

        // Content
        if (filtered.isEmpty)
          _noMatchState(c, isAr)
        else
          for (var ti = 0; ti < filtered.length; ti++)
            _termSection(c, filtered[ti], ti, isAr),
      ],
    );
  }

  Widget _lessonAccessStrip(DbColors c, bool isAr) {
    final pro = context.watch<ProProvider>();
    final limit = pro.dailyLimit;
    final left = (limit - pro.dailyUsed).clamp(0, limit);
    final isPremium = pro.isPro;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(11, 8, 8, 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Icon(
            isPremium ? LucideIcons.crown : LucideIcons.bookOpen,
            size: 16,
            color: isPremium ? c.primary : c.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isPremium
                  ? (isAr
                      ? 'برو • دروس بلا حدود وتنزيل دون اتصال'
                      : 'Pro • unlimited lessons and offline downloads')
                  : limit > 0
                      ? (isAr
                          ? 'المجاني: $left من $limit درس جديد اليوم'
                          : 'Free: $left of $limit new lessons left today')
                      : (isAr ? 'دروس مجانية' : 'Free lessons'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.caption
                  .copyWith(color: c.textMuted, fontWeight: FontWeight.w700),
            ),
          ),
          if (!isPremium)
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/pro'),
              child: Text(isAr ? 'برو' : 'Go Pro'),
            ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Hero
  // ────────────────────────────────────────────────────────────
  Widget _heroCard(DbColors c, Map<String, int> stats, bool isAr) {
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _bookCover(c),
          const SizedBox(width: DbSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subjectName,
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 20),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  children: [
                    Text(
                      '${stats['total']} ${isAr ? 'درس' : (stats['total'] == 1 ? context.t('book.lesson') : context.t('book.lessons'))}',
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                    if (stats['done']! > 0)
                      Text(
                        '· ${stats['done']} ${isAr ? 'مكتمل' : 'done'}',
                        style: DbType.caption.copyWith(color: c.success),
                      ),
                    if (stats['inProgress']! > 0)
                      Text(
                        '· ${stats['inProgress']} ${isAr ? 'قيد التقدم' : 'in progress'}',
                        style: DbType.caption.copyWith(color: c.warning),
                      ),
                  ],
                ),
                const SizedBox(height: DbSpace.x2 + 2),
                _progressBar(c, stats['pct']!.toDouble()),
              ],
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          _progressRing(c, stats['pct']!),
        ],
      ),
    );
  }

  Widget _bookCover(DbColors c) {
    return Container(
      width: 48,
      height: 64,
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: DbRadius.rMd,
        boxShadow: DbShadow.soft,
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: Container(
                width: 6, color: Colors.black.withValues(alpha: 0.25)),
          ),
          PositionedDirectional(
            end: 0,
            top: 6,
            bottom: 6,
            child: Container(
              width: 4,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressRing(DbColors c, int pct) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(72, 72),
            painter: _RingPainter(
              percent: pct.toDouble(),
              trackColor: c.surfaceAlt,
              progressColor: c.primary,
              stroke: 7,
            ),
          ),
          Text(
            '$pct%',
            style: DbType.titleLg.copyWith(color: c.text, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _progressBar(DbColors c, double pct, {Color? background}) {
    final v = pct.clamp(0, 100).toDouble();
    return ClipRRect(
      borderRadius: DbRadius.rPill,
      child: Container(
        height: 6,
        color: background ?? c.surfaceAlt,
        child: FractionallySizedBox(
          widthFactor: v / 100,
          alignment: AlignmentDirectional.centerStart,
          child: Container(color: c.primary),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Continue card
  // ────────────────────────────────────────────────────────────
  Widget _continueCard(DbColors c, SchoolLesson lesson, bool isAr) {
    return DbCard(
      color: c.primarySubtle,
      borderColor: c.primary.withValues(alpha: 0.3),
      onTap: () => Navigator.pushNamed(
        context,
        '/school/lessons',
        arguments: {'lessonId': lesson.id},
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: DbRadius.rLg,
                ),
                alignment: Alignment.center,
                child:
                    const Icon(LucideIcons.play, color: Colors.white, size: 22),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'أكمل من حيث توقفت'
                          : context.t('auto.continue_where_you_left_off'),
                      style: DbType.caption.copyWith(
                          color: c.primary, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.bodyLg.copyWith(color: c.text),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${lesson.progressPct.round()}% ${isAr ? 'مكتمل' : 'complete'}',
                          style: DbType.caption.copyWith(color: c.textMuted),
                        ),
                        if (lesson.exerciseBlockCount > 0) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child:
                                Text('·', style: TextStyle(color: c.textFaint)),
                          ),
                          Text(
                            '${lesson.answeredCount}/${lesson.exerciseBlockCount} ${isAr ? 'تمارين' : context.t('auto.exercises')}',
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, color: c.primary, size: 20),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          _progressBar(c, lesson.progressPct, background: c.surface),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Search + filters
  // ────────────────────────────────────────────────────────────
  Widget _searchField(DbColors c, bool isAr) {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: isAr ? 'ابحث في الدروس' : 'Search lessons',
        prefixIcon: const Icon(LucideIcons.search, size: 18),
        isDense: true,
      ),
    );
  }

  Widget _filterRow(DbColors c, Map<String, int> stats, bool isAr) {
    final tabs = [
      ['all', isAr ? 'الكل' : context.t('practice.all'), stats['total']!],
      ['new', isAr ? 'جديد' : context.t('auto.new'), stats['notStarted']!],
      [
        'in_progress',
        isAr ? 'قيد التقدم' : context.t('learn.inProgress'),
        stats['inProgress']!
      ],
      ['done', isAr ? 'مكتمل' : context.t('common.done'), stats['done']!],
    ];
    return Wrap(
      spacing: DbSpace.x2 - 2,
      runSpacing: DbSpace.x2 - 2,
      children: tabs.map((t) {
        final id = t[0] as String;
        final active = _filter == id;
        return InkWell(
          borderRadius: DbRadius.rPill,
          onTap: () => setState(() => _filter = id),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x3, vertical: DbSpace.x1 + 2),
            decoration: BoxDecoration(
              color: active ? c.primarySubtle : Colors.transparent,
              borderRadius: DbRadius.rPill,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t[1] as String,
                  style: DbType.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: active ? c.primary : c.textMuted,
                  ),
                ),
                const SizedBox(width: DbSpace.x1 + 2),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: active ? c.primary : c.surfaceAlt,
                    borderRadius: DbRadius.rPill,
                  ),
                  child: Text(
                    '${t[2]}',
                    style: DbType.label.copyWith(
                      fontSize: 10,
                      color: active ? Colors.white : c.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _noMatchState(DbColors c, bool isAr) {
    return DbEmptyState(
      icon: LucideIcons.searchX,
      title: isAr ? 'لا توجد دروس مطابقة' : context.t('auto.no_lessons_match'),
      body: isAr
          ? 'جرّب تغيير الفلتر أو البحث.'
          : context.t('auto.try_a_different_filter_or_search'),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Term section + unit cards
  // ────────────────────────────────────────────────────────────
  Widget _termSection(DbColors c, _FilteredTerm ft, int termIndex, bool isAr) {
    final termLessons = ft.units.fold<int>(0, (n, u) => n + u.lessons.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                ft.term.name,
                style: DbType.title.copyWith(color: c.text),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(child: Container(height: 1, color: c.border)),
              const SizedBox(width: DbSpace.x3),
              Text(
                '$termLessons ${isAr ? 'درس' : (termLessons == 1 ? context.t('book.lesson') : context.t('book.lessons'))}',
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          for (var ui = 0; ui < ft.units.length; ui++) ...[
            _unitCard(c, ft.units[ui], termIndex == 0 && ui == 0, isAr),
            if (ui < ft.units.length - 1) const SizedBox(height: DbSpace.x3),
          ],
        ],
      ),
    );
  }

  Widget _unitCard(DbColors c, _FilteredUnit fu, bool defaultOpen, bool isAr) {
    final u = fu.unit;
    final open = _openUnits[u.id] ?? (defaultOpen || _narrowing);

    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _openUnits[u.id] = !open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x4, DbSpace.x3 + 2, DbSpace.x4, DbSpace.x3 + 2),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child:
                          const EryduArt('book_open', size: 22, fallback: '📖'),
                    ),
                    const SizedBox(width: DbSpace.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (u.title.isNotEmpty) ...[
                            Text(
                              u.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.title
                                  .copyWith(color: c.text, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Wrap(
                            spacing: DbSpace.x2 + 2,
                            children: [
                              Text(
                                '${u.lessonCount} ${isAr ? 'درس' : (u.lessonCount == 1 ? context.t('book.lesson') : context.t('book.lessons'))}',
                                style:
                                    DbType.caption.copyWith(color: c.textMuted),
                              ),
                              if (u.doneCount > 0)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(LucideIcons.check,
                                        size: 12, color: c.success),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${u.doneCount} ${isAr ? 'مكتمل' : 'done'}',
                                      style: DbType.caption
                                          .copyWith(color: c.success),
                                    ),
                                  ],
                                ),
                              if (u.inProgressCount > 0)
                                Text(
                                  '${u.inProgressCount} ${isAr ? 'قيد التقدم' : 'in progress'}',
                                  style:
                                      DbType.caption.copyWith(color: c.warning),
                                ),
                            ],
                          ),
                          const SizedBox(height: DbSpace.x2),
                          SizedBox(
                            width: 220,
                            child: _progressBar(c, u.unitProgress),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DbSpace.x3),
                    Text(
                      '${u.unitProgress.round()}%',
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                    if (!kIsWeb) ...[
                      const SizedBox(width: DbSpace.x1),
                      PopupMenuButton<String>(
                        icon: Icon(LucideIcons.moreVertical,
                            size: 18, color: c.textFaint),
                        onSelected: (value) {
                          if (value == 'download_unit') {
                            _downloadUnit(context, u);
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: 'download_unit',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.cloudDownload, size: 16),
                                const SizedBox(width: 8),
                                Text(isAr
                                    ? 'تنزيل الوحدة'
                                    : context.t('auto.download_unit')),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(width: DbSpace.x2 - 2),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: DbMotion.fast,
                      curve: DbMotion.easeOut,
                      child: Icon(LucideIcons.chevronDown,
                          size: 18, color: c.textFaint),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < fu.lessons.length; i++) ...[
                    _lessonTile(c, fu.lessons[i], isAr),
                    if (i < fu.lessons.length - 1)
                      Divider(height: 1, color: c.border),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _lessonTile(DbColors c, _NumberedLesson nl, bool isAr) {
    final l = nl.lesson;
    final isDone = l.progressStatus == 'done';
    final isInProgress = l.progressStatus == 'in_progress';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // Layout lessons (has_custom_layout=1) render HTML/CSS in a WebView.
          // Everything else uses the native block renderer.
          final useWebView = l.hasCustomLayout && !kIsWeb;
          Navigator.pushNamed(
            context,
            useWebView ? '/school/lessons/webview' : '/school/lessons',
            arguments: {'lessonId': l.id},
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x4, vertical: DbSpace.x3),
          child: Row(
            children: [
              // Marker
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDone
                      ? c.success.withValues(alpha: 0.12)
                      : isInProgress
                          ? c.warning.withValues(alpha: 0.12)
                          : c.surfaceAlt,
                  borderRadius: DbRadius.rMd,
                  border: isInProgress
                      ? Border.all(color: c.warning.withValues(alpha: 0.4))
                      : null,
                ),
                alignment: Alignment.center,
                child: isDone
                    ? Icon(LucideIcons.check, size: 16, color: c.success)
                    : Text(
                        '${nl.number}',
                        style: DbType.title.copyWith(
                          fontSize: 14,
                          color: isInProgress ? c.warning : c.textMuted,
                        ),
                      ),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: DbSpace.x2 - 2,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l.title,
                          style: DbType.title
                              .copyWith(color: c.text, fontSize: 14),
                        ),
                        if (l.summary != null && l.summary!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.surfaceAlt,
                              borderRadius: DbRadius.rSm,
                            ),
                            child: Text(
                              l.summary!,
                              style: DbType.label
                                  .copyWith(fontSize: 10, color: c.textMuted),
                            ),
                          ),
                        if (isInProgress)
                          DbPill(
                            label: '${l.progressPct.round()}%',
                            color: c.warning,
                          ),
                        if (l.hasCustomLayout)
                          DbPill(
                            label: isAr ? 'مخصص' : context.t('auto.custom'),
                            icon: LucideIcons.sparkles,
                            color: c.info,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: DbSpace.x2 - 2,
                      children: [
                        Text(
                          '${l.blockCount} ${isAr ? 'كتلة' : (l.blockCount == 1 ? 'block' : 'blocks')}',
                          style: DbType.caption.copyWith(color: c.textMuted),
                        ),
                        if (l.exerciseBlockCount > 0) ...[
                          Text('·', style: TextStyle(color: c.textFaint)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.crosshair,
                                  size: 11, color: c.textMuted),
                              const SizedBox(width: 3),
                              Text(
                                '${l.answeredCount}/${l.exerciseBlockCount} ${isAr ? 'تمارين' : context.t('auto.exercises')}',
                                style:
                                    DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ],
                        Text('·', style: TextStyle(color: c.textFaint)),
                        Text(
                          '${l.estimatedMinutes} ${isAr ? 'دقيقة' : context.t('auto.min')}',
                          style: DbType.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!kIsWeb) ...[
                _LessonDownloadIcon(lessonId: l.id, isAr: isAr),
                const SizedBox(width: DbSpace.x2 - 2),
              ],
              Icon(LucideIcons.chevronRight, size: 16, color: c.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Download status icon ─────────────────────────────────────────────
/// Small trailing indicator on a lesson tile reflecting its offline
/// download state:
///  none        → tap to start downloading
///  queued/downloading → progress ring
///  complete    → check (tap falls through to the tile, opening the lesson)
///  unsupported → cloud-off + "Requires internet" tooltip (only media was
///                a YouTube video, so nothing meaningful was downloadable)
///  failed      → tap to retry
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
class _FilteredTerm {
  final SchoolTerm term;
  final List<_FilteredUnit> units;
  _FilteredTerm({required this.term, required this.units});
}

class _FilteredUnit {
  final SchoolUnit unit;
  final List<_NumberedLesson> lessons;
  _FilteredUnit({required this.unit, required this.lessons});
}

class _NumberedLesson {
  final SchoolLesson lesson;
  final int number;
  _NumberedLesson({required this.lesson, required this.number});
}

// ── Progress ring painter ──────────────────────────────────────────
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.percent,
    required this.trackColor,
    required this.progressColor,
    required this.stroke,
  });

  final double percent;
  final Color trackColor;
  final Color progressColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);

    final value = percent.clamp(0, 100).toDouble();
    if (value > 0) {
      final progress = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = progressColor;
      final sweep = 2 * math.pi * (value / 100);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        progress,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.percent != percent ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor ||
      old.stroke != stroke;
}
