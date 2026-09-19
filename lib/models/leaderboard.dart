class LeaderboardEntry {
  LeaderboardEntry({
    required this.rank,
    required this.username,
    required this.totalXp,
    required this.streak,
    this.avatarUrl,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: json['rank'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      totalXp: json['totalXp'] as int? ?? 0,
      streak: json['streak'] as int? ?? 0,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
  final int rank;
  final String username;
  final int totalXp;
  final int streak;
  final String? avatarUrl;
}

class Leaderboard {
  Leaderboard({
    required this.id,
    required this.title,
    required this.entries,
    required this.userRank,
  });

  factory Leaderboard.fromJson(Map<String, dynamic> json) {
    final entriesList = (json['entries'] as List? ?? [])
        .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return Leaderboard(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      entries: entriesList,
      userRank: json['userRank'] as int? ?? 0,
    );
  }
  final String id;
  final String title;
  final List<LeaderboardEntry> entries;
  final int userRank;
}
