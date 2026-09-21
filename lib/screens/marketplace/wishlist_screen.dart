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

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});
  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final MarketplaceApi _api;
  List<Map<String, dynamic>> _books = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    try {
      final b = await _api.wishlist();
      if (!mounted) return;
      setState(() { _books = b; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(t.t('marketplace.wishlist'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6))
            : _books.isEmpty
                ? DbEmptyState(
                    key: const ValueKey('empty'),
                    icon: LucideIcons.heart,
                    title: t.t('marketplace.wishlistEmpty'),
                  )
                : GridView.builder(
                    key: const ValueKey('loaded'),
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
    );
  }
}
