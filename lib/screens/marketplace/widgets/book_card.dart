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
  });

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;
  final String freeLabel;

  /// When set, shows a small remove button over the cover (e.g. for
  /// "remove from wishlist"). Hidden when null.
  final VoidCallback? onRemove;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(DbRadius.xl - 1)),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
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
              if (onRemove != null)
                Positioned(
                  top: DbSpace.x1,
                  right: DbSpace.x1,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(LucideIcons.heart,
                            size: 16, color: Colors.white),
                      ),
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
                    style: DbType.caption.copyWith(color: c.textMuted, fontSize: 11.5),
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
        ],
      ),
    );
  }
}
