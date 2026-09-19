class LeagueStanding {
  final int rank;
  final int userId;
  final String username;
  final int weeklyXp;
  final bool isMe;

  LeagueStanding({
    required this.rank,
    required this.userId,
    required this.username,
    required this.weeklyXp,
    required this.isMe,
  });

  factory LeagueStanding.fromJson(Map<String, dynamic> j) => LeagueStanding(
        rank: (j['rank'] as num?)?.toInt() ?? 0,
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        weeklyXp: (j['weeklyXp'] as num?)?.toInt() ?? 0,
        isMe: j['isMe'] == true,
      );
}

class LeagueData {
  final String league;
  final int weeklyXp;
  final String? cohortId;
  final String weekStart;
  final List<LeagueStanding> standings;
  final int myRank;
  final int promotionCutoff;
  final int demotionCutoff;
  final List<String> leagues;

  LeagueData({
    required this.league,
    required this.weeklyXp,
    this.cohortId,
    required this.weekStart,
    required this.standings,
    required this.myRank,
    required this.promotionCutoff,
    required this.demotionCutoff,
    required this.leagues,
  });

  factory LeagueData.fromJson(Map<String, dynamic> j) => LeagueData(
        league: j['league']?.toString() ?? 'Bronze',
        weeklyXp: (j['weeklyXp'] as num?)?.toInt() ?? 0,
        cohortId: j['cohortId']?.toString(),
        weekStart: j['weekStart']?.toString() ?? '',
        standings: (j['standings'] as List? ?? [])
            .map((s) => LeagueStanding.fromJson(s))
            .toList(),
        myRank: (j['myRank'] as num?)?.toInt() ?? 1,
        promotionCutoff: (j['promotionCutoff'] as num?)?.toInt() ?? 10,
        demotionCutoff: (j['demotionCutoff'] as num?)?.toInt() ?? 25,
        leagues:
            (j['leagues'] as List? ?? []).map((l) => l.toString()).toList(),
      );

  static final empty = LeagueData(
    league: 'Bronze',
    weeklyXp: 0,
    weekStart: '',
    standings: [],
    myRank: 1,
    promotionCutoff: 10,
    demotionCutoff: 25,
    leagues: const [
      'Bronze',
      'Silver',
      'Gold',
      'Sapphire',
      'Ruby',
      'Emerald',
      'Diamond',
    ],
  );
}

class LeagueHistoryEntry {
  final String fromLeague;
  final String toLeague;
  final int weeklyXp;
  final int rank;
  final String weekStart;

  LeagueHistoryEntry({
    required this.fromLeague,
    required this.toLeague,
    required this.weeklyXp,
    required this.rank,
    required this.weekStart,
  });

  factory LeagueHistoryEntry.fromJson(Map<String, dynamic> j) =>
      LeagueHistoryEntry(
        fromLeague: j['from_league']?.toString() ?? '',
        toLeague: j['to_league']?.toString() ?? '',
        weeklyXp: (j['weekly_xp'] as num?)?.toInt() ?? 0,
        rank: (j['rank'] as num?)?.toInt() ?? 0,
        weekStart: j['week_start']?.toString() ?? '',
      );

  bool get wasPromotion {
    const order = [
      'Bronze',
      'Silver',
      'Gold',
      'Sapphire',
      'Ruby',
      'Emerald',
      'Diamond'
    ];
    return order.indexOf(toLeague) > order.indexOf(fromLeague);
  }

  bool get wasDemotion {
    const order = [
      'Bronze',
      'Silver',
      'Gold',
      'Sapphire',
      'Ruby',
      'Emerald',
      'Diamond'
    ];
    return order.indexOf(toLeague) < order.indexOf(fromLeague);
  }
}
