part of 'day_skeletons.dart';

class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const DaySkeletonPage(
      header: _CoverSkeleton(coverHeight: 220),
      sections: [
        Column(
          children: [
            SizedBox(height: 10),
            DayBone(width: 160, height: 24, radius: 8),
            SizedBox(height: 8),
            DayBone(width: 190, height: 13),
            SizedBox(height: 18),
            _SummarySkeleton(cells: 3, footer: true),
          ],
        ),
        _StatsTitled(),
        _StreakTitled(),
        _MenuTitled(rows: 2),
        _MenuTitled(rows: 3),
      ],
    );
  }
}

class _StatsTitled extends StatelessWidget {
  const _StatsTitled({this.count = 9});
  final int count;
  @override
  Widget build(BuildContext context) =>
      _titled(90, DaySkeletonGrid(count: count));
}

class _StreakTitled extends StatelessWidget {
  const _StreakTitled({this.twoMinis = true});
  final bool twoMinis;
  @override
  Widget build(BuildContext context) =>
      _titled(120, _StreakSkeleton(twoMinis: twoMinis));
}

class _MenuTitled extends StatelessWidget {
  const _MenuTitled({required this.rows});
  final int rows;
  @override
  Widget build(BuildContext context) => _titled(
        80,
        DaySkeletonList(rows: rows, leadSize: 34, lines: 2, indent: 62),
      );
}

/// Someone else's profile — cover, avatar, name, actions, summary, streak,
/// stats.
class UserProfileSkeleton extends StatelessWidget {
  const UserProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const DaySkeletonPage(
      header: _CoverSkeleton(coverHeight: 170),
      sections: [
        Column(
          children: [
            SizedBox(height: 10),
            DayBone(width: 150, height: 24, radius: 8),
            SizedBox(height: 8),
            DayBone(width: 120, height: 13),
          ],
        ),
        Row(
          children: [
            Expanded(child: DayBone(height: 48, radius: 16)),
            SizedBox(width: 10),
            Expanded(child: DayBone(height: 48, radius: 16)),
          ],
        ),
        _SummarySkeleton(cells: 4),
        _StreakTitled(twoMinis: false),
        _StatsTitled(count: 3),
      ],
    );
  }
}

/// Notifications — filter chips, then day groups of rows.
