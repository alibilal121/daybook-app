part of 'today_tab.dart';

class _ExamCard extends StatefulWidget {
  const _ExamCard({required this.tick});
  final int tick;

  @override
  State<_ExamCard> createState() => _ExamCardState();
}

class _ExamCardState extends State<_ExamCard> {
  /// Lowest-scoring practiced skill that isn't mastered yet.
  dynamic _weakest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _ExamCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) {
      final tick = widget.tick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && tick == widget.tick) _fetch(true);
      });
    }
  }

  Future<void> _fetch(bool force) async {
    if (!mounted) return;
    final sp = context.read<SchoolProvider>();
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      if (force || (sp.curriculum == null && !sp.loading)) {
        final dynamic r = (sp as dynamic).load(lang: lang);
        if (r is Future) await r;
      }
      if (!mounted || !sp.isEnrolled) return;
      final rows = await sp.loadMastery(lang);
      final candidates = rows
          .where((m) => m.evidence > 0 && m.state != 'mastered')
          .toList()
        ..sort((a, b) => a.score.compareTo(b.score));
      if (mounted) {
        setState(() => _weakest = candidates.isEmpty ? null : candidates.first);
      }
    } catch (_) {}
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final sp = context.watch<SchoolProvider>();
    if (!sp.isEnrolled) return const SizedBox.shrink();

    final gradeId = sp.curriculum?['grade_id']?.toString();
    final grade = gradeId?.replaceFirst('grade-', '');
    final w = _weakest;
    final title = grade == null
        ? dayTr(context, 'today.examPrep', 'Exam prep')
        : '${dayTr(context, 'today.examPrep', 'Exam prep')} · $grade';

    return _Gap(
      child: DaySection(
        title: title,
        actionLabel: context.t('auto.my_mastery'),
        onAction: () => _push(const MasteryScreen()),
        child: DaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _push(const MockExamListScreen()),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const DayAppIcon(
                          icon: LucideIcons.clipboardList,
                          tint: DayTone.blue,
                          size: 44,
                          shadow: false,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('page.mockExams'),
                                style: DbType.body.copyWith(
                                  color: c.text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                context.t(
                                    'auto.timed_exams_like_the_ministerial_format'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    DbType.caption.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Icon(dayChevron(context), size: 18, color: c.textFaint),
                      ],
                    ),
                  ),
                ),
              ),
              if (w != null) ...[
                Divider(height: 1, color: c.border, indent: 72),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _push(const MasteryScreen()),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const DayIconTile(
                            icon: LucideIcons.target,
                            tint: DayTone.orange,
                            size: 44,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dayTr(
                                      context, 'today.focusNext', 'Focus next'),
                                  style: DbType.caption.copyWith(
                                    color: DayTone.orange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${w.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(
                                    color: c.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DayProgressBar(
                                  value: (w.score as num).toDouble(),
                                  track: DayTone.orange.withValues(alpha: 0.14),
                                  fill: DayTone.orange,
                                  height: 5,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${((w.score as num) * 100).round()}%',
                            style: DbType.body.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── League ───────────────────────────────────────────────────────────────
