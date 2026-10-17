import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../marketplace_api.dart';
import '../../../widgets/db/db.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
    this.freeLabel = 'Free',
    this.onRemove,
    this.onFavorite,
    this.isFavorite = false,
    this.favoriteBusy = false,
    this.onAction,
    this.actionLabel,
    this.actionBusy = false,
  });

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;
  final String freeLabel;

  /// When set, shows a small remove button over the cover (e.g. for
  /// "remove from wishlist"). Hidden when null.
  final VoidCallback? onRemove;
  final VoidCallback? onFavorite;
  final bool isFavorite;
  final bool favoriteBusy;
  final VoidCallback? onAction;
  final String? actionLabel;
  final bool actionBusy;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = MarketplaceApi.localized(book, 'title', lang);
    final cover = MarketplaceApi.absoluteUrl(
        (book['cover_url'] ?? book['cover'] ?? book['image']) as String?);
    final isFree = MarketplaceApi.isFree(book);
    final price = MarketplaceApi.priceLabel(book);
    final creator = (book['creator_name'] ?? '').toString();
    final rating = book['rating_avg']?.toString() ?? '';

    return DbCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(builder: (context, constraints) {
        final coverHeight = constraints.hasBoundedHeight
            ? (constraints.maxHeight -
                    (onAction == null ? 130 : 168) *
                        MediaQuery.textScalerOf(context).scale(1))
                .clamp(0.0, constraints.maxWidth * 4 / 3)
            : constraints.maxWidth * 4 / 3;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(DbRadius.xl - 1)),
                  child: SizedBox(
                    height: coverHeight,
                    width: constraints.maxWidth,
                    child: cover.isEmpty
                        ? Container(
                            color: c.surfaceAlt,
                            child: Center(
                                child: Icon(LucideIcons.bookOpen,
                                    size: 40, color: c.textFaint)),
                          )
                        : Image.network(
                            cover,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: c.surfaceAlt,
                              child: Center(
                                  child: Icon(LucideIcons.bookOpen,
                                      size: 40, color: c.textFaint)),
                            ),
                          ),
                  ),
                ),
                if (onRemove != null || onFavorite != null)
                  PositionedDirectional(
                    top: DbSpace.x1,
                    end: DbSpace.x1,
                    child: Material(
                      color: Colors.white.withValues(alpha: .96),
                      elevation: 1,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: onRemove != null
                            ? (lang == 'ar'
                                ? 'إزالة من المفضلة'
                                : 'Remove from favorites')
                            : isFavorite
                                ? (lang == 'ar'
                                    ? 'إزالة من المفضلة'
                                    : 'Remove from favorites')
                                : (lang == 'ar'
                                    ? 'أضف إلى المفضلة'
                                    : 'Add to favorites'),
                        icon: favoriteBusy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(LucideIcons.heart,
                                size: 20,
                                color: isFavorite ? c.danger : c.textMuted),
                        onPressed:
                            favoriteBusy ? null : (onRemove ?? onFavorite),
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints(minWidth: 40, minHeight: 40),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(DbSpace.x2 + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.title.copyWith(color: c.text, fontSize: 14),
                  ),
                  if (creator.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      creator,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.caption
                          .copyWith(color: c.textMuted, fontSize: 11.5),
                    ),
                  ],
                  const SizedBox(height: DbSpace.x2),
                  Row(
                    children: [
                      if (rating.isNotEmpty) ...[
                        Icon(LucideIcons.star, size: 13, color: c.warning),
                        const SizedBox(width: 3),
                        Text(rating,
                            style: DbType.caption.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5)),
                      ],
                      // Takes the rest of the row and scales the tag down when the
                      // card is narrow (was overflowing by a few pixels at 120px).
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: DbPill(
                              label: isFree ? freeLabel : price,
                              color: isFree ? c.success : c.warning,
                              filled: false,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onAction != null) ...[
              const Spacer(),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(9, 0, 9, 9),
                child: SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: FilledButton(
                    onPressed: actionBusy ? null : onAction,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                    child: actionBusy
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(actionLabel ?? (isFree ? 'Add' : 'Buy'),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}
