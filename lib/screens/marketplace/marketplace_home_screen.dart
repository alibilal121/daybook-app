import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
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
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        title: Text(t.t('nav.marketplace')),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () => Navigator.pushNamed(context, '/marketplace/wishlist'),
          ),
          IconButton(
            icon: const Icon(Icons.library_books_outlined),
            onPressed: () => Navigator.pushNamed(context, '/marketplace/library'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: t.t('marketplace.searchHint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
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
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return FilterChip(
                      label: Text(t.t('marketplace.all')),
                      selected: _gradeFilter == null,
                      onSelected: (_) {
                        setState(() => _gradeFilter = null);
                        _load();
                      },
                    );
                  }
                  final c = _categories[i - 1];
                  final id = c['id']?.toString() ?? '';
                  final name = MarketplaceApi.localized(c, 'name', lang);
                  return FilterChip(
                    label: Text(name),
                    selected: _gradeFilter == id,
                    onSelected: (_) {
                      setState(() => _gradeFilter = id);
                      _load();
                    },
                  );
                },
              ),
            ),
          Expanded(
            child: _loading
                ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
                : _books.isEmpty
                    ? _empty(t, p)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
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
        ],
      ),
    );
  }

  Widget _empty(dynamic t, AppPalette p) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📚', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 12),
            Text(t.t('marketplace.empty'),
                style: TextStyle(color: p.slate)),
          ],
        ),
      );
}
