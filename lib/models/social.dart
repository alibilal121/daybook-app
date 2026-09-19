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
        id: j['id'] as int,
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
        id: j['id'] as int,
        userId: j['userId'] as int,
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
        id: j['id'] as int,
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
        id: j['id'] as int,
        userId: j['userId'] as int,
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
