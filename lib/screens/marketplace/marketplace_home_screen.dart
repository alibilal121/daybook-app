import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../providers/pro_provider.dart';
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
  final Set<String> _favorites = {};
  final Set<String> _ownedIds = {};
  final Set<String> _favoriteBusy = {};
  final Set<String> _bookBusy = {};

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
    _refreshStates();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProProvider>().load();
    });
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

  Future<void> _refreshStates() async {
    try {
      final owned = await _api.myPurchases();
      if (mounted) {
        setState(() => _ownedIds
          ..clear()
          ..addAll(owned.map((b) => b['id'].toString())));
      }
    } catch (e) {
      debugPrint('[marketplace] ownership refresh: $e');
    }
    try {
      final favorites = await _api.wishlist();
      if (mounted) {
        setState(() => _favorites
          ..clear()
          ..addAll(favorites.map((b) => b['id'].toString())));
      }
    } catch (e) {
      debugPrint('[marketplace] favorite refresh: $e');
    }
  }

  Future<void> _toggleFavorite(String id) async {
    if (_favoriteBusy.contains(id)) return;
    final wasFavorite = _favorites.contains(id);
    setState(() => _favoriteBusy.add(id));
    try {
      if (wasFavorite) {
        await _api.removeFromWishlist(id);
      } else {
        await _api.addToWishlist(id);
      }
      if (!mounted) return;
      setState(() {
        if (wasFavorite) {
          _favorites.remove(id);
        } else {
          _favorites.add(id);
        }
      });
    } catch (e) {
      debugPrint('[marketplace] favorite failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(Localizations.localeOf(context).languageCode == 'ar'
              ? 'تعذّر تحديث المفضلة، أعد المحاولة.'
              : context.t('ui.could_not_update_favorites_please_try_again')),
        ));
      }
    } finally {
      if (mounted) setState(() => _favoriteBusy.remove(id));
    }
  }

  Future<void> _openBookDetails(String id) async {
    await Navigator.pushNamed(
      context,
      '/marketplace/book',
      arguments: {'bookId': id},
    );
    if (mounted) await _refreshStates();
  }

  Future<void> _addBook(String id) async {
    if (_bookBusy.contains(id)) return;
    setState(() => _bookBusy.add(id));
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    try {
      final result = await _api.checkoutBook(id);
      if (!mounted) return;
      final method = result['method']?.toString();
      if (method == 'pro') {
        await _openPro();
        return;
      }
      if (!{'free', 'pro_library', 'owned'}.contains(method)) {
        throw StateError('Unknown library entitlement result');
      }
      await _refreshStates();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isAr
            ? 'تمت إضافة الكتاب إلى مكتبتك.'
            : context.t('ui.book_added_to_your_library')),
      ));
    } catch (error) {
      debugPrint('[marketplace] Add to Library failed: $error');
      await _refreshStates();
      if (!mounted || _ownedIds.contains(id)) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isAr
            ? 'تعذّر إضافة الكتاب إلى المكتبة.'
            : context.t('ui.could_not_add_the_book_to_your_library')),
      ));
    } finally {
      if (mounted) setState(() => _bookBusy.remove(id));
    }
  }

  Future<void> _openPro() async {
    await Navigator.pushNamed(context, '/pro');
    if (!mounted) return;
    await context.read<ProProvider>().load();
    if (mounted) await _refreshStates();
  }

  void _onBookAction(Map<String, dynamic> book) {
    final id = book['id'].toString();
    if (_ownedIds.contains(id)) {
      Navigator.pushNamed(context, '/school/books', arguments: {'bookId': id});
    } else if (MarketplaceApi.isFree(book) ||
        context.read<ProProvider>().isPro) {
      _addBook(id);
    } else {
      _openPro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);
    final isPro = context.watch<ProProvider>().isPro;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(t.t('nav.marketplace')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.heart),
            tooltip: t.t('nav.wishlist'),
            onPressed: () async {
              await Navigator.pushNamed(context, '/marketplace/wishlist');
              if (mounted) await _refreshStates();
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.libraryBig),
            tooltip: t.t('library.title'),
            onPressed: () =>
                Navigator.pushNamed(context, '/marketplace/library'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DbSpace.x4,
              DbSpace.x3,
              DbSpace.x4,
              DbSpace.x2,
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
                            itemBuilder: (_, i) {
                              final book = _books[i];
                              final id = book['id'].toString();
                              final owned = _ownedIds.contains(id);
                              final free = MarketplaceApi.isFree(book);
                              return BookCard(
                                book: book,
                                lang: lang,
                                freeLabel: t.t('marketplace.free'),
                                onTap: () => _openBookDetails(id),
                                onFavorite: () => _toggleFavorite(id),
                                isFavorite: _favorites.contains(id),
                                favoriteBusy: _favoriteBusy.contains(id),
                                onAction: () => _onBookAction(book),
                                actionBusy: _bookBusy.contains(id),
                                actionLabel: owned
                                    ? t.t('marketplace.read')
                                    : (free || isPro)
                                        ? (lang == 'ar'
                                            ? 'أضف إلى مكتبتي'
                                            : 'Add to library')
                                        : (lang == 'ar'
                                            ? 'اشترك في برو'
                                            : 'Go Pro'),
                              );
                            },
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
