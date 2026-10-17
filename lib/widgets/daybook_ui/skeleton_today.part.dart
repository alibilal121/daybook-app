part of 'day_skeletons.dart';

class TodaySkeleton extends StatelessWidget {
  const TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySkeletonPage(
      maxWidth: 760,
      gap: 18,
      sections: [
        // Greeting + stat pills
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DayBone(width: 150, height: 12),
              SizedBox(height: 8),
              DayBone(width: 230, height: 28, radius: 8),
              SizedBox(height: 14),
              Row(
                children: [
                  DayBone(width: 64, height: 34, radius: 17),
                  SizedBox(width: 8),
                  DayBone(width: 64, height: 34, radius: 17),
                  SizedBox(width: 8),
                  DayBone(width: 78, height: 34, radius: 17),
                ],
              ),
            ],
          ),
        ),

        // Up next hero
        const DayBone(height: 150, radius: 26),

        // Today: goal ring + quests
        _titled(
          70,
          DaySurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const DayBone(height: 78, circle: true),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _Line(factor: 0.5, height: 15),
                            const SizedBox(height: 8),
                            const _Line(factor: 0.7, height: 10),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                for (var i = 0; i < 5; i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  const Expanded(
                                      child: DayBone(height: 6, radius: 3)),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.border),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: Row(
                    children: [
                      DayBone(width: 100, height: 14),
                      Spacer(),
                      DayBone(width: 52, height: 12),
                    ],
                  ),
                ),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        const DayBone(width: 36, height: 36, radius: 11),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _Line(
                                        factor: const [0.6, 0.72, 0.5][i],
                                        height: 13),
                                  ),
                                  const SizedBox(width: 8),
                                  const DayBone(width: 28, height: 10),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const DayBone(height: 5, radius: 3),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // Due for review
        _titled(
          120,
          const DaySkeletonList(
              rows: 2, leadSize: 34, lines: 1, trailing: 28, indent: 62),
        ),

        // Your day
        _titled(
          90,
          const DaySurface(
            padding: EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: DayBone(height: 104, radius: 16)),
                SizedBox(width: 8),
                Expanded(child: DayBone(height: 104, radius: 16)),
                SizedBox(width: 8),
                Expanded(child: DayBone(height: 104, radius: 16)),
              ],
            ),
          ),
        ),

        // League
        _titled(
          70,
          const DaySurface(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                DayBone(height: 52, circle: true),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(factor: 0.5, height: 15),
                      SizedBox(height: 8),
                      _Line(factor: 0.7, height: 10),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    DayBone(width: 38, height: 20),
                    SizedBox(height: 6),
                    DayBone(width: 64, height: 10),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Try today + 4 shortcuts
        _titled(
          80,
          DaySurface(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      DayBone(width: 48, height: 48, radius: 14.4),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Line(factor: 0.3, height: 10),
                            SizedBox(height: 6),
                            _Line(factor: 0.5, height: 14),
                            SizedBox(height: 6),
                            _Line(factor: 0.75, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        const Expanded(
                          child: SizedBox(
                            height: 84,
                            child: Column(
                              children: [
                                DayBone(width: 52, height: 52, radius: 15.6),
                                SizedBox(height: 9),
                                DayBone(width: 46, height: 10),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Friends' activity
        _titled(
          130,
          const DaySkeletonList(
              rows: 3, leadSize: 40, lines: 2, trailing: 24, indent: 68),
        ),
      ],
    );
  }
}

/// Your profile — cover, avatar, name, summary, stats, streak, menu.
