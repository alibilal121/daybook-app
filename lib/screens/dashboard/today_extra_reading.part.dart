part of 'today_tab.dart';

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
