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
class TodayJumpToSection extends StatelessWidget {
  const TodayJumpToSection({
    super.key,
    required this.pendingRequests,
    required this.onNavigate,
  });

  final int pendingRequests;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final all = _discoveryActions(context);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day)
        .difference(DateTime(2026, 1, 1))
        .inDays;
    final featured = all[day % all.length];

    // The challenge is a featured-only action; the other three frequent
    // shortcuts are shown unless they are today's featured action.
    final shortcuts = all
        .skip(1)
        .take(3)
        .where((a) => a.route != featured.route)
        .toList(growable: false);

    return DaySection(
      title: context.t('auto.jump_to'),
      child: DaySurface(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      featured.tint.withValues(alpha: .11),
                      featured.tint.withValues(alpha: .035),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: featured.tint.withValues(alpha: .13),
                  ),
                ),
                child: InkWell(
                  key: const ValueKey('home-featured-challenge'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onNavigate(featured.route),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(10, 10, 11, 10),
                    child: Row(
                      children: [
                        _JumpIcon(
                          icon: featured.icon,
                          color: featured.tint,
                          size: 43,
                          iconSize: 22,
                          solid: true,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isAr ? 'جرّب اليوم' : 'Try today',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption.copyWith(
                                  color: featured.tint,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                featured.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.body.copyWith(
                                  color: c.text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.22,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          isAr
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          size: 17,
                          color: c.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (shortcuts.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(0, 9, 0, 9),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: Row(
                      children: [
                        for (final link in shortcuts)
                          Expanded(
                            child: InkWell(
                              key: ValueKey('home-shortcut-${link.route}'),
                              onTap: () => onNavigate(link.route),
                              borderRadius: BorderRadius.circular(13),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _JumpIcon(
                                      icon: link.icon,
                                      color: link.tint,
                                      size: 42,
                                      iconSize: 21,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      link.label,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: DbType.caption.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                        color: c.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Divider(height: 1, thickness: .7, color: c.border),
            ),
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(2, 9, 2, 8),
              child: Text(
                isAr ? 'أنشطة التعلم السريع' : 'Quick activities',
                maxLines: 2,
                style: DbType.caption.copyWith(
                  color: c.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TodayPracticeActivities(
              onNavigate: onNavigate,
              excludedRoute: featured.route,
            ),
          ],
        ),
      ),
    );
  }
}

class TodayPracticeActivities extends StatelessWidget {
  const TodayPracticeActivities({
    super.key,
    required this.onNavigate,
    this.excludedRoute,
  });

  final ValueChanged<String> onNavigate;
  final String? excludedRoute;

  static const routes = [
    '/learn/hear-it',
    '/match-madness',
    '/radio',
    '/speaking',
    '/side-quests',
  ];

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final actions = _discoveryActions(context);
    // Preserve the five-activity order and keep the daily featured item unique.
    final items = [
      for (final route in routes)
        for (final action in actions)
          if (action.route == route && route != excludedRoute) action,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 620 ? 4 : 2;
        const gap = 8.0;
        final tileWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: item.tint.withValues(alpha: .055),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: item.tint.withValues(alpha: .14),
                      ),
                    ),
                    child: InkWell(
                      key: ValueKey('home-activity-${item.route}'),
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => onNavigate(item.route),
                      child: Padding(
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(7, 7, 7, 7),
                        child: Row(
                          children: [
                            _JumpIcon(
                              icon: item.icon,
                              color: item.tint,
                              size: 34,
                              iconSize: 18,
                              solid: true,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                  color: c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Shared flat Lucide icon tile: used for challenge, shortcuts and actions.
class _JumpIcon extends StatelessWidget {
  const _JumpIcon({
    required this.icon,
    required this.color,
    required this.size,
    required this.iconSize,
    this.solid = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: solid ? .12 : .085),
        borderRadius: BorderRadius.circular(size * .30),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

// ── Keep exploring: Adventure + marketplace discovery + owned library ──────

class _KeepExploring extends StatefulWidget {
  const _KeepExploring({required this.tick, required this.onNavigate});
  final int tick;
  final ValueChanged<String> onNavigate;

  @override
  State<_KeepExploring> createState() => _KeepExploringState();
}

class _KeepExploringState extends State<_KeepExploring> {
  static const _bookLimit = 6;
  static const _discoverLimit = 4;

  RiderVariant _rider = seeker;
  List<Map<String, dynamic>> _marketBooks = const [];
  int _gatesPassed = 0;
  int _gatesTotal = 0;
  List<Map<String, dynamic>> _books = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadRider();
      _fetch();
    });
  }

  Future<void> _loadRider() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _rider =
          resolveVariant(variantKey: prefs.getString('adventure_rider')));
    } catch (_) {
      // Keep the standard Seeker character when local preferences are missing.
    }
  }

  @override
  void didUpdateWidget(covariant _KeepExploring old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) {
      _loadRider();
      _fetch();
    }
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    final api = context.read<ApiClient>();
    await Future.wait([
      _fetchAdventure(api),
      _fetchBooks(api),
      _fetchMarketplace(api),
    ]);
  }

  /// Prefer featured books, enriched with detail fields for ratings, lessons
  /// and price. The featured endpoint itself omits those fields.
  Future<void> _fetchMarketplace(ApiClient api) async {
    final market = MarketplaceApi(api);
    final featured = <Map<String, dynamic>>[];
    final catalog = <Map<String, dynamic>>[];
    try {
      featured.addAll(await market.featuredBooks(limit: _discoverLimit));
    } catch (_) {}
    try {
      final page = await market.listBooks(limit: 20);
      catalog.addAll((page['books'] as List).whereType<Map<String, dynamic>>());
    } catch (_) {}

    final inCatalog = {
      for (final b in catalog) b['id'].toString(): b,
    };
    final seen = <String>{};
    final suggestions = <Map<String, dynamic>>[];
    for (final book in [...featured, ...catalog]) {
      final id = book['id']?.toString();
      if (id == null || id.isEmpty || !seen.add(id)) continue;
      suggestions.add({
        ...book,
        ...?inCatalog[id],
      });
      if (suggestions.length >= _discoverLimit) break;
    }

    // Published featured books are sometimes older than the newest 20 in the
    // catalog, so enrich those from /books/:id without a backend change.
    await Future.wait(suggestions.map((book) async {
      if (book['rating_avg'] != null &&
          book['rating_count'] != null &&
          book['total_lessons'] != null) {
        return;
      }
      try {
        final detail = await market.getBook(book['id'].toString());
        book.addAll(detail);
      } catch (_) {
        // Still show the verified book, without inventing rating values.
      }
    }));

    if (!mounted) return;
    setState(() => _marketBooks = suggestions);
  }

  /// Same pick order as AdventureHomeScreen: the balance target, else the
  /// first book with gates, else the first book.
  Future<void> _fetchAdventure(ApiClient api) async {
    try {
      final world = await AdventureApi(api).worldTree();
      final books = ((world['books'] as List?) ?? const [])
          .whereType<Map>()
          .map((b) => Map<String, dynamic>.from(b))
          .toList();
      if (books.isEmpty) return;
      final picked = books.firstWhere(
        (b) => b['is_balance_target'] == true,
        orElse: () => books.firstWhere(
          (b) => ((b['gates'] as List?)?.isNotEmpty ?? false),
          orElse: () => books.first,
        ),
      );
      final gates = (picked['gates'] as List?)?.whereType<Map>().toList() ??
          const <Map>[];
      if (!mounted) return;
      setState(() {
        _gatesTotal = gates.length;
        _gatesPassed = gates.where((g) => g['passed'] == true).length;
      });
    } catch (_) {}
  }

  Future<void> _fetchBooks(ApiClient api) async {
    try {
      final books = await MarketplaceApi(api).myPurchases();
      if (!mounted) return;
      setState(() => _books = books.take(_bookLimit).toList());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final hasBooks = _books.isNotEmpty;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final ar = lang == 'ar';

    // Bookshop suggestions and owned books serve different purposes.
    final ownedIds = _books.map((b) => b['id']?.toString()).toSet();
    final discoveries = [
      ..._marketBooks.where((b) => !ownedIds.contains(b['id']?.toString())),
      ..._marketBooks.where((b) => ownedIds.contains(b['id']?.toString())),
    ].take(_discoverLimit).toList();

    final tiles = <Widget>[
      AdventureExploreTile(
        key: const ValueKey('explore-adventure'),
        passed: _gatesPassed,
        total: _gatesTotal,
        rider: _rider,
        onTap: () => widget.onNavigate('/adventure'),
      ),
      for (final book in discoveries)
        TodayMarketplaceBookTile(
          key: ValueKey('explore-book-${book['id']}'),
          book: book,
          lang: lang,
          onTap: () => Navigator.pushNamed(
            context,
            '/marketplace/book',
            arguments: {'bookId': book['id'].toString()},
          ),
        ),
    ];

    // Adventure is always the first discovery choice. Marketplace books
    // follow in recommendation order without shifting the first tile.
    final ordered = tiles;

    return _Gap(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DaySection(
            title: dayTr(context, 'today.keepExploring', 'Keep exploring'),
            actionLabel: ar ? 'سوق الكتب' : 'Book marketplace',
            onAction: () => Navigator.pushNamed(context, '/marketplace/books'),
            child: SizedBox(
              height: TodayMarketplaceBookTile.shelfHeightFor(context),
              child: ListView.separated(
                key: const ValueKey('home-explore-shelf'),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(start: 2, end: 6),
                itemCount: ordered.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, index) => ordered[index],
              ),
            ),
          ),
          if (hasBooks) ...[
            const SizedBox(height: 20),
            DaySection(
              title: ar ? 'مكتبتي' : 'My library',
              actionLabel: ar ? 'عرض مكتبتي' : 'View library',
              onAction: () =>
                  Navigator.pushNamed(context, '/marketplace/library'),
              child: SizedBox(
                height: TodayLibraryBookTile.shelfHeightFor(context),
                child: ListView.separated(
                  key: const ValueKey('home-library-shelf'),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsetsDirectional.only(start: 2, end: 6),
                  itemCount: _books.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final book = _books[index];
                    return TodayLibraryBookTile(
                      key: ValueKey('home-book-${book['id']}'),
                      book: book,
                      lang: lang,
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/marketplace/book',
                        arguments: {'bookId': book['id'].toString()},
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Consistent portrait-cover book tiles used on the Home tab. A book cover is
// always contained (never cropped or stretched) and the label area stays at a
// fixed height, even if an author or a cover is missing.
class TodayLibraryBookTile extends StatelessWidget {
  const TodayLibraryBookTile({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
  });

  static const double tileWidth = 146;
  static const double coverHeight = 184;
  static double shelfHeightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return 199 + 42 * scale;
  }

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final title = MarketplaceApi.localized(book, 'title', lang).trim();
    final rawCover = book['cover_url'] ?? book['cover'] ?? book['image'];
    final cover = MarketplaceApi.absoluteUrl(rawCover?.toString());

    Widget placeholder() => Center(
          child: Icon(LucideIcons.bookOpen, size: 40, color: c.textFaint),
        );

    return SizedBox(
      width: tileWidth,
      child: Semantics(
        button: true,
        label: title,
        child: DayPressable(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: tileWidth,
                height: coverHeight,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: cover.isEmpty
                      ? placeholder()
                      : Image.network(
                          cover,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) => placeholder(),
                        ),
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 38 * textScale,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uses the SAME Broomrider painter as the real Adventure world. This is
/// character art rather than a decorative 3D icon or an unrelated stock image.
class AdventureExploreCharacter extends StatelessWidget {
  const AdventureExploreCharacter({super.key, required this.rider});
  final RiderVariant rider;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _ExploreRiderPainter(rider),
          size: Size.infinite,
        ),
      );
}

class _ExploreRiderPainter extends CustomPainter {
  const _ExploreRiderPainter(this.rider);
  final RiderVariant rider;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 105;
    canvas.save();
    canvas.translate(size.width / 2, size.height * .88);
    canvas.scale(scale);
    drawBroomrider(canvas, 0, 0, 0, 0, .35, variant: rider);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExploreRiderPainter old) => old.rider != rider;
}

/// Primary Adventure entry, the same proportions as the discovery books.
class AdventureExploreTile extends StatelessWidget {
  const AdventureExploreTile({
    super.key,
    required this.passed,
    required this.total,
    required this.rider,
    required this.onTap,
  });
  final int passed;
  final int total;
  final RiderVariant rider;
  final VoidCallback onTap;

  static const _skyTop = Color(0xFF8FB8D8);
  static const _skyBottom = Color(0xFFF5E9CE);
  static const _gold = Color(0xFFB8862F);
  static const _ink = Color(0xFF241A0E);

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final ratio = total == 0 ? 0.0 : (passed / total).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label: ar ? 'المغامرة' : 'Adventure',
      child: DayPressable(
        onTap: onTap,
        child: Container(
          width: TodayLibraryBookTile.tileWidth,
          height: TodayMarketplaceBookTile.shelfHeightFor(context),
          padding: const EdgeInsets.all(12),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withValues(alpha: .35)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_skyTop, _skyBottom],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: AdventureExploreCharacter(rider: rider),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ar ? 'المغامرة' : 'Adventure',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                total == 0
                    ? (ar ? 'ابدأ رحلتك' : 'Explore your world')
                    : ar
                        ? 'اجتزت $passed من $total بوابة'
                        : '$passed of $total gates',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DbType.caption.copyWith(
                  color: _ink.withValues(alpha: .7),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 8),
              DayProgressBar(
                value: ratio,
                height: 4,
                track: _gold.withValues(alpha: .2),
                fill: _gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marketplace recommendation: full book cover, honest review stars,
/// featured status, price and the lesson count supplied by the real API.
class TodayMarketplaceBookTile extends StatelessWidget {
  const TodayMarketplaceBookTile({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
  });

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;

  static double shelfHeightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return 210 + 83 * scale;
  }

  static double? _rating(Object? value) {
    final raw = value?.toString();
    if (raw == null) return null;
    final rating = double.tryParse(raw);
    if (rating == null || rating <= 0) return null;
    return rating.clamp(0.0, 5.0);
  }

  static int? _count(Object? value) => int.tryParse(value?.toString() ?? '');

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final ar = lang == 'ar' || lang == 'ku';
    final title = MarketplaceApi.localized(book, 'title', lang).trim();
    final cover = MarketplaceApi.absoluteUrl(book['cover_url']?.toString());
    final reviews = _count(book['rating_count']) ?? 0;
    final rating = _rating(book['rating_avg']);
    final hasReviews = reviews > 0 && rating != null;
    final lessons = _count(book['total_lessons']);
    final featured = book['is_featured'] == true ||
        book['is_featured'] == 1 ||
        book['is_featured'] == '1';
    final isFree = MarketplaceApi.isFree(book);
    final price =
        isFree ? (ar ? 'مجاني' : 'Free') : MarketplaceApi.priceLabel(book);
    final localizedTitleDirection = RegExp(r'[؀-ۿ]').hasMatch(title)
        ? TextDirection.rtl
        : TextDirection.ltr;

    Widget bookCover() => ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: cover.isEmpty
              ? Center(
                  child:
                      Icon(LucideIcons.bookOpen, size: 42, color: c.textFaint))
              : Image.network(
                  cover,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(LucideIcons.bookOpen,
                        size: 42, color: c.textFaint),
                  ),
                ),
        );

    return SizedBox(
      width: TodayLibraryBookTile.tileWidth,
      child: Semantics(
        button: true,
        label: title,
        child: DayPressable(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: TodayLibraryBookTile.tileWidth,
                height: TodayLibraryBookTile.coverHeight,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    bookCover(),
                    if (featured)
                      PositionedDirectional(
                        top: 7,
                        start: 7,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.surface.withValues(alpha: .95),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 4),
                            child: Text(
                              ar ? 'مميز' : 'Featured',
                              style: DbType.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: c.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38 * textScale,
                child: Text(
                  title,
                  textDirection: localizedTitleDirection,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.24,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 19 * textScale,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 5; i++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 1),
                        child: Icon(
                          LucideIcons.star,
                          size: 12,
                          color: hasReviews && i < rating.round()
                              ? c.warning
                              : c.textFaint,
                        ),
                      ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        hasReviews
                            ? '${rating.toStringAsFixed(1)} ($reviews)'
                            : (ar ? 'جديد' : 'New'),
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(
                          fontSize: 10,
                          color: c.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 19 * textScale,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(
                          color: isFree ? c.success : c.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (lessons != null && lessons > 0) ...[
                      const SizedBox(width: 6),
                      Icon(LucideIcons.bookOpen, size: 11, color: c.textMuted),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          ar ? '$lessons درس' : '$lessons lessons',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.caption.copyWith(
                            fontSize: 10,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Continue reading ─────────────────────────────────────────────────────
// The book read last (a library book or one the learner uploaded) with a button to carry on. The × hides it
// until the book is read again; the hidden time is compared with the last-read time, so nothing is lost.

class _ContinueReadingCard extends StatefulWidget {
  const _ContinueReadingCard({required this.tick});
  final int tick;
  @override
  State<_ContinueReadingCard> createState() => _ContinueReadingCardState();
}

class _ReadingItem {
  _ReadingItem({
    required this.key,
    required this.at,
    required this.title,
    required this.sub,
    required this.pct,
    required this.open,
    this.coverUrl,
  });
  final String key;
  final int at;
  final String title;
  final String sub;
  final int pct;
  final String? coverUrl;
  final VoidCallback open;
}

class _ContinueReadingCardState extends State<_ContinueReadingCard> {
  static const _prefKey = 'home_hidden_reading';
  _ReadingItem? _item;
  bool _justHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant _ContinueReadingCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _load();
  }

  Future<Map<String, dynamic>> _hiddenMap() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_prefKey);
      return raw == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _saveHidden(Map<String, dynamic> m) async {
    try {
      (await SharedPreferences.getInstance())
          .setString(_prefKey, jsonEncode(m));
    } catch (_) {/* not saved: the card just comes back */}
  }

  int _ms(Object? v) => DateTime.tryParse('$v')?.millisecondsSinceEpoch ?? 0;

  Future<void> _load() async {
    if (!mounted) return;
    final api = context.read<ApiClient>();
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final items = <_ReadingItem>[];
    try {
      final r =
          await api.get('/marketplace/in-progress', queryParams: {'limit': 3});
      for (final b
          in (r.data is List ? r.data as List : const []).whereType<Map>()) {
        final at = _ms(b['last_read_at']);
        final pct = (b['overall_pct'] as num?)?.toInt() ?? 0;
        if (at == 0 || pct >= 100) continue;
        final id = '${b['id']}';
        final lesson = b['last_lesson_id'];
        items.add(_ReadingItem(
          key: 'b$id',
          at: at,
          pct: pct,
          title: MarketplaceApi.localized(
              Map<String, dynamic>.from(b), 'title', lang),
          sub: '${b['last_lesson_title'] ?? ''}',
          coverUrl: MarketplaceApi.absoluteUrl(b['cover_url']?.toString()),
          open: () {
            if (lesson == null) {
              Navigator.pushNamed(context, '/marketplace/book',
                  arguments: {'bookId': id});
            } else {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChapterReaderScreen(
                          bookId: id, lessonId: '$lesson')));
            }
          },
        ));
      }
    } catch (_) {}
    try {
      final r = await api.get('/library/mine');
      for (final b
          in (r.data is List ? r.data as List : const []).whereType<Map>()) {
        final at = _ms(b['last_read_at']);
        final pct = (b['progress_pct'] as num?)?.toInt() ?? 0;
        if (at == 0 || pct >= 100) continue;
        final id = '${b['id']}';
        items.add(_ReadingItem(
          key: 'u$id',
          at: at,
          pct: pct,
          title: '${b['title']}',
          sub: '',
          open: () => Navigator.pushNamed(context, '/library/mine',
              arguments: {'bookId': id}),
        ));
      }
    } catch (_) {}
    items.sort((a, b) => b.at.compareTo(a.at));
    final hidden = await _hiddenMap();
    _ReadingItem? last;
    for (final i in items) {
      final h = hidden[i.key];
      if (h is num && h >= i.at) continue; // hidden until it is read again
      last = i;
      break;
    }
    if (mounted) {
      setState(() {
        _item = last;
        _justHidden = false;
      });
    }
  }

  Future<void> _hide() async {
    final i = _item;
    if (i == null) return;
    final m = await _hiddenMap();
    m[i.key] = DateTime.now().millisecondsSinceEpoch;
    await _saveHidden(m);
    if (mounted) setState(() => _justHidden = true);
  }

  Future<void> _undo() async {
    final i = _item;
    if (i == null) return;
    final m = await _hiddenMap();
    m.remove(i.key);
    await _saveHidden(m);
    if (mounted) setState(() => _justHidden = false);
  }

  @override
  Widget build(BuildContext context) {
    final i = _item;
    if (i == null) return const SizedBox.shrink();
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final ar = lang == 'ar' || lang == 'ku';
    final theme = Theme.of(context);
    String p(String en, String a) => ar ? a : en;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _justHidden
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: theme.dividerColor)),
              child: Row(children: [
                Expanded(
                    child: Text(
                        p('Hidden from home. It comes back when you read again.',
                            'تم الإخفاء. يعود عندما تقرأ مجددًا.'),
                        style: theme.textTheme.bodySmall)),
                TextButton(onPressed: _undo, child: Text(p('Undo', 'تراجع'))),
              ]),
            )
          : Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 540;
                  final green = const Color(0xFF4E7140);
                  final muted =
                      theme.colorScheme.onSurface.withValues(alpha: 0.67);
                  final pct = i.pct.clamp(0, 100);
                  final cover = ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: wide ? 78 : 60,
                      height: wide ? 108 : 82,
                      child: (i.coverUrl?.isNotEmpty ?? false)
                          ? Image.network(
                              i.coverUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: const Color(0xFFEBE3D3),
                                child: const Icon(LucideIcons.bookOpen),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFEBE3D3),
                              child: const Icon(LucideIcons.bookOpen),
                            ),
                    ),
                  );
                  final resume = FilledButton.icon(
                    onPressed: i.open,
                    icon: const Icon(LucideIcons.arrowRight, size: 18),
                    label: Text(p('Continue reading', 'تابع القراءة')),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: const StadiumBorder(),
                    ),
                  );
                  return Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                            16, 22, 40, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                cover,
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(p('KEEP READING', 'تابع القراءة'),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                  color: muted,
                                                  fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 4),
                                      Text(i.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w800)),
                                      if (i.sub.isNotEmpty)
                                        Text(i.sub,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(color: muted)),
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: pct / 100,
                                          minHeight: 7,
                                          color: green,
                                          backgroundColor: theme.dividerColor,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerEnd,
                                        child: Text(
                                            '$pct% ${p('read', 'مقروء')}',
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                    color: muted,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                ),
                                if (wide) ...[
                                  const SizedBox(width: 12),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 25),
                                    child: resume,
                                  ),
                                ],
                              ],
                            ),
                            if (!wide) ...[
                              const SizedBox(height: 16),
                              resume,
                            ],
                          ],
                        ),
                      ),
                      PositionedDirectional(
                        end: 2,
                        top: 2,
                        child: IconButton(
                          iconSize: 19,
                          tooltip: p('Hide from home', 'إخفاء من الرئيسية'),
                          icon: Icon(LucideIcons.x, color: muted),
                          onPressed: _hide,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}
