part of 'today_tab.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Home extras — "Your day", "Explore / Try today", "Keep exploring".
// Same rules as the other self-loading cards: fetch on mount, refetch on
// pull-to-refresh (tick), hide when there's nothing to show.
// ═══════════════════════════════════════════════════════════════════════════

// ── Your day (Body + Work) ───────────────────────────────────────────────

class _YourDayCard extends StatefulWidget {
  const _YourDayCard({required this.tick, required this.onNavigate});
  final int tick;
  final ValueChanged<String> onNavigate;

  @override
  State<_YourDayCard> createState() => _YourDayCardState();
}

class _YourDayCardState extends State<_YourDayCard> {
  // Same keys and targets as BodyTab.
  static const _medKeys = [
    'magnesium',
    'vitaminD',
    'multivitamin',
    'melatonin'
  ];
  static const _waterGoal = 5;
  static const _stepGoal = 8000;

  Map<String, dynamic>? _s;
  int _water = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetch();
      context.read<AutoStepsProvider>().ensureStarted();
    });
  }

  @override
  void didUpdateWidget(covariant _YourDayCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch();
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    try {
      final r = await context.read<ApiClient>().get('/settings');
      if (!mounted || r.data is! Map) return;
      final s = Map<String, dynamic>.from(r.data as Map);
      setState(() {
        _s = s;
        _water = dayInt(s['water']);
      });
    } catch (_) {}
  }

  /// One-tap "+1 glass" — optimistic, rolls back if the save fails.
  Future<void> _addWater() async {
    if (_water >= _waterGoal) return;
    HapticFeedback.lightImpact();
    final before = _water;
    setState(() => _water = before + 1);
    try {
      await context
          .read<ApiClient>()
          .post('/settings', data: {'key': 'water', 'value': _water});
    } catch (_) {
      if (mounted) setState(() => _water = before);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const SizedBox.shrink();
    final c = DbColors.of(context);

    // Automatic count (motion sensor) when it is on; otherwise the saved number.
    final steps =
        context.watch<AutoStepsProvider>().steps ?? dayInt(s['steps']);
    final meds = s['meds'] is Map ? s['meds'] as Map : const {};
    final medsTaken = _medKeys.where((k) => meds[k] == true).length;
    final focus = (s['tomorrow_priority'] ?? '').toString().trim();

    void openBody() => widget.onNavigate('/body');

    return _Gap(
      child: DaySection(
        title: dayTr(context, 'today.yourDay', 'Your day'),
        actionLabel: context.t('home.viewAll'),
        onAction: openBody,
        child: DaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: _DayTile(
                        icon: LucideIcons.droplet,
                        tint: DayTone.sky,
                        value: '$_water/$_waterGoal',
                        label: context.t('body.water'),
                        progress: _water / _waterGoal,
                        onTap: openBody,
                        onQuickAdd: _water < _waterGoal ? _addWater : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DayTile(
                        icon: LucideIcons.footprints,
                        tint: DayTone.purple,
                        value: dayCompact(steps),
                        label: context.t('body.steps'),
                        progress: steps / _stepGoal,
                        onTap: openBody,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DayTile(
                        icon: LucideIcons.pill,
                        tint: DayTone.green,
                        value: '$medsTaken/${_medKeys.length}',
                        label: context.t('body.medications'),
                        progress: medsTaken / _medKeys.length,
                        onTap: openBody,
                      ),
                    ),
                  ],
                ),
              ),
              if (focus.isNotEmpty) ...[
                Divider(height: 1, color: c.border),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => widget.onNavigate('/work'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const DayIconTile(
                            icon: LucideIcons.crosshair,
                            tint: DayTone.orange,
                            size: 36,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dayTr(
                                      context, 'today.focus', "Today's focus"),
                                  style: DbType.caption.copyWith(
                                    color: DayTone.orange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  focus,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(
                                    color: c.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(dayChevron(context),
                              size: 18, color: c.textFaint),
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

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
    required this.progress,
    required this.onTap,
    this.onQuickAdd,
  });
  final IconData icon;
  final Color tint;
  final String value;
  final String label;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback? onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final done = progress >= 1;
    return DayPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EryduSymbol(icon: icon, size: 25, color: tint),
                const Spacer(),
                if (onQuickAdd != null)
                  Semantics(
                    button: true,
                    label: '+1 $label',
                    child: GestureDetector(
                      onTap: onQuickAdd,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration:
                            BoxDecoration(color: tint, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const Icon(LucideIcons.plus,
                            size: 15, color: Colors.white),
                      ),
                    ),
                  )
                else if (done)
                  Icon(LucideIcons.checkCircle, size: 18, color: tint),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: DbType.titleLg.copyWith(
                  color: c.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.caption.copyWith(color: c.textMuted, fontSize: 11),
            ),
            const SizedBox(height: 8),
            DayProgressBar(
              value: progress.clamp(0.0, 1.0),
              track: tint.withValues(alpha: 0.15),
              fill: tint,
              height: 4,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Explore: one featured daily destination with no duplicate actions ──

typedef _DiscoveryAction = ({
  String route,
  String label,
  IconData icon,
  Color tint,
});

List<_DiscoveryAction> _discoveryActions(BuildContext context) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  return [
    (
      route: '/side-quests',
      label: context.t('nav.challenges'),
      icon: LucideIcons.flag,
      tint: DayTone.indigo,
    ),
    for (final link in [DayDest.practice, DayDest.roleplay, DayDest.stories])
      (
        route: link.route,
        label: link.label(context),
        icon: link.icon,
        tint: link.tint,
      ),
    (
      route: '/learn/hear-it',
      label: isAr ? 'استمع وميّز' : 'Hear It',
      icon: LucideIcons.ear,
      tint: DayTone.teal,
    ),
    (
      route: '/match-madness',
      label: isAr ? 'طابق الكلمات' : 'Match words',
      icon: LucideIcons.shuffle,
      tint: DayTone.orange,
    ),
    (
      route: '/radio',
      label: isAr ? 'الراديو' : 'Radio',
      icon: LucideIcons.radio,
      tint: DayTone.purple,
    ),
    (
      route: '/speaking',
      label: isAr ? 'تحدّث الآن' : 'Speak now',
      icon: LucideIcons.mic,
      tint: DayTone.pink,
    ),
  ];
}

/// A single compact discovery surface. One unique activity is promoted to
/// the header each local calendar day and is removed from the actions below.
