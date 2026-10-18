part of 'day_skeletons.dart';

class SchoolSkeleton extends StatelessWidget {
  const SchoolSkeleton({super.key, this.subjects = 6});
  final int subjects;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Solid white bars for the primary CTA card (bones on the teal card
    // would be invisible, so we draw them by hand).
    Widget bar(double factor, double height, double alpha) =>
        FractionallySizedBox(
          widthFactor: factor,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );

    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          // "Grade 12" heading (right-aligned in RTL).
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DayBone(width: 130, height: 26, radius: 8),
            ),
          ),
          const SizedBox(height: 8),

          // Mock-exams CTA — solid primary card.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(0.55, 15, 0.45),
                      const SizedBox(height: 8),
                      bar(0.80, 10, 0.30),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Downloads card.
          const DaySurface(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                DayBone(width: 44, height: 44, radius: 12),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(factor: 0.40, height: 14),
                      SizedBox(height: 6),
                      _Line(factor: 0.70, height: 10),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                DayBone(width: 18, height: 18, radius: 5),
              ],
            ),
          ),

          // Subjects header — "Subjects" on one side, "My mastery" on other.
          const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(4, 24, 4, 12),
            child: Row(
              children: [
                DayBone(width: 90, height: 16, radius: 8),
                Spacer(),
                DayBone(width: 80, height: 14, radius: 7),
              ],
            ),
          ),

          // 6 subject cards — 44 color tile, name + lessons, chevron.
          for (var i = 0; i < subjects; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const DaySurface(
              padding: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    DayBone(width: 44, height: 44, radius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Line(factor: 0.55, height: 14),
                          SizedBox(height: 8),
                          _Line(factor: 0.30, height: 10),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    DayBone(width: 18, height: 18, radius: 5),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Course detail (lesson path) — review card, description, green unit
// banner, then the winding star-bubble path below.
// ═══════════════════════════════════════════════════════════════════════════
