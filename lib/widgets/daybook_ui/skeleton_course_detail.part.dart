part of 'day_skeletons.dart';

class CourseDetailSkeleton extends StatelessWidget {
  const CourseDetailSkeleton({super.key, this.units = 1, this.bubbles = 4});
  final int units;
  final int bubbles;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 24, bottom: bottom + 32),
        children: [
          // Word-review card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: DaySurface(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const DayBone(width: 40, height: 40, circle: true),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Line(factor: 0.55, height: 14),
                        SizedBox(height: 8),
                        _Line(factor: 0.30, height: 10),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const DayBone(width: 32, height: 22, radius: 11),
                ],
              ),
            ),
          ),
          // Course description
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: 0.90, height: 12),
                SizedBox(height: 8),
                _Line(factor: 0.55, height: 12),
              ],
            ),
          ),
          // Unit sections
          for (var u = 0; u < units; u++) ...[
            if (u > 0) const SizedBox(height: 32),
            const _CourseUnitBannerSkeleton(),
            const SizedBox(height: 28),
            for (var i = 0; i < bubbles; i++) ...[
              if (i > 0) const SizedBox(height: 22),
              _CoursePathBubbleSkeleton(isFirst: i == 0),
            ],
          ],
        ],
      ),
    );
  }
}

class _CourseUnitBannerSkeleton extends StatelessWidget {
  const _CourseUnitBannerSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    // Tinted banner with the same footprint as CourseUnitSection's header.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.primary.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DayBone(width: 34, height: 12, radius: 6),
                Spacer(),
                DayBone(width: 54, height: 12, radius: 6),
              ],
            ),
            SizedBox(height: 20),
            Center(child: DayBone(width: 220, height: 22, radius: 8)),
            SizedBox(height: 14),
            Center(child: _Line(factor: 0.85, height: 11)),
            SizedBox(height: 8),
            Center(child: _Line(factor: 0.65, height: 11)),
          ],
        ),
      ),
    );
  }
}

class _CoursePathBubbleSkeleton extends StatelessWidget {
  const _CoursePathBubbleSkeleton({this.isFirst = false});
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final size = isFirst ? 88.0 : 68.0;
    return Column(
      children: [
        if (isFirst) ...[
          // START pill
          const DayBone(width: 62, height: 24, radius: 12),
          const SizedBox(height: 6),
        ],
        // Lesson bubble
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isFirst ? c.primary.withValues(alpha: 0.55) : c.surfaceAlt,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 12),
        const DayBone(width: 130, height: 12, radius: 6),
        const SizedBox(height: 6),
        DayBone(width: isFirst ? 46 : 60, height: 10, radius: 5),
      ],
    );
  }
}
