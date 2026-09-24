class Friend {
  final int id;
  final String username;
  final int totalXp;
  final int streak;
  final int longestStreak;
  final int lessonsCompleted;
  final int achievementsCount;
  final String? friendsSince;

  Friend({
    required this.id,
    required this.username,
    required this.totalXp,
    required this.streak,
    required this.longestStreak,
    required this.lessonsCompleted,
    required this.achievementsCount,
    this.friendsSince,
  });

  factory Friend.fromJson(Map<String, dynamic> j) => Friend(
        id: (j['id'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
        lessonsCompleted: (j['lessonsCompleted'] as num?)?.toInt() ?? 0,
        achievementsCount: (j['achievementsCount'] as num?)?.toInt() ?? 0,
        friendsSince: j['friendsSince']?.toString(),
      );
}

class FriendRequest {
  final int id;
  final int userId;
  final String username;
  final String? message;
  final int totalXp;
  final int streak;
  final String? createdAt;

  FriendRequest({
    required this.id,
    required this.userId,
    required this.username,
    this.message,
    required this.totalXp,
    required this.streak,
    this.createdAt,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> j) => FriendRequest(
        id: (j['id'] as num?)?.toInt() ?? 0,
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        message: j['message']?.toString(),
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        createdAt: j['createdAt']?.toString(),
      );
}

class SearchResult {
  final int id;
  final String username;
  final int totalXp;
  final int streak;
  final bool isFriend;
  final bool alreadyRequested;

  SearchResult({
    required this.id,
    required this.username,
    required this.totalXp,
    required this.streak,
    required this.isFriend,
    required this.alreadyRequested,
  });

  factory SearchResult.fromJson(Map<String, dynamic> j) => SearchResult(
        id: (j['id'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        isFriend: j['isFriend'] == true,
        alreadyRequested: j['alreadyRequested'] == true,
      );
}

class SocialStats {
  final int friends;
  final int incomingRequests;
  final int outgoingRequests;

  SocialStats({
    required this.friends,
    required this.incomingRequests,
    required this.outgoingRequests,
  });

  factory SocialStats.fromJson(Map<String, dynamic> j) => SocialStats(
        friends: (j['friends'] as num?)?.toInt() ?? 0,
        incomingRequests: (j['incomingRequests'] as num?)?.toInt() ?? 0,
        outgoingRequests: (j['outgoingRequests'] as num?)?.toInt() ?? 0,
      );
}

class SocialActivity {
  final int id;
  final int userId;
  final String username;
  final String activityType;
  final String title;
  final String? subtitle;
  final String? icon;
  final String? createdAt;

  SocialActivity({
    required this.id,
    required this.userId,
    required this.username,
    required this.activityType,
    required this.title,
    this.subtitle,
    this.icon,
    this.createdAt,
  });

  factory SocialActivity.fromJson(Map<String, dynamic> j) => SocialActivity(
        id: (j['id'] as num?)?.toInt() ?? 0,
        userId: (j['userId'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        activityType: j['activityType']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        subtitle: j['subtitle']?.toString(),
        icon: j['icon']?.toString(),
        createdAt: j['createdAt']?.toString(),
      );
}

class CompareStats {
  final String username;
  final int totalXp;
  final int streak;
  final int longestStreak;
  final int lessonsCompleted;
  final int unitsCompleted;
  final int achievementsCount;
  final int speakingCount;
  final int roleplayCount;

  CompareStats({
    required this.username,
    required this.totalXp,
    required this.streak,
    required this.longestStreak,
    required this.lessonsCompleted,
    required this.unitsCompleted,
    required this.achievementsCount,
    required this.speakingCount,
    required this.roleplayCount,
  });

  factory CompareStats.fromJson(Map<String, dynamic> j) => CompareStats(
        username: j['username']?.toString() ?? '',
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
        lessonsCompleted: (j['lessonsCompleted'] as num?)?.toInt() ?? 0,
        unitsCompleted: (j['unitsCompleted'] as num?)?.toInt() ?? 0,
        achievementsCount: (j['achievementsCount'] as num?)?.toInt() ?? 0,
        speakingCount: (j['speakingCount'] as num?)?.toInt() ?? 0,
        roleplayCount: (j['roleplayCount'] as num?)?.toInt() ?? 0,
      );
}

class UserProfile {
  final int id;
  final String username;
  final String? avatar;
  final String? coverUrl;
  final DateTime? memberSince;
  final int totalXp;
  final int gems;
  final int streak;
  final int longestStreak;
  final int lessonsCompleted;
  final int unitsCompleted;
  final int achievementsCount;
  final int activeDays;
  final DateTime? lastActiveAt;
  final bool isFriend;
  final bool alreadyRequested;
  final bool isBlocked;
  final bool isSelf;
  final bool statsVisible;
  final bool canMessage;

  final List<StreakDay> streakCalendar;
  final List<RecentAchievement> recentAchievements;
  final SchoolInfo school;
  final LanguageInfo language;
  final ActivityInfo activity;

  UserProfile({
    required this.id, required this.username, this.avatar, this.coverUrl,
    this.memberSince, required this.totalXp, required this.gems,
    required this.streak, required this.longestStreak,
    required this.lessonsCompleted, required this.unitsCompleted,
    required this.achievementsCount, required this.activeDays,
    this.lastActiveAt, required this.isFriend, required this.alreadyRequested,
    required this.isBlocked, required this.isSelf, required this.statsVisible,
    required this.canMessage,
    required this.streakCalendar, required this.recentAchievements,
    required this.school, required this.language, required this.activity,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: (j['id'] as num?)?.toInt() ?? 0,
        username: j['username']?.toString() ?? '',
        avatar: j['avatar']?.toString(),
        coverUrl: j['coverUrl']?.toString(),
        memberSince: j['memberSince'] != null
            ? DateTime.tryParse(j['memberSince'].toString()) : null,
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        gems: (j['gems'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
        lessonsCompleted: (j['lessonsCompleted'] as num?)?.toInt() ?? 0,
        unitsCompleted: (j['unitsCompleted'] as num?)?.toInt() ?? 0,
        achievementsCount: (j['achievementsCount'] as num?)?.toInt() ?? 0,
        activeDays: (j['activeDays'] as num?)?.toInt() ?? 0,
        lastActiveAt: j['lastActiveAt'] != null
            ? DateTime.tryParse(j['lastActiveAt'].toString()) : null,
        isFriend: j['isFriend'] == true,
        alreadyRequested: j['alreadyRequested'] == true,
        isBlocked: j['isBlocked'] == true,
        isSelf: j['isSelf'] == true,
        statsVisible: j['statsVisible'] != false,
        canMessage: j['canMessage'] != false,
        streakCalendar: ((j['streakCalendar'] as List?) ?? const [])
            .map((e) => StreakDay.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        recentAchievements: ((j['recentAchievements'] as List?) ?? const [])
            .map((e) => RecentAchievement.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        school: SchoolInfo.fromJson((j['school'] as Map?)?.cast<String, dynamic>() ?? const {}),
        language: LanguageInfo.fromJson((j['language'] as Map?)?.cast<String, dynamic>() ?? const {}),
        activity: ActivityInfo.fromJson((j['activity'] as Map?)?.cast<String, dynamic>() ?? const {}),
      );
}

class StreakDay {
  final DateTime date;
  final int events;
  final bool active;
  StreakDay({required this.date, required this.events, required this.active});
  factory StreakDay.fromJson(Map<String, dynamic> j) => StreakDay(
        date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now(),
        events: (j['events'] as num?)?.toInt() ?? 0,
        active: j['active'] == true,
      );
}

class SchoolSubject {
  final String id;
  final String nameEn;
  final String nameAr;
  final String? iconUrl;
  final String? color;
  SchoolSubject({required this.id, required this.nameEn, required this.nameAr, this.iconUrl, this.color});
  factory SchoolSubject.fromJson(Map<String, dynamic> j) => SchoolSubject(
        id: j['id']?.toString() ?? '',
        nameEn: j['nameEn']?.toString() ?? '',
        nameAr: j['nameAr']?.toString() ?? '',
        iconUrl: j['iconUrl']?.toString(),
        color: j['color']?.toString(),
      );
  String display({required bool isAr}) =>
      isAr && nameAr.isNotEmpty ? nameAr : (nameEn.isNotEmpty ? nameEn : nameAr);
}

class SchoolInfo {
  final List<SchoolSubject> activeSubjects;
  final int lessonsTotal;
  final int lessonsPassed;
  final double? lessonsAvgScore;
  final int assessmentsTaken;
  final double? assessmentsAvgScore;
  final DateTime? lastAssessmentAt;
  final Map<String, int> mastery;

  SchoolInfo({
    required this.activeSubjects, required this.lessonsTotal,
    required this.lessonsPassed, this.lessonsAvgScore,
    required this.assessmentsTaken, this.assessmentsAvgScore,
    this.lastAssessmentAt, required this.mastery,
  });

  factory SchoolInfo.fromJson(Map<String, dynamic> j) => SchoolInfo(
        activeSubjects: ((j['activeSubjects'] as List?) ?? const [])
            .map((e) => SchoolSubject.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        lessonsTotal: (j['lessonsTotal'] as num?)?.toInt() ?? 0,
        lessonsPassed: (j['lessonsPassed'] as num?)?.toInt() ?? 0,
        lessonsAvgScore: (j['lessonsAvgScore'] as num?)?.toDouble(),
        assessmentsTaken: (j['assessmentsTaken'] as num?)?.toInt() ?? 0,
        assessmentsAvgScore: (j['assessmentsAvgScore'] as num?)?.toDouble(),
        lastAssessmentAt: j['lastAssessmentAt'] != null
            ? DateTime.tryParse(j['lastAssessmentAt'].toString()) : null,
        mastery: ((j['mastery'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0)),
      );

  bool get hasAny => lessonsTotal > 0 || assessmentsTaken > 0 || activeSubjects.isNotEmpty;
}

class LanguageInfo {
  final int coursesActive;
  final int coursesCompleted;
  final int coursesPaused;
  LanguageInfo({required this.coursesActive, required this.coursesCompleted, required this.coursesPaused});
  factory LanguageInfo.fromJson(Map<String, dynamic> j) => LanguageInfo(
        coursesActive: (j['coursesActive'] as num?)?.toInt() ?? 0,
        coursesCompleted: (j['coursesCompleted'] as num?)?.toInt() ?? 0,
        coursesPaused: (j['coursesPaused'] as num?)?.toInt() ?? 0,
      );
  bool get hasAny => coursesActive > 0 || coursesCompleted > 0;
}

class ActivityInfo {
  final int speakingPending;
  final int speakingGraded;
  final double? speakingAvgScore;
  final int roleplayTotal;
  final int roleplayCompleted;
  final int roleplayXp;
  ActivityInfo({
    required this.speakingPending, required this.speakingGraded,
    this.speakingAvgScore, required this.roleplayTotal,
    required this.roleplayCompleted, required this.roleplayXp,
  });
  factory ActivityInfo.fromJson(Map<String, dynamic> j) => ActivityInfo(
        speakingPending: (j['speakingPending'] as num?)?.toInt() ?? 0,
        speakingGraded: (j['speakingGraded'] as num?)?.toInt() ?? 0,
        speakingAvgScore: (j['speakingAvgScore'] as num?)?.toDouble(),
        roleplayTotal: (j['roleplayTotal'] as num?)?.toInt() ?? 0,
        roleplayCompleted: (j['roleplayCompleted'] as num?)?.toInt() ?? 0,
        roleplayXp: (j['roleplayXp'] as num?)?.toInt() ?? 0,
      );
  bool get hasAny => speakingGraded > 0 || roleplayTotal > 0;
}

class RecentAchievement {
  final String id;
  final String name;
  final String description;
  final String icon;
  final int xpReward;
  final DateTime? unlockedAt;
  RecentAchievement({
    required this.id, required this.name, required this.description,
    required this.icon, required this.xpReward, this.unlockedAt,
  });
  factory RecentAchievement.fromJson(Map<String, dynamic> j) => RecentAchievement(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        icon: j['icon']?.toString() ?? '🏆',
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 0,
        unlockedAt: j['unlockedAt'] != null
            ? DateTime.tryParse(j['unlockedAt'].toString()) : null,
      );
}
