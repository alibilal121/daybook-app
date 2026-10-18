part of 'day_skeletons.dart';

class NotificationsSkeleton extends StatelessWidget {
  const NotificationsSkeleton({super.key});

  Widget _row(int i) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DayBone(height: 44, circle: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Line(
                            factor: const [0.7, 0.55, 0.8, 0.6][i % 4],
                            height: 14),
                      ),
                      const SizedBox(width: 8),
                      const DayBone(width: 34, height: 10),
                    ],
                  ),
                  const SizedBox(height: 9),
                  _Line(factor: const [0.9, 0.8, 0.95, 0.7][i % 4], height: 10),
                  const SizedBox(height: 6),
                  _Line(
                      factor: const [0.55, 0.4, 0.6, 0.35][i % 4], height: 10),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _group(BuildContext context, int rows) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.fromSTEB(6, 18, 6, 10),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: DayBone(width: 70, height: 14),
          ),
        ),
        DaySurface(
          child: Column(
            children: [
              for (var i = 0; i < rows; i++) ...[
                if (i > 0) Divider(height: 1, color: c.border, indent: 70),
                _row(i),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottom + 32),
        children: [
          const SizedBox(
            height: 40,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: NeverScrollableScrollPhysics(),
              child: Row(
              children: [
                DayBone(width: 52, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 92, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 84, height: 36, radius: 18),
                SizedBox(width: 8),
                DayBone(width: 70, height: 36, radius: 18),
              ],
            )),
          ),
          _group(context, 4),
          _group(context, 2),
        ],
      ),
    );
  }
}

/// One search results section (header + rows) while people / messages load.
class SearchSectionSkeleton extends StatelessWidget {
  const SearchSectionSkeleton({super.key, this.rows = 3, this.lines = 1});
  final int rows;
  final int lines;

  @override
  Widget build(BuildContext context) {
    return DayShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(6, 14, 0, 6),
            child: SizedBox(
              height: 30,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DayBone(width: 80, height: 14),
              ),
            ),
          ),
          DaySkeletonList(
            rows: rows,
            leadSize: 40,
            circle: true,
            lines: lines,
            indent: 66,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Learning tab (CoursesScreen) and School tab (SchoolHomeScreen)
// ═══════════════════════════════════════════════════════════════════════════

/// Learning tab — gamification strip, quick-action buttons, daily goal ring,
/// then a list of course cards (52px icon, title, language/level, desc).
