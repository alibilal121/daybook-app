class RoleplayAccess {
  final bool hasAccess;
  final String reason;
  final bool sessionLimitReached;
  final int sessionsToday;
  final int dailySessionLimit;
  final String unlockMessage;
  final String subscribeMessage;
  final int needsXp;
  final int needsStreak;
  final RoleplayUserState userState;
  final RoleplayCriteria criteria;

  RoleplayAccess({
    required this.hasAccess,
    required this.reason,
    required this.sessionLimitReached,
    required this.sessionsToday,
    required this.dailySessionLimit,
    required this.unlockMessage,
    required this.subscribeMessage,
    required this.needsXp,
    required this.needsStreak,
    required this.userState,
    required this.criteria,
  });

  factory RoleplayAccess.fromJson(Map<String, dynamic> j) => RoleplayAccess(
        hasAccess: j['hasAccess'] == true,
        reason: j['reason']?.toString() ?? 'locked',
        sessionLimitReached: j['sessionLimitReached'] == true,
        sessionsToday: (j['sessionsToday'] as num?)?.toInt() ?? 0,
        dailySessionLimit: (j['dailySessionLimit'] as num?)?.toInt() ?? 3,
        unlockMessage: j['unlockMessage']?.toString() ?? '',
        subscribeMessage: j['subscribeMessage']?.toString() ?? '',
        needsXp: (j['unlockPath']?['needsXp'] as num?)?.toInt() ?? 0,
        needsStreak: (j['unlockPath']?['needsStreak'] as num?)?.toInt() ?? 0,
        userState: RoleplayUserState.fromJson(j['userState'] ?? {}),
        criteria: RoleplayCriteria.fromJson(j['criteria'] ?? {}),
      );

  static final locked = RoleplayAccess(
    hasAccess: false,
    reason: 'loading',
    sessionLimitReached: false,
    sessionsToday: 0,
    dailySessionLimit: 3,
    unlockMessage: 'Loading…',
    subscribeMessage: '',
    needsXp: 0,
    needsStreak: 0,
    userState: RoleplayUserState.empty,
    criteria: RoleplayCriteria.empty,
  );
}

class RoleplayUserState {
  final int totalXp;
  final int streak;
  final bool hasSubscription;

  RoleplayUserState({
    required this.totalXp,
    required this.streak,
    required this.hasSubscription,
  });

  factory RoleplayUserState.fromJson(Map<String, dynamic> j) =>
      RoleplayUserState(
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        hasSubscription: j['hasSubscription'] == true,
      );

  static final empty = RoleplayUserState(
    totalXp: 0,
    streak: 0,
    hasSubscription: false,
  );
}

class RoleplayCriteria {
  final int minTotalXp;
  final int minStreak;
  final bool requireSubscription;

  RoleplayCriteria({
    required this.minTotalXp,
    required this.minStreak,
    required this.requireSubscription,
  });

  factory RoleplayCriteria.fromJson(Map<String, dynamic> j) => RoleplayCriteria(
        minTotalXp: (j['minTotalXp'] as num?)?.toInt() ?? 0,
        minStreak: (j['minStreak'] as num?)?.toInt() ?? 0,
        requireSubscription: j['requireSubscription'] == true,
      );

  static final empty = RoleplayCriteria(
    minTotalXp: 0,
    minStreak: 0,
    requireSubscription: false,
  );
}

class RoleplayTier {
  final int id;
  final String tierName;
  final int minMessages;
  final int xpReward;
  final String icon;
  final String description;

  RoleplayTier({
    required this.id,
    required this.tierName,
    required this.minMessages,
    required this.xpReward,
    required this.icon,
    required this.description,
  });

  factory RoleplayTier.fromJson(Map<String, dynamic> j) => RoleplayTier(
        id: (j['id'] as num?)?.toInt() ?? 0,
        tierName: j['tierName']?.toString() ?? '',
        minMessages: (j['minMessages'] as num?)?.toInt() ?? 0,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 0,
        icon: j['icon']?.toString() ?? '⭐',
        description: j['description']?.toString() ?? '',
      );
}
