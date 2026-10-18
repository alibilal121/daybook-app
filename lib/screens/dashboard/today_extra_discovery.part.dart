part of 'today_tab.dart';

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
