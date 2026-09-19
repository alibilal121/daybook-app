import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';

// ── Palette (matches React's subject page accents) ──────────────────
class _C {
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const emerald800 = Color(0xFF065F46);
  static const emerald50  = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const emerald300 = Color(0xFF6EE7B7);
  static const amber500   = Color(0xFFF59E0B);
  static const amber700   = Color(0xFFB45309);
  static const amber800   = Color(0xFF92400E);
  static const amber900   = Color(0xFF78350F);
  static const amber50    = Color(0xFFFFFBEB);
  static const amber200   = Color(0xFFFDE68A);
  static const violet200  = Color(0xFFDDD6FE);
  static const violet800  = Color(0xFF5B21B6);
  static const violet50   = Color(0xFFF5F3FF);
  static const zinc100    = Color(0xFFF4F4F5);
  static const zinc200    = Color(0xFFE4E4E7);
  static const zinc300    = Color(0xFFD4D4D8);
  static const zinc400    = Color(0xFFA1A1AA);
  static const zinc500    = Color(0xFF71717A);
  static const zinc600    = Color(0xFF52525B);
  static const zinc700    = Color(0xFF3F3F46);
  static const zinc900    = Color(0xFF18181B);
}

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
  String _filter = 'all';
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();
  // Per-unit expansion: keyed by unit.id; null means "use default"
  final Map<String, bool> _openUnits = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final terms = await context
          .read<SchoolProvider>()
          .loadSubjectTree(widget.gradeId, widget.subjectId, lang);
      if (!mounted) return;
      // ── DEBUG ──
      debugPrint('=== SUBJECT TREE: grade=${widget.gradeId} subject=${widget.subjectId}');
      debugPrint('=== TERMS: ${terms.length}');
      for (final t in terms) {
        debugPrint('  TERM ${t.id} "${t.name}" — units: ${t.units.length}');
        for (final u in t.units) {
          debugPrint('    UNIT ${u.id} "${u.title}" — lessons: ${u.lessons.length} (backend count: ${u.lessonCount})');
        }
      }
      // ── END DEBUG ──
      setState(() {
        _terms = terms;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<SchoolLesson> get _allLessons => (_terms ?? [])
      .expand((t) => t.units)
      .expand((u) => u.lessons)
      .toList();

  Map<String, int> get _stats {
    final all = _allLessons;
    final total = all.length;
    final done = all.where((l) => l.progressStatus == 'done').length;
    final inProgress =
        all.where((l) => l.progressStatus == 'in_progress').length;
    final notStarted = total - done - inProgress;
    final pct = total == 0
        ? 0
        : (((done + inProgress * 0.5) / total) * 100).round();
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
    candidates.sort(
        (a, b) => b.lastAnsweredAt!.compareTo(a.lastAnsweredAt!));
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
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _C.zinc900,
        title: Text(widget.subjectName),
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_terms == null || _terms!.isEmpty)
                ? _emptyState(isAr)
                : _buildBody(isAr),
      ),
    );
  }

  Widget _emptyState(bool isAr) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📖', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 12),
              Text(
                isAr ? 'لا يوجد محتوى منشور بعد' : 'No content published yet',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: _C.zinc900),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'ستظهر الدروس هنا بعد نشرها.'
                    : 'Lessons for this subject will appear here once published.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _C.zinc500, fontSize: 13),
              ),
            ],
          ),
        ),
      );

  Widget _buildBody(bool isAr) {
    final stats = _stats;
    final cont = _continueLesson;
    final filtered = _filtered;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Back link
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(isAr ? 'العودة إلى المواد' : 'Back to subjects'),
            style: TextButton.styleFrom(
              foregroundColor: _C.zinc600,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            ),
          ),
        ),
        const SizedBox(height: 4),

        // Hero
        _heroCard(stats, isAr),
        const SizedBox(height: 16),

        // Continue card
        if (cont != null) ...[
          _continueCard(cont, isAr),
          const SizedBox(height: 16),
        ],

        // Search + filters
        if (stats['total']! > 0) ...[
          _searchField(isAr),
          const SizedBox(height: 10),
          _filterRow(stats, isAr),
          const SizedBox(height: 20),
        ],

        // Content
        if (filtered.isEmpty)
          _noMatchState(isAr)
        else
          for (var ti = 0; ti < filtered.length; ti++)
            _termSection(filtered[ti], ti, isAr),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Hero
  // ────────────────────────────────────────────────────────────
  Widget _heroCard(Map<String, int> stats, bool isAr) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _C.zinc200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _bookCover(const Color(0xFF0891B2)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subjectName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    color: _C.zinc900,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  children: [
                    Text(
                      '${stats['total']} ${isAr ? 'درس' : (stats['total'] == 1 ? 'lesson' : 'lessons')}',
                      style: const TextStyle(fontSize: 13, color: _C.zinc500),
                    ),
                    if (stats['done']! > 0)
                      Text(
                        '· ${stats['done']} ${isAr ? 'مكتمل' : 'done'}',
                        style: const TextStyle(
                            fontSize: 13, color: _C.emerald700),
                      ),
                    if (stats['inProgress']! > 0)
                      Text(
                        '· ${stats['inProgress']} ${isAr ? 'قيد التقدم' : 'in progress'}',
                        style: const TextStyle(
                            fontSize: 13, color: _C.amber700),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _progressBar(stats['pct']!.toDouble()),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _progressRing(stats['pct']!),
        ],
      ),
    );
  }

  Widget _bookCover(Color color) {
    return Container(
      width: 48,
      height: 64,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 6, color: Colors.black.withValues(alpha: 0.25)),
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

  Widget _progressRing(int pct) {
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
              trackColor: _C.zinc100,
              progressColor: _C.emerald500,
              stroke: 7,
            ),
          ),
          Text(
            '$pct%',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _C.zinc900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressBar(double pct, {Color? background}) {
    final v = pct.clamp(0, 100).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 6,
        color: background ?? _C.zinc100,
        child: FractionallySizedBox(
          widthFactor: v / 100,
          alignment: AlignmentDirectional.centerStart,
          child: Container(color: _C.emerald500),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Continue card
  // ────────────────────────────────────────────────────────────
  Widget _continueCard(SchoolLesson lesson, bool isAr) {
    return Material(
      color: _C.emerald50,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(
          context,
          '/school/lessons',
          arguments: {'lessonId': lesson.id},
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: _C.emerald200),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _C.emerald600,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.play_arrow,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'أكمل من حيث توقفت' : 'Continue where you left off',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: _C.emerald800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: _C.zinc900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '${lesson.progressPct.round()}% ${isAr ? 'مكتمل' : 'complete'}',
                              style: const TextStyle(
                                  fontSize: 12, color: _C.zinc600),
                            ),
                            if (lesson.exerciseBlockCount > 0) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Text('·',
                                    style: TextStyle(color: _C.emerald300)),
                              ),
                              Text(
                                '${lesson.answeredCount}/${lesson.exerciseBlockCount} ${isAr ? 'تمارين' : 'exercises'}',
                                style: const TextStyle(
                                    fontSize: 12, color: _C.zinc600),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: _C.emerald600, size: 20),
                ],
              ),
              const SizedBox(height: 12),
              _progressBar(lesson.progressPct, background: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Search + filters
  // ────────────────────────────────────────────────────────────
  Widget _searchField(bool isAr) {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: isAr ? 'ابحث في الدروس' : 'Search lessons',
        hintStyle: const TextStyle(color: _C.zinc400, fontSize: 13),
        prefixIcon: const Icon(Icons.search, size: 18, color: _C.zinc400),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _C.zinc200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _C.zinc200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _C.emerald600, width: 1.5),
        ),
      ),
    );
  }

  Widget _filterRow(Map<String, int> stats, bool isAr) {
    final tabs = [
      ['all', isAr ? 'الكل' : 'All', stats['total']!],
      ['new', isAr ? 'جديد' : 'New', stats['notStarted']!],
      [
        'in_progress',
        isAr ? 'قيد التقدم' : 'In progress',
        stats['inProgress']!
      ],
      ['done', isAr ? 'مكتمل' : 'Done', stats['done']!],
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: tabs.map((t) {
        final id = t[0] as String;
        final active = _filter == id;
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _filter = id),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: active ? _C.emerald50 : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t[1] as String,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: active ? _C.emerald800 : _C.zinc500,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: active ? _C.emerald600 : _C.zinc100,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${t[2]}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : _C.zinc500,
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

  Widget _noMatchState(bool isAr) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        border: Border.all(color: _C.zinc300, style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            isAr ? 'لا توجد دروس مطابقة' : 'No lessons match',
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: _C.zinc900),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'جرّب تغيير الفلتر أو البحث.'
                : 'Try a different filter or search.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _C.zinc500, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  //  Term section + unit cards
  // ────────────────────────────────────────────────────────────
  Widget _termSection(_FilteredTerm ft, int termIndex, bool isAr) {
    final termLessons =
        ft.units.fold<int>(0, (n, u) => n + u.lessons.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                ft.term.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _C.zinc900,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(height: 1, color: _C.zinc200),
              ),
              const SizedBox(width: 12),
              Text(
                '$termLessons ${isAr ? 'درس' : (termLessons == 1 ? 'lesson' : 'lessons')}',
                style: const TextStyle(fontSize: 12, color: _C.zinc500),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var ui = 0; ui < ft.units.length; ui++) ...[
            _unitCard(ft.units[ui], termIndex == 0 && ui == 0, isAr),
            if (ui < ft.units.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _unitCard(_FilteredUnit fu, bool defaultOpen, bool isAr) {
    final u = fu.unit;
    final open = _openUnits[u.id] ?? (defaultOpen || _narrowing);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _C.zinc200),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _openUnits[u.id] = !open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.menu_book_outlined,
                          size: 16, color: _C.zinc400),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: _C.zinc900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 10,
                            children: [
                              Text(
                                '${u.lessonCount} ${isAr ? 'درس' : (u.lessonCount == 1 ? 'lesson' : 'lessons')}',
                                style: const TextStyle(
                                    fontSize: 12, color: _C.zinc500),
                              ),
                              if (u.doneCount > 0)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check,
                                        size: 12, color: _C.emerald700),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${u.doneCount} ${isAr ? 'مكتمل' : 'done'}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: _C.emerald700),
                                    ),
                                  ],
                                ),
                              if (u.inProgressCount > 0)
                                Text(
                                  '${u.inProgressCount} ${isAr ? 'قيد التقدم' : 'in progress'}',
                                  style: const TextStyle(
                                      fontSize: 12, color: _C.amber700),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 220,
                            child: _progressBar(u.unitProgress),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${u.unitProgress.round()}%',
                      style: const TextStyle(
                          fontSize: 12, color: _C.zinc500),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(Icons.keyboard_arrow_down,
                          size: 18, color: _C.zinc400),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _C.zinc100)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < fu.lessons.length; i++) ...[
                    _lessonTile(fu.lessons[i], isAr),
                    if (i < fu.lessons.length - 1)
                      const Divider(height: 1, color: _C.zinc100),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _lessonTile(_NumberedLesson nl, bool isAr) {
    final l = nl.lesson;
    final isDone = l.progressStatus == 'done';
    final isInProgress = l.progressStatus == 'in_progress';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          final useWebView = l.hasCustomLayout && !kIsWeb;
          Navigator.pushNamed(
            context,
            useWebView ? '/school/lessons/webview' : '/school/lessons',
            arguments: {'lessonId': l.id},
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Marker
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDone
                      ? _C.emerald50
                      : isInProgress
                          ? _C.amber50
                          : _C.zinc100,
                  borderRadius: BorderRadius.circular(10),
                  border: isInProgress
                      ? Border.all(color: _C.amber200)
                      : null,
                ),
                alignment: Alignment.center,
                child: isDone
                    ? const Icon(Icons.check,
                        size: 16, color: _C.emerald700)
                    : Text(
                        '${nl.number}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isInProgress
                              ? _C.amber800
                              : _C.zinc500,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _C.zinc900,
                          ),
                        ),
                        if (l.summary != null && l.summary!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _C.zinc100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              l.summary!,
                              style: const TextStyle(
                                  fontSize: 10, color: _C.zinc600),
                            ),
                          ),
                        if (isInProgress)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _C.amber50,
                              border: Border.all(color: _C.amber200),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${l.progressPct.round()}%',
                              style: const TextStyle(
                                  fontSize: 11, color: _C.amber900),
                            ),
                          ),
                        if (l.hasCustomLayout)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _C.violet50,
                              border: Border.all(color: _C.violet200),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.auto_awesome,
                                    size: 9, color: _C.violet800),
                                const SizedBox(width: 3),
                                Text(
                                  isAr ? 'مخصص' : 'Custom',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: _C.violet800),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        Text(
                          '${l.blockCount} ${isAr ? 'كتلة' : (l.blockCount == 1 ? 'block' : 'blocks')}',
                          style: const TextStyle(
                              fontSize: 12, color: _C.zinc500),
                        ),
                        if (l.exerciseBlockCount > 0) ...[
                          const Text('·',
                              style: TextStyle(color: _C.zinc300)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.my_location,
                                  size: 11, color: _C.zinc500),
                              const SizedBox(width: 3),
                              Text(
                                '${l.answeredCount}/${l.exerciseBlockCount} ${isAr ? 'تمارين' : 'exercises'}',
                                style: const TextStyle(
                                    fontSize: 12, color: _C.zinc500),
                              ),
                            ],
                          ),
                        ],
                        const Text('·',
                            style: TextStyle(color: _C.zinc300)),
                        Text(
                          '${l.estimatedMinutes} ${isAr ? 'دقيقة' : 'min'}',
                          style: const TextStyle(
                              fontSize: 12, color: _C.zinc500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 16, color: _C.zinc300),
            ],
          ),
        ),
      ),
    );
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
