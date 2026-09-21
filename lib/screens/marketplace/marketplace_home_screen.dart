import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';
import 'widgets/book_card.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});
  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  late final MarketplaceApi _api;
  final _searchCtl = TextEditingController();
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _categories = [];
  String? _gradeFilter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _api.listBooks(
        search: _searchCtl.text.trim(),
        gradeId: _gradeFilter,
      );
      final cats = await _api.categories();
      if (!mounted) return;
      setState(() {
        _books = (res['books'] as List).cast<Map<String, dynamic>>();
        _categories = cats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(t.t('nav.marketplace')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.heart),
            tooltip: 'Wishlist',
            onPressed: () => Navigator.pushNamed(context, '/marketplace/wishlist'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.libraryBig),
            tooltip: 'My library',
            onPressed: () => Navigator.pushNamed(context, '/marketplace/library'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x2,
            ),
            child: TextField(
              controller: _searchCtl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: t.t('marketplace.searchHint'),
                prefixIcon: const Icon(LucideIcons.search),
                suffixIcon: _searchCtl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(LucideIcons.x),
                        onPressed: () {
                          _searchCtl.clear();
                          _load();
                        },
                      ),
              ),
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: DbSpace.x2),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return DbPill(
                      label: t.t('marketplace.all'),
                      selected: _gradeFilter == null,
                      onTap: () {
                        setState(() => _gradeFilter = null);
                        _load();
                      },
                    );
                  }
                  final cat = _categories[i - 1];
                  final id = cat['id']?.toString() ?? '';
                  final name = MarketplaceApi.localized(cat, 'name', lang);
                  return DbPill(
                    label: name,
                    selected: _gradeFilter == id,
                    onTap: () {
                      setState(() => _gradeFilter = id);
                      _load();
                    },
                  );
                },
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: DbMotion.base,
              switchInCurve: DbMotion.easeOut,
              switchOutCurve: DbMotion.easeIn,
              child: _loading
                  ? const Padding(
                      key: ValueKey('loading'),
                      padding: EdgeInsets.all(DbSpace.x5),
                      child: DbListSkeleton(rows: 6),
                    )
                  : _books.isEmpty
                      ? DbEmptyState(
                          key: const ValueKey('empty'),
                          icon: LucideIcons.bookOpen,
                          title: t.t('marketplace.empty'),
                        )
                      : RefreshIndicator(
                          key: const ValueKey('loaded'),
                          onRefresh: _load,
                          child: GridView.builder(
                            padding: const EdgeInsets.all(DbSpace.x4),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: DbSpace.x3 + 2,
                              crossAxisSpacing: DbSpace.x3 + 2,
                              childAspectRatio: 0.62,
                            ),
                            itemCount: _books.length,
                            itemBuilder: (_, i) => BookCard(
                              book: _books[i],
                              lang: lang,
                              freeLabel: t.t('marketplace.free'),
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/marketplace/book',
                                arguments: {'bookId': _books[i]['id'].toString()},
                              ),
                            ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
