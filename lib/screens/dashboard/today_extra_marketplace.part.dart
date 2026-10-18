part of 'today_tab.dart';

class TodayMarketplaceBookTile extends StatelessWidget {
  const TodayMarketplaceBookTile({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
  });

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;

  static double shelfHeightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return 210 + 83 * scale;
  }

  static double? _rating(Object? value) {
    final raw = value?.toString();
    if (raw == null) return null;
    final rating = double.tryParse(raw);
    if (rating == null || rating <= 0) return null;
    return rating.clamp(0.0, 5.0);
  }

  static int? _count(Object? value) => int.tryParse(value?.toString() ?? '');

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final ar = lang == 'ar' || lang == 'ku';
    final title = MarketplaceApi.localized(book, 'title', lang).trim();
    final cover = MarketplaceApi.absoluteUrl(book['cover_url']?.toString());
    final reviews = _count(book['rating_count']) ?? 0;
    final rating = _rating(book['rating_avg']);
    final hasReviews = reviews > 0 && rating != null;
    final lessons = _count(book['total_lessons']);
    final featured = book['is_featured'] == true ||
        book['is_featured'] == 1 ||
        book['is_featured'] == '1';
    final isFree = MarketplaceApi.isFree(book);
    final price =
        isFree ? (ar ? 'مجاني' : 'Free') : MarketplaceApi.priceLabel(book);
    final localizedTitleDirection = RegExp(r'[؀-ۿ]').hasMatch(title)
        ? TextDirection.rtl
        : TextDirection.ltr;

    Widget bookCover() => ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: cover.isEmpty
              ? Center(
                  child:
                      Icon(LucideIcons.bookOpen, size: 42, color: c.textFaint))
              : Image.network(
                  cover,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(LucideIcons.bookOpen,
                        size: 42, color: c.textFaint),
                  ),
                ),
        );

    return SizedBox(
      width: TodayLibraryBookTile.tileWidth,
      child: Semantics(
        button: true,
        label: title,
        child: DayPressable(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: TodayLibraryBookTile.tileWidth,
                height: TodayLibraryBookTile.coverHeight,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    bookCover(),
                    if (featured)
                      PositionedDirectional(
                        top: 7,
                        start: 7,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.surface.withValues(alpha: .95),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 4),
                            child: Text(
                              ar ? 'مميز' : context.t('home.featured'),
                              style: DbType.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: c.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38 * textScale,
                child: Text(
                  title,
                  textDirection: localizedTitleDirection,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.24,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 19 * textScale,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 5; i++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 1),
                        child: Icon(
                          LucideIcons.star,
                          size: 12,
                          color: hasReviews && i < rating.round()
                              ? c.warning
                              : c.textFaint,
                        ),
                      ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        hasReviews
                            ? '${rating.toStringAsFixed(1)} ($reviews)'
                            : (ar ? 'جديد' : 'New'),
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(
                          fontSize: 10,
                          color: c.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 19 * textScale,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(
                          color: isFree ? c.success : c.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (lessons != null && lessons > 0) ...[
                      const SizedBox(width: 6),
                      Icon(LucideIcons.bookOpen, size: 11, color: c.textMuted),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          ar ? '$lessons درس' : context.t('admin.studio.lessonsCount', {'n': (lessons).toString()}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.caption.copyWith(
                            fontSize: 10,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Continue reading ─────────────────────────────────────────────────────
// The book read last (a library book or one the learner uploaded) with a button to carry on. The × hides it
// until the book is read again; the hidden time is compared with the last-read time, so nothing is lost.
