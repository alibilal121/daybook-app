import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';
import 'widgets/book_card.dart';

/// A shelf of marketplace books to explore: featured books first, then the newest.
/// Books the learner already owns are left out. Tapping opens the book page;
/// "Browse all" opens the marketplace. Hidden if nothing can be loaded.
class DiscoverBooksShelf extends StatefulWidget {
  const DiscoverBooksShelf({super.key, this.ownedIds = const {}, this.showTitle = true, this.limit = 10});
  final Set<String> ownedIds;
  final bool showTitle;
  final int limit;

  @override
  State<DiscoverBooksShelf> createState() => _DiscoverBooksShelfState();
}

class _DiscoverBooksShelfState extends State<DiscoverBooksShelf> {
  List<Map<String, dynamic>> _books = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final api = MarketplaceApi(context.read<ApiClient>());
    try {
      var r = await api.listBooks(limit: widget.limit + 6, featuredOnly: true);
      var books = (r['books'] as List).cast<Map<String, dynamic>>();
      if (books.length < widget.limit) {
        r = await api.listBooks(limit: widget.limit + 6);
        final more = (r['books'] as List).cast<Map<String, dynamic>>();
        final seen = {for (final b in books) '${b['id']}'};
        books = [...books, ...more.where((b) => !seen.contains('${b['id']}'))];
      }
      if (!mounted) return;
      setState(() {
        _books = books.where((b) => !widget.ownedIds.contains('${b['id']}')).take(widget.limit).toList();
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _books.isEmpty) return const SizedBox.shrink();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final freeLabel = context.read<LocaleProvider>().strings.t('marketplace.free');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showTitle)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(ar ? 'اكتشف كتبًا جديدة' : 'Discover books',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/marketplace'),
                  child: Text(ar ? 'تصفّح الكل' : 'Browse all'),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 284,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _books.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 120,
              child: BookCard(
                book: _books[i],
                lang: lang,
                freeLabel: freeLabel,
                onTap: () => Navigator.pushNamed(context, '/marketplace/book',
                    arguments: {'bookId': _books[i]['id'].toString()}),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
