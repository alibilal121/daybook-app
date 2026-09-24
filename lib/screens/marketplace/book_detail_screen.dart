import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../core/i18n/l10n.dart';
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
  bool _wishlisted = false;
  bool _wishlistBusy = false;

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
      // IDs coming back from the API may be numeric or string depending on
      // the endpoint, so normalize both sides before comparing.
      final owned = purchases
          .any((p) => p['id']?.toString() == widget.bookId);
      // Wishlist status is best-effort — don't fail the whole page load if
      // this particular call errors out.
      var wishlisted = false;
      try {
        final wl = await _api.wishlist();
        wishlisted = wl.any((p) => p['id']?.toString() == widget.bookId);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _book = b;
        _owned = owned;
        _wishlisted = wishlisted;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleWishlist() async {
    if (_wishlistBusy) return;
    setState(() => _wishlistBusy = true);
    final wasWishlisted = _wishlisted;
    final t = context.read<LocaleProvider>().strings;
    try {
      if (wasWishlisted) {
        await _api.removeFromWishlist(widget.bookId);
      } else {
        await _api.addToWishlist(widget.bookId);
      }
      if (!mounted) return;
      setState(() {
        _wishlisted = !wasWishlisted;
        _wishlistBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.t(wasWishlisted
              ? 'marketplace.removedFromWishlist'
              : 'marketplace.addedToWishlist')),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _wishlistBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.t('common.error'))),
      );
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
    if (_book == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('marketplace.book'))),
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
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: Icon(
              LucideIcons.heart,
              color: _wishlisted ? c.danger : null,
            ),
            tooltip: _wishlisted ? context.t('auto.remove_from_wishlist') : context.t('book.addToWishlist'),
            onPressed: _wishlistBusy ? null : _toggleWishlist,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(DbSpace.x4),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: DbRadius.rXl,
              child: SizedBox(
                width: 200,
                height: 260,
                child: cover.isEmpty
                    ? Container(
                        color: c.surfaceAlt,
                        child: Center(
                            child: Icon(LucideIcons.bookOpen,
                                size: 64, color: c.textFaint)),
                      )
                    : Image.network(cover, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: DbSpace.x5),
          Text(title, style: DbType.heading.copyWith(color: c.text)),
          if (creator.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x1 + 2),
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                '/marketplace/teacher',
                arguments: {'teacherId': b['creator_id'].toString()},
              ),
              child: Text(creator,
                  style: DbType.body.copyWith(
                      color: c.info, fontWeight: FontWeight.w600)),
            ),
          ],
          const SizedBox(height: DbSpace.x3),
          Wrap(
            spacing: DbSpace.x2,
            runSpacing: DbSpace.x2,
            children: [
              if (gradeName.isNotEmpty) DbPill(label: gradeName, color: c.info),
              if (subjectName.isNotEmpty) DbPill(label: subjectName, color: c.success),
              if (rating.isNotEmpty)
                DbPill(label: '★ $rating ($ratingCount)', color: c.warning),
            ],
          ),
          const SizedBox(height: DbSpace.x5),
          if (desc.isNotEmpty)
            Text(desc,
                style: DbType.body.copyWith(color: c.text, height: 1.6, fontSize: 14.5)),
          const SizedBox(height: DbSpace.x6),
          _statsRow(b, c, t),
          const SizedBox(height: DbSpace.x6),
          DbButton(
            label: _owned
                ? t.t('marketplace.read')
                : isFree
                    ? t.t('marketplace.startReading')
                    : '${t.t('marketplace.buy')} · $price',
            size: DbButtonSize.lg,
            expand: true,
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
          ),
        ],
      ),
    );
  }

  Widget _statsRow(Map<String, dynamic> b, DbColors c, dynamic t) {
    Widget cell(String label, String value) => Expanded(
          child: Column(
            children: [
              Text(value, style: DbType.titleLg.copyWith(color: c.text, fontSize: 18)),
              const SizedBox(height: DbSpace.x1),
              Text(label, style: DbType.label.copyWith(color: c.textMuted)),
            ],
          ),
        );
    return DbCard(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      child: Row(
        children: [
          cell(t.t('marketplace.lessons'),
              (b['total_lessons'] ?? 0).toString()),
          Container(width: 1, height: 30, color: c.border),
          cell(t.t('marketplace.units'), (b['total_units'] ?? 0).toString()),
          Container(width: 1, height: 30, color: c.border),
          cell(t.t('marketplace.views'), (b['view_count'] ?? 0).toString()),
        ],
      ),
    );
  }
}
