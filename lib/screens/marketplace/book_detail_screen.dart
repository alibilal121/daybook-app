import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
import 'marketplace_api.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late final MarketplaceApi _api;
  Map<String, dynamic>? _book;
  bool _loading = true;
  bool _owned = false;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    try {
      final b = await _api.getBook(widget.bookId);
      final purchases = await _api.myPurchases();
      final owned = purchases.any((p) => p['id'] == widget.bookId);
      if (!mounted) return;
      setState(() {
        _book = b;
        _owned = owned;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleWishlist() async {
    try {
      await _api.addToWishlist(widget.bookId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LocaleProvider>().strings
            .t('marketplace.addedToWishlist'))),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final p = AppPalette.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }
    if (_book == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('marketplace.book'))),
        body: Center(child: Text(t.t('common.error'))),
      );
    }

    final b = _book!;
    final title = MarketplaceApi.localized(b, 'title', lang);
    final desc = MarketplaceApi.localized(b, 'description', lang);
    final cover = MarketplaceApi.absoluteUrl(
        (b['cover_url'] ?? b['cover']) as String?);
    final isFree = MarketplaceApi.isFree(b);
    final price = MarketplaceApi.priceLabel(b);
    final creator = (b['creator_name'] ?? '').toString();
    final rating = b['rating_avg']?.toString() ?? '';
    final ratingCount = b['rating_count'] ?? 0;
    final gradeName = MarketplaceApi.localized(b, 'grade_name', lang);
    final subjectName = MarketplaceApi.localized(b, 'subject_name', lang);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: _toggleWishlist,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 200,
                height: 260,
                child: cover.isEmpty
                    ? Container(
                        color: p.surface,
                        child: const Center(
                            child: Icon(Icons.menu_book, size: 64)),
                      )
                    : Image.network(cover, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, fontSize: 22)),
          if (creator.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                '/marketplace/teacher',
                arguments: {'teacherId': b['creator_id'].toString()},
              ),
              child: Text(creator,
                  style: TextStyle(
                      color: AppColors.sky,
                      fontWeight: FontWeight.w600)),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (gradeName.isNotEmpty) _chip(gradeName, AppColors.sky),
              if (subjectName.isNotEmpty) _chip(subjectName, AppColors.green),
              if (rating.isNotEmpty)
                _chip('★ $rating ($ratingCount)', AppColors.amber),
            ],
          ),
          const SizedBox(height: 20),
          if (desc.isNotEmpty)
            Text(desc,
                style: TextStyle(height: 1.6, color: p.ink, fontSize: 14.5)),
          const SizedBox(height: 24),
          _statsRow(b, p, t),
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                if (_owned || isFree) {
                  Navigator.pushNamed(context, '/school/books',
                      arguments: {'bookId': widget.bookId});
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.t('marketplace.checkoutComing'))),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _owned
                    ? t.t('marketplace.read')
                    : isFree
                        ? t.t('marketplace.startReading')
                        : t.t('marketplace.buy') + ' · $price',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color)),
      );

  Widget _statsRow(Map<String, dynamic> b, AppPalette p, dynamic t) {
    Widget cell(String label, String value) => Expanded(
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 11, color: p.slate)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          cell(t.t('marketplace.lessons'),
              (b['total_lessons'] ?? 0).toString()),
          Container(width: 1, height: 30, color: p.line),
          cell(t.t('marketplace.units'), (b['total_units'] ?? 0).toString()),
          Container(width: 1, height: 30, color: p.line),
          cell(t.t('marketplace.views'), (b['view_count'] ?? 0).toString()),
        ],
      ),
    );
  }
}
