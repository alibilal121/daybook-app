part of 'today_tab.dart';

class TodayLibraryBookTile extends StatelessWidget {
  const TodayLibraryBookTile({
    super.key,
    required this.book,
    required this.lang,
    required this.onTap,
  });

  static const double tileWidth = 146;
  static const double coverHeight = 184;
  static double shelfHeightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return 199 + 42 * scale;
  }

  final Map<String, dynamic> book;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final title = MarketplaceApi.localized(book, 'title', lang).trim();
    final rawCover = book['cover_url'] ?? book['cover'] ?? book['image'];
    final cover = MarketplaceApi.absoluteUrl(rawCover?.toString());

    Widget placeholder() => Center(
          child: Icon(LucideIcons.bookOpen, size: 40, color: c.textFaint),
        );

    return SizedBox(
      width: tileWidth,
      child: Semantics(
        button: true,
        label: title,
        child: DayPressable(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: tileWidth,
                height: coverHeight,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: cover.isEmpty
                      ? placeholder()
                      : Image.network(
                          cover,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, __, ___) => placeholder(),
                        ),
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 38 * textScale,
                child: Text(
                  title,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Uses the SAME Broomrider painter as the real Adventure world. This is
/// character art rather than a decorative 3D icon or an unrelated stock image.
class AdventureExploreCharacter extends StatelessWidget {
  const AdventureExploreCharacter({super.key, required this.rider});
  final RiderVariant rider;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _ExploreRiderPainter(rider),
          size: Size.infinite,
        ),
      );
}

class _ExploreRiderPainter extends CustomPainter {
  const _ExploreRiderPainter(this.rider);
  final RiderVariant rider;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 105;
    canvas.save();
    canvas.translate(size.width / 2, size.height * .88);
    canvas.scale(scale);
    drawBroomrider(canvas, 0, 0, 0, 0, .35, variant: rider);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExploreRiderPainter old) => old.rider != rider;
}

/// Primary Adventure entry, the same proportions as the discovery books.
class AdventureExploreTile extends StatelessWidget {
  const AdventureExploreTile({
    super.key,
    required this.passed,
    required this.total,
    required this.rider,
    required this.onTap,
  });
  final int passed;
  final int total;
  final RiderVariant rider;
  final VoidCallback onTap;

  static const _skyTop = Color(0xFF8FB8D8);
  static const _skyBottom = Color(0xFFF5E9CE);
  static const _gold = Color(0xFFB8862F);
  static const _ink = Color(0xFF241A0E);

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final ratio = total == 0 ? 0.0 : (passed / total).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label: ar ? 'المغامرة' : context.t('nav.adventure'),
      child: DayPressable(
        onTap: onTap,
        child: Container(
          width: TodayLibraryBookTile.tileWidth,
          height: TodayMarketplaceBookTile.shelfHeightFor(context),
          padding: const EdgeInsets.all(12),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withValues(alpha: .35)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_skyTop, _skyBottom],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: AdventureExploreCharacter(rider: rider),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ar ? 'المغامرة' : context.t('nav.adventure'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                total == 0
                    ? (ar ? 'ابدأ رحلتك' : 'Explore your world')
                    : ar
                        ? 'اجتزت $passed من $total بوابة'
                        : context.t('today.gatesPassed', {'n': (passed).toString(), 'total': (total).toString()}),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DbType.caption.copyWith(
                  color: _ink.withValues(alpha: .7),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 8),
              DayProgressBar(
                value: ratio,
                height: 4,
                track: _gold.withValues(alpha: .2),
                fill: _gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marketplace recommendation: full book cover, honest review stars,
/// featured status, price and the lesson count supplied by the real API.
