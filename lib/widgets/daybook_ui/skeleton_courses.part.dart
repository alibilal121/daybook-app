part of 'day_skeletons.dart';

class CoursesSkeleton extends StatelessWidget {
  const CoursesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return DayShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        // Used inside a scroll view (CoursesScreen), so it must size to its content.
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DaySurface(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        for (var i = 0; i < 4; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          const Expanded(
                            child: Row(
                              children: [
                                DayBone(width: 28, height: 28, radius: 8),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      DayBone(width: 40, height: 12, radius: 6),
                                      SizedBox(height: 6),
                                      DayBone(height: 6, radius: 3),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      DayBone(width: 96, height: 32, radius: 16),
                      SizedBox(width: 8),
                      DayBone(width: 110, height: 32, radius: 16),
                    ],
                  ),
                  const SizedBox(height: 20),
                  DaySurface(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const DayBone(height: 72, circle: true),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Line(factor: 0.4, height: 14),
                              const SizedBox(height: 8),
                              const _Line(factor: 0.7, height: 10),
                              const SizedBox(height: 12),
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
                  const SizedBox(height: 22),
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 4, bottom: 10),
                    child: DayBone(width: 90, height: 16, radius: 8),
                  ),
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    const _CourseCardSkeleton(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCardSkeleton extends StatelessWidget {
  const _CourseCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return DaySurface(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const DayBone(width: 52, height: 52, radius: 12),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(factor: 0.5, height: 15),
                SizedBox(height: 8),
                Row(
                  children: [
                    DayBone(width: 46, height: 12, radius: 6),
                    SizedBox(width: 8),
                    DayBone(width: 34, height: 14, radius: 7),
                  ],
                ),
                SizedBox(height: 10),
                _Line(factor: 0.85, height: 10),
                SizedBox(height: 6),
                _Line(factor: 0.6, height: 10),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Row(
                children: [
                  DayBone(width: 22, height: 22, radius: 6),
                  SizedBox(width: 6),
                  DayBone(width: 22, height: 22, radius: 6),
                ],
              ),
              SizedBox(height: 10),
              DayBone(width: 18, height: 18, radius: 5),
            ],
          ),
        ],
      ),
    );
  }
}

/// School tab — grade heading, mock-exam CTA, downloads card, review-due
/// card, then the subjects list.
