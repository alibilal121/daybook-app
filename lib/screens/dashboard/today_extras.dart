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
  static const _medKeys = ['magnesium', 'vitaminD', 'multivitamin', 'melatonin'];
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
    final steps = context.watch<AutoStepsProvider>().steps ?? dayInt(s['steps']);
    final meds = s['meds'] is Map ? s['meds'] as Map : const {};
    final medsTaken = _medKeys.where((k) => meds[k] == true).length;
    final focus = (s['tomorrow_priority'] ?? '').toString().trim();

    void openBody() => widget.onNavigate('/body');

    return _Gap(
      child: DaySection(
        title: dayTrAr(context, 'today.yourDay', 'Look after you', 'اعتنِ بنفسك'),
        eyebrow: dayTrAr(context, 'today.calm.wellbeing', 'Mind & body', 'الذهن والجسد'),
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
                                  dayTr(context, 'today.focus',
                                      "Today's focus"),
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
                Icon(icon, size: 18, color: tint),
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

// ── Explore: "Try today" + 4 shortcuts ───────────────────────────────────

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.pendingRequests, required this.onNavigate});
  final int pendingRequests;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Quests, league, review and the shop are reachable from the cards and
    // header pills above — the grid keeps only what has no card.
    final links = [
      DayDest.practice,
      DayDest.roleplay,
      DayDest.stories,
      DayDest.friends,
    ];

    // One activity from the Practice / Play menu, rotating daily, so
    // students discover features they've never opened. Excludes anything
    // already in the grid above.
    final picks = <(IconData, Color, String, String, String)>[
      (LucideIcons.ear, DayTone.teal, dayTr(context, 'nav.hearIt', 'Hear it'),
          dayTr(context, 'today.tryHearIt', 'Train your ear with real words'),
          '/learn/hear-it'),
      (LucideIcons.shuffle, DayTone.orange, context.t('page.match'),
          dayTr(context, 'today.tryMatch', 'Beat the clock matching words'),
          '/match-madness'),
      (LucideIcons.radio, DayTone.pink, context.t('page.radio'),
          dayTr(context, 'today.tryRadio', 'Listen to a short episode'),
          '/radio'),
      (LucideIcons.mic, DayTone.red, context.t('auto.speaking'),
          dayTr(context, 'today.trySpeaking',
              'Record yourself and get feedback'),
          '/speaking'),
      (LucideIcons.flag, DayTone.indigo,
          dayTr(context, 'nav.challenges', 'Challenges'),
          dayTr(context, 'today.trySideQuest', 'Take on a quick side quest'),
          '/side-quests'),
    ];
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    final pick = picks[dayOfYear % picks.length];

    return DaySection(
      title: dayTrAr(context, 'auto.jump_to', 'Follow your curiosity', 'تابع فضولك'),
      eyebrow: dayTrAr(context, 'today.calm.moreWays', 'A change of pace', 'تغيير في الإيقاع'),
      child: DaySurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onNavigate(pick.$5),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      DayAppIcon(icon: pick.$1, tint: pick.$2, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dayTr(context, 'today.tryToday', 'Try today'),
                              style: DbType.caption.copyWith(
                                color: pick.$2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              pick.$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.body.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              pick.$4,
                              maxLines: 1,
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
            Divider(height: 1, color: c.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
              child: Row(
                children: [
                  for (final d in links)
                    Expanded(
                      child: DayPressable(
                        onTap: () => onNavigate(d.route),
                        child: SizedBox(
                          height: 84,
                          child: Column(
                            children: [
                              DayAppIcon(
                                icon: d.icon,
                                tint: d.tint,
                                badge:
                                    d == DayDest.friends ? pendingRequests : 0,
                              ),
                              const SizedBox(height: 7),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: Text(
                                  d.label(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: DbType.caption.copyWith(
                                    color: c.text,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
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
          ],
        ),
      ),
    );
  }
}

// ── Keep exploring: Adventure + your library ─────────────────────────────

class _KeepExploring extends StatefulWidget {
  const _KeepExploring({required this.tick, required this.onNavigate});
  final int tick;
  final ValueChanged<String> onNavigate;

  @override
  State<_KeepExploring> createState() => _KeepExploringState();
}

class _KeepExploringState extends State<_KeepExploring> {
  static const _bookLimit = 6;

  int _gatesPassed = 0;
  int _gatesTotal = 0;
  List<Map<String, dynamic>> _books = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch());
  }

  @override
  void didUpdateWidget(covariant _KeepExploring old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _fetch();
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    final api = context.read<ApiClient>();
    await Future.wait([_fetchAdventure(api), _fetchBooks(api)]);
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
    final hasAdventure = _gatesTotal > 0;
    final hasBooks = _books.isNotEmpty;
    // Nothing of the learner's own to show yet: offer marketplace books to explore.
    if (!hasAdventure && _books.isEmpty) {
      return _Gap(
        child: DaySection(
          title: dayTr(context, 'today.discoverBooks', 'Discover books'),
          actionLabel: dayTr(context, 'today.browseAll', 'Browse all'),
          onAction: () => Navigator.pushNamed(context, '/marketplace'),
          child: const DiscoverBooksShelf(showTitle: false),
        ),
      );
    }

    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final freeLabel = context.t('marketplace.free');

    return _Gap(
      child: DaySection(
        title: dayTrAr(context, 'today.keepExploring', 'There\u2019s more to discover', 'هناك المزيد لتكتشفه'),
        eyebrow: dayTrAr(context, 'today.calm.bookshelf', 'Your little bookshelf', 'رفّك الصغير'),
        actionLabel:
            _books.isEmpty ? null : context.t('marketplace.library'),
        onAction: _books.isEmpty
            ? null
            : () => Navigator.pushNamed(context, '/marketplace/library'),
        child: SizedBox(
          // 120px-wide book card = 160px cover + ~112px text. 200 made the
          // library books overflow by 58px (yellow/black stripes).
          height: hasBooks ? 284 : 200,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              if (hasAdventure) ...[
                _AdventureTile(
                  passed: _gatesPassed,
                  total: _gatesTotal,
                  onTap: () => widget.onNavigate('/adventure'),
                ),
                const SizedBox(width: 12),
              ],
              for (final b in _books) ...[
                SizedBox(
                  width: 120,
                  child: BookCard(
                    book: b,
                    lang: lang,
                    freeLabel: freeLabel,
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/marketplace/book',
                      arguments: {'bookId': b['id'].toString()},
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdventureTile extends StatelessWidget {
  const _AdventureTile({
    required this.passed,
    required this.total,
    required this.onTap,
  });
  final int passed;
  final int total;
  final VoidCallback onTap;

  // Adventure's own sky + gold, so the tile reads as "the game".
  static const _skyTop = Color(0xFF8FB8D8);
  static const _skyBottom = Color(0xFFF3E3C3);
  static const _gold = Color(0xFFB8862F);
  static const _ink = Color(0xFF241A0E);

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : passed / total;
    return DayPressable(
      onTap: onTap,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_skyTop, _skyBottom],
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(LucideIcons.compass, size: 22, color: _gold),
            ),
            const Spacer(),
            Text(
              context.t('nav.adventure'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.title.copyWith(
                color: _ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _tx(context, 'today.gatesPassed', '{n} of {total} gates',
                  {'n': '$passed', 'total': '$total'}),
              style: DbType.caption.copyWith(
                color: _ink.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            DayProgressBar(
              value: progress,
              track: _gold.withValues(alpha: 0.2),
              fill: _gold,
              height: 5,
            ),
          ],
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
  _ReadingItem({required this.key, required this.at, required this.title, required this.sub, required this.pct, required this.open});
  final String key;
  final int at;
  final String title;
  final String sub;
  final int pct;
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
      return raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _saveHidden(Map<String, dynamic> m) async {
    try {
      (await SharedPreferences.getInstance()).setString(_prefKey, jsonEncode(m));
    } catch (_) {/* not saved: the card just comes back */}
  }

  int _ms(Object? v) => DateTime.tryParse('$v')?.millisecondsSinceEpoch ?? 0;

  Future<void> _load() async {
    if (!mounted) return;
    final api = context.read<ApiClient>();
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final items = <_ReadingItem>[];
    try {
      final r = await api.get('/marketplace/in-progress', queryParams: {'limit': 3});
      for (final b in (r.data is List ? r.data as List : const []).whereType<Map>()) {
        final at = _ms(b['last_read_at']);
        final pct = (b['overall_pct'] as num?)?.toInt() ?? 0;
        if (at == 0 || pct >= 100) continue;
        final id = '${b['id']}';
        final lesson = b['last_lesson_id'];
        items.add(_ReadingItem(
          key: 'b$id', at: at, pct: pct,
          title: MarketplaceApi.localized(Map<String, dynamic>.from(b), 'title', lang),
          sub: '${b['last_lesson_title'] ?? ''}',
          open: () {
            if (lesson == null) {
              Navigator.pushNamed(context, '/marketplace/book', arguments: {'bookId': id});
            } else {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ChapterReaderScreen(bookId: id, lessonId: '$lesson')));
            }
          },
        ));
      }
    } catch (_) {}
    try {
      final r = await api.get('/library/mine');
      for (final b in (r.data is List ? r.data as List : const []).whereType<Map>()) {
        final at = _ms(b['last_read_at']);
        final pct = (b['progress_pct'] as num?)?.toInt() ?? 0;
        if (at == 0 || pct >= 100) continue;
        final id = '${b['id']}';
        items.add(_ReadingItem(
          key: 'u$id', at: at, pct: pct, title: '${b['title']}', sub: '',
          open: () => Navigator.pushNamed(context, '/library/mine', arguments: {'bookId': id}),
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
    if (mounted) setState(() { _item = last; _justHidden = false; });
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
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: theme.dividerColor)),
              child: Row(children: [
                Expanded(child: Text(p('Hidden from home. It comes back when you read again.', 'تم الإخفاء. يعود عندما تقرأ مجددًا.'), style: theme.textTheme.bodySmall)),
                TextButton(onPressed: _undo, child: Text(p('Undo', 'تراجع'))),
              ]),
            )
          : Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                InkWell(
                  onTap: i.open,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 44, 14),
                    child: Row(children: [
                      Container(
                        width: 48, height: 64,
                        decoration: BoxDecoration(color: const Color(0xFFEBE3D3), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(LucideIcons.bookOpen, color: Color(0xFF74664E)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p('KEEP READING', 'تابع القراءة'), style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          if (i.sub.isNotEmpty) Text(i.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 8),
                          ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: i.pct / 100, minHeight: 5)),
                          const SizedBox(height: 4),
                          Text('${i.pct}% ${p('read', 'مقروء')}', style: theme.textTheme.labelSmall),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ]),
                  ),
                ),
                PositionedDirectional(
                  top: 2, end: 2,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    tooltip: p('Hide from home', 'إخفاء من الرئيسية'),
                    icon: Icon(Icons.close_rounded, color: theme.hintColor),
                    onPressed: _hide,
                  ),
                ),
              ]),
            ),
    );
  }
}
