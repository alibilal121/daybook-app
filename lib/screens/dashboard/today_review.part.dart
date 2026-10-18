part of 'today_tab.dart';

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({required this.tick, required this.onNavigate});
  final int tick;
  final ValueChanged<String> onNavigate;

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  static const _wordLimit = 20;
  int _words = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _ReviewCard old) {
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
    try {
      context.read<PracticeProvider>().loadMistakes(force: force);
    } catch (_) {}
    try {
      final r = await context
          .read<ApiClient>()
          .get('/learning/review/due', queryParams: {'limit': _wordLimit});
      final data = r.data is Map ? r.data as Map : const {};
      final n = (data['cards'] as List?)?.length ?? 0;
      if (mounted) setState(() => _words = n);
    } catch (_) {}
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _fetch(true);
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SchoolProvider>();
    final mistakes = context.watch<PracticeProvider>().mistakes.length;
    final school = sp.isEnrolled ? sp.reviewDue : 0;
    final total = _words + school + mistakes;
    if (total == 0) return const SizedBox.shrink();

    final rows = <Widget>[
      if (_words > 0)
        _ReviewRow(
          icon: LucideIcons.languages,
          tint: DayTone.indigo,
          title: dayTr(context, 'review.words', 'Words'),
          count: _words >= _wordLimit ? '$_wordLimit+' : '$_words',
          onTap: () => _open(const VocabReviewScreen()),
        ),
      if (school > 0)
        _ReviewRow(
          icon: LucideIcons.calendarClock,
          tint: DayTone.teal,
          title: dayTr(context, 'review.school', 'School skills'),
          count: '$school',
          onTap: () => _open(const ReviewScreen()),
        ),
      if (mistakes > 0)
        _ReviewRow(
          icon: LucideIcons.rotateCcw,
          tint: DayTone.red,
          title: context.t('page.mistakes'),
          count: '$mistakes',
          onTap: () => _open(const MistakesReviewScreen()),
        ),
    ];

    return _Gap(
      child: DaySection(
        title: dayTr(context, 'today.reviewDue', 'Due for review'),
        actionLabel: dayTr(context, 'today.reviewAll', 'Review all'),
        onAction: () => widget.onNavigate('/review'),
        child: DayMenuGroup(rows: rows),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.count,
    required this.onTap,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              DayIconTile(icon: icon, tint: tint, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count,
                  style: DbType.caption.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(dayChevron(context), size: 18, color: c.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Exam prep (school students) ──────────────────────────────────────────
