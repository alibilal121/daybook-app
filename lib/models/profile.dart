class ProfileStats {
  final String username;
  final String email;
  final int gems;
  final int streakFreezes;
  final int totalXp;
  final int lifetimeXp;
  final int streak;
  final int longestStreak;
  final int hearts;
  final int lessonsCompleted;
  final int unitsCompleted;
  final int wordsLearned;
  final int achievementsUnlocked;
  final int radioCompleted;
  final int legendaryCompleted;
  final int activeDays;
  final DateTime? joinedAt;
  final LeagueInfo? league;

  ProfileStats({
    required this.username,
    required this.email,
    required this.gems,
    required this.streakFreezes,
    required this.totalXp,
    required this.lifetimeXp,
    required this.streak,
    required this.longestStreak,
    required this.hearts,
    required this.lessonsCompleted,
    required this.unitsCompleted,
    required this.wordsLearned,
    required this.achievementsUnlocked,
    required this.radioCompleted,
    required this.legendaryCompleted,
    required this.activeDays,
    this.joinedAt,
    this.league,
  });

  factory ProfileStats.fromJson(Map<String, dynamic> j) => ProfileStats(
        username: j['username']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        gems: (j['gems'] as num?)?.toInt() ?? 0,
        streakFreezes: (j['streakFreezes'] as num?)?.toInt() ?? 0,
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        lifetimeXp: (j['lifetimeXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
        hearts: (j['hearts'] as num?)?.toInt() ?? 5,
        lessonsCompleted: (j['lessonsCompleted'] as num?)?.toInt() ?? 0,
        unitsCompleted: (j['unitsCompleted'] as num?)?.toInt() ?? 0,
        wordsLearned: (j['wordsLearned'] as num?)?.toInt() ?? 0,
        achievementsUnlocked: (j['achievementsUnlocked'] as num?)?.toInt() ?? 0,
        radioCompleted: (j['radioCompleted'] as num?)?.toInt() ?? 0,
        legendaryCompleted: (j['legendaryCompleted'] as num?)?.toInt() ?? 0,
        activeDays: (j['activeDays'] as num?)?.toInt() ?? 0,
        joinedAt: j['joinedAt'] != null
            ? DateTime.tryParse(j['joinedAt'].toString())
            : null,
        league: j['league'] != null
            ? LeagueInfo.fromJson(j['league'] as Map<String, dynamic>)
            : null,
      );

  static final empty = ProfileStats(
    username: '',
    email: '',
    gems: 0,
    streakFreezes: 0,
    totalXp: 0,
    lifetimeXp: 0,
    streak: 0,
    longestStreak: 0,
    hearts: 5,
    lessonsCompleted: 0,
    unitsCompleted: 0,
    wordsLearned: 0,
    achievementsUnlocked: 0,
    radioCompleted: 0,
    legendaryCompleted: 0,
    activeDays: 0,
  );
}

class LeagueInfo {
  final String name;
  final int weeklyXp;
  LeagueInfo({required this.name, required this.weeklyXp});
  factory LeagueInfo.fromJson(Map<String, dynamic> j) => LeagueInfo(
        name: j['name']?.toString() ?? 'Bronze',
        weeklyXp: (j['weeklyXp'] as num?)?.toInt() ?? 0,
      );
}

class StreakDay {
  final String date;
  final int xp;
  final int events;
  final bool active;

  StreakDay({
    required this.date,
    required this.xp,
    required this.events,
    required this.active,
  });

  factory StreakDay.fromJson(Map<String, dynamic> j) => StreakDay(
        date: j['date']?.toString() ?? '',
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        events: (j['events'] as num?)?.toInt() ?? 0,
        active: j['active'] == true,
      );

  DateTime get asDate => DateTime.tryParse(date) ?? DateTime.now();
}

class ActivityItem {
  final int id;
  final String type;
  final String? lessonId;
  final String? lessonTitle;
  final DateTime? createdAt;

  ActivityItem({
    required this.id,
    required this.type,
    this.lessonId,
    this.lessonTitle,
    this.createdAt,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> j) => ActivityItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        type: j['type']?.toString() ?? '',
        // The API has two routes for this list: one answers camelCase, the
        // other snake_case. Accept both or the title and time are lost.
        lessonId: (j['lessonId'] ?? j['lesson_id'])?.toString(),
        lessonTitle: (j['lessonTitle'] ?? j['lesson_title'])?.toString(),
        createdAt: (j['createdAt'] ?? j['created_at']) != null
            ? DateTime.tryParse((j['createdAt'] ?? j['created_at']).toString())
            : null,
      );
}
