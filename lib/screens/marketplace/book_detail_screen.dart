import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../providers/pro_provider.dart';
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
  bool _actionBusy = false;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProProvider>().load();
    });
  }

  Future<void> _load() async {
    try {
      final book = await _api.getBook(widget.bookId);
      var owned = book['owned'] == true;
      var wishlisted = book['wishlisted'] == true;
      try {
        final purchases = await _api.myPurchases();
        owned =
            owned || purchases.any((p) => p['id']?.toString() == widget.bookId);
      } catch (e) {
        debugPrint('[marketplace] ownership lookup failed: $e');
      }
      try {
        final favorites = await _api.wishlist();
        wishlisted = favorites.any((b) => b['id']?.toString() == widget.bookId);
      } catch (e) {
        debugPrint('[marketplace] wishlist lookup failed: $e');
      }
      if (!mounted) return;
      setState(() {
        _book = book;
        _owned = owned;
        _wishlisted = wishlisted;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[marketplace] book details failed: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bookAction() async {
    if (_actionBusy || _book == null) return;
    if (_owned) {
      Navigator.pushNamed(context, '/school/books',
          arguments: {'bookId': widget.bookId});
      return;
    }
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (!MarketplaceApi.isFree(_book!) && !context.read<ProProvider>().isPro) {
      await _openPro();
      return;
    }

    setState(() => _actionBusy = true);
    try {
      // One API for free acquisition and Pro's revocable library entitlement.
      // Never create a separate paid-book order.
      final result = await _api.checkoutBook(widget.bookId);
      if (!mounted) return;
      final method = result['method']?.toString();
      if (method == 'pro') {
        await _openPro();
        return;
      }
      if (!{'free', 'pro_library', 'owned'}.contains(method)) {
        throw StateError('Unexpected library entitlement response');
      }
      setState(() => _owned = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isAr
            ? 'تمت إضافة الكتاب إلى مكتبتك.'
            : context.t('ui.book_added_to_your_library')),
      ));
    } catch (error) {
      debugPrint('[marketplace] Add to Library failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isAr
              ? 'تعذّر إضافة الكتاب إلى المكتبة.'
              : context.t('ui.could_not_add_the_book_to_your_library')),
        ));
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _openPro() async {
    await Navigator.pushNamed(context, '/pro');
    if (!mounted) return;
    await context.read<ProProvider>().load();
    if (mounted) await _load();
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
        body: const Padding(
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbListSkeleton(rows: 6)),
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
    final cover =
        MarketplaceApi.absoluteUrl((b['cover_url'] ?? b['cover']) as String?);
    final isFree = MarketplaceApi.isFree(b);
    final isPro = context.watch<ProProvider>().isPro;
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
            tooltip: _wishlisted
                ? context.t('auto.remove_from_wishlist')
                : context.t('book.addToWishlist'),
            onPressed: _wishlistBusy ? null : _toggleWishlist,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: DbButton(
          label: _actionBusy
              ? (lang == 'ar' ? 'جارٍ التنفيذ…' : 'Please wait…')
              : _owned
                  ? t.t('marketplace.read')
                  : (isFree || isPro)
                      ? (lang == 'ar' ? 'أضف إلى مكتبتي' : 'Add to library')
                      : (lang == 'ar'
                          ? 'اشترك في برو للوصول إلى الكتاب'
                          : 'Go Pro to unlock this book'),
          size: DbButtonSize.lg,
          expand: true,
          onPressed: _actionBusy ? null : _bookAction,
        ),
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
                  style: DbType.body
                      .copyWith(color: c.info, fontWeight: FontWeight.w600)),
            ),
          ],
          const SizedBox(height: DbSpace.x3),
          Wrap(
            spacing: DbSpace.x2,
            runSpacing: DbSpace.x2,
            children: [
              if (gradeName.isNotEmpty) DbPill(label: gradeName, color: c.info),
              if (subjectName.isNotEmpty)
                DbPill(label: subjectName, color: c.success),
              if (rating.isNotEmpty)
                DbPill(label: '★ $rating ($ratingCount)', color: c.warning),
            ],
          ),
          const SizedBox(height: DbSpace.x5),
          if (desc.isNotEmpty)
            Text(desc,
                style: DbType.body
                    .copyWith(color: c.text, height: 1.6, fontSize: 14.5)),
          const SizedBox(height: DbSpace.x6),
          _statsRow(b, c, t),
          const SizedBox(height: DbSpace.x6),
        ],
      ),
    );
  }

  Widget _statsRow(Map<String, dynamic> b, DbColors c, dynamic t) {
    Widget cell(String label, String value) => Expanded(
          child: Column(
            children: [
              Text(value,
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 18)),
              const SizedBox(height: DbSpace.x1),
              Text(label, style: DbType.label.copyWith(color: c.textMuted)),
            ],
          ),
        );
    return DbCard(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      child: Row(
        children: [
          cell(
              t.t('marketplace.lessons'), (b['total_lessons'] ?? 0).toString()),
          Container(width: 1, height: 30, color: c.border),
          cell(t.t('marketplace.units'), (b['total_units'] ?? 0).toString()),
          Container(width: 1, height: 30, color: c.border),
          cell(t.t('marketplace.views'), (b['view_count'] ?? 0).toString()),
        ],
      ),
    );
  }
}
