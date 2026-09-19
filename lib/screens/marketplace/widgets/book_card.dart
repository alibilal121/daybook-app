import 'package:flutter/material.dart';
import '../marketplace_api.dart';
import '../../../theme/app_theme.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
    this.freeLabel = 'Free',
  });

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;
  final String freeLabel;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final title = MarketplaceApi.localized(book, 'title', lang);
    final cover = MarketplaceApi.absoluteUrl(
        (book['cover_url'] ?? book['cover'] ?? book['image']) as String?);
    final isFree = MarketplaceApi.isFree(book);
    final price = MarketplaceApi.priceLabel(book);
    final creator = (book['creator_name'] ?? '').toString();
    final rating = book['rating_avg']?.toString() ?? '';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: cover.isEmpty
                    ? Container(
                        color: p.paper,
                        child: const Center(
                            child: Icon(Icons.menu_book, size: 40)),
                      )
                    : Image.network(
                        cover,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: p.paper,
                          child: const Center(
                              child: Icon(Icons.menu_book, size: 40)),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  if (creator.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      creator,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.slate),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (rating.isNotEmpty) ...[
                        const Icon(Icons.star,
                            size: 13, color: Color(0xFFC68014)),
                        const SizedBox(width: 3),
                        Text(rating,
                            style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700)),
                        const Spacer(),
                      ] else
                        const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isFree
                              ? AppColors.green.withValues(alpha: 0.12)
                              : AppColors.amber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isFree ? freeLabel : price,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isFree
                                ? AppColors.green
                                : AppColors.amber,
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
      ),
    );
  }
}
