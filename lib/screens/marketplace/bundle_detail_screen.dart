import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';
import 'widgets/book_card.dart';

class BundleDetailScreen extends StatefulWidget {
  const BundleDetailScreen({super.key, required this.bundleId});
  final String bundleId;

  @override
  State<BundleDetailScreen> createState() => _BundleDetailScreenState();
}

class _BundleDetailScreenState extends State<BundleDetailScreen> {
  late final MarketplaceApi _api;
  Map<String, dynamic>? _bundle;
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
      final b = await _api.getBundle(widget.bundleId);
      final books = ((b['books'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() { _bundle = b; _books = books; _loading = false; });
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

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }
    if (_bundle == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('marketplace.bundle'))),
        body: DbEmptyState(
          icon: LucideIcons.alertCircle,
          title: t.t('common.error'),
          actionLabel: t.t('common.retry'),
          onAction: () {
            setState(() => _loading = true);
            _load();
          },
        ),
      );
    }

    final b = _bundle!;
    final name = MarketplaceApi.localized(b, 'title', lang);
    final desc = MarketplaceApi.localized(b, 'description', lang);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.all(DbSpace.x4),
        children: [
          if (desc.isNotEmpty)
            Text(desc, style: DbType.body.copyWith(color: c.text, height: 1.5, fontSize: 14.5)),
          const SizedBox(height: DbSpace.x6),
          if (_books.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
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
        ],
      ),
    );
  }
}
