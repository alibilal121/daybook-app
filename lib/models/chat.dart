/// Chat models — mirror backend JSON.
library;

class ChatParticipant {
  ChatParticipant({
    required this.id,
    required this.username,
    this.avatar,
    this.role = 'member',
    this.isMe = false,
    this.lastSeen,
  });

  factory ChatParticipant.fromJson(Map<String, dynamic> json) {
    return ChatParticipant(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      avatar: json['avatar'] as String?,
      role: json['role'] as String? ?? 'member',
      isMe: json['isMe'] == true,
      lastSeen: json['lastSeen'] != null
          ? DateTime.tryParse(json['lastSeen'].toString())
          : null,
    );
  }

  final int id;
  final String username;
  final String? avatar;
  final String role;
  final bool isMe;
  final DateTime? lastSeen;
}

class Conversation {
  Conversation({
    required this.id,
    required this.type,
    this.title,
    this.avatar,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.unreadCount = 0,
    this.muted = false,
    this.isPinned = false,
    this.isFavorite = false,
    this.isArchived = false,
    this.lastMessageIsMe = false,
    this.lastMessageId,
    this.markedUnread = false,
    this.lastMessageRead = false,
    this.lastReadMessageId,
    this.myRole,
    this.participants = const [],
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as int? ?? 0,
      type: json['type'] as String? ?? 'direct',
      title: json['title'] as String?,
      avatar: json['avatar'] as String?,
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.tryParse(json['lastMessageAt'].toString())
          : null,
      lastMessagePreview: json['lastMessagePreview'] as String?,
      unreadCount: json['unreadCount'] as int? ?? 0,
      muted: json['muted'] == true,
      isPinned: json['isPinned'] == true,
      isFavorite: json['isFavorite'] == true,
      isArchived: json['isArchived'] == true,
      lastMessageIsMe: json['lastMessageIsMe'] == true,
      lastMessageId: json['lastMessageId'] as int?,
      markedUnread: json['markedUnread'] == true,
      lastMessageRead: json['lastMessageRead'] == true,
      lastReadMessageId: json['lastReadMessageId'] as int?,
      myRole: json['myRole'] as String? ?? json['role'] as String?,
      participants: (json['participants'] as List?)
              ?.map((p) => ChatParticipant.fromJson(p as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  final int id;
  final String type;
  final String? title;
  final String? avatar;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final int unreadCount;
  final bool muted;
  final bool isPinned;
  final bool isFavorite;
  final bool isArchived;
  final bool lastMessageIsMe;
  final int? lastMessageId;

  /// Server-side "mark as unread" flag — true even when [unreadCount] is 0
  /// because the newest messages happen to be the user's own.
  final bool markedUnread;

  /// Whether every other participant has read the user's own last message
  /// (drives the blue double-check in the list preview).
  final bool lastMessageRead;

  /// Last message id the user had read as of the last conversation fetch —
  /// used to place the "unread messages" divider in the thread.
  final int? lastReadMessageId;
  final String? myRole;
  final List<ChatParticipant> participants;

  bool get isGroup => type == 'group';

  Conversation copyWith({
    String? title,
    String? avatar,
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    int? unreadCount,
    bool? muted,
    bool? isPinned,
    bool? isFavorite,
    bool? isArchived,
    bool? lastMessageIsMe,
    int? lastMessageId,
    bool? markedUnread,
    bool? lastMessageRead,
    int? lastReadMessageId,
    String? myRole,
    List<ChatParticipant>? participants,
  }) {
    return Conversation(
      id: id,
      type: type,
      title: title ?? this.title,
      avatar: avatar ?? this.avatar,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      unreadCount: unreadCount ?? this.unreadCount,
      muted: muted ?? this.muted,
      isPinned: isPinned ?? this.isPinned,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      lastMessageIsMe: lastMessageIsMe ?? this.lastMessageIsMe,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      markedUnread: markedUnread ?? this.markedUnread,
      lastMessageRead: lastMessageRead ?? this.lastMessageRead,
      lastReadMessageId: lastReadMessageId ?? this.lastReadMessageId,
      myRole: myRole ?? this.myRole,
      participants: participants ?? this.participants,
    );
  }

  String displayName({int? myId}) {
    // The server already computes this correctly for direct chats too
    // (the other participant's username), not just groups — trust it
    // first. Recomputing from `participants` here as the only option was
    // fragile: if that list is momentarily incomplete or stale (e.g. right
    // after an action that refreshes conversation state), it silently
    // fell back to a generic "Chat" placeholder instead of the name the
    // server already sent.
    if (title != null && title!.isNotEmpty) return title!;
    final other = participants.firstWhere(
      (p) => p.id != (myId ?? 0),
      orElse: () => ChatParticipant(id: 0, username: 'Chat'),
    );
    return other.username.isNotEmpty ? other.username : 'Chat';
  }

  ChatParticipant? otherParticipant({int? myId}) {
    if (isGroup) return null;
    for (final p in participants) {
      if (p.id != (myId ?? 0)) return p;
    }
    return null;
  }
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderUsername,
    this.body = '',
    this.attachmentUrl,
    this.attachmentType,
    this.metadata,
    this.replyToId,
    this.replyTo,
    this.reactions = const {},
    this.readByUserIds = const [],
    required this.createdAt,
    this.deleted = false,
    this.isMe = false,
    this.pinnedAt,
    this.starredAt,
    this.localId,
    this.status = 'sent',
  });

  /// [myUserId], when provided, computes `isMe` locally from `senderId`
  /// instead of trusting the server's `isMe` field. A single socket
  /// broadcast reaches every participant's device with the same payload,
  /// so a server-computed `isMe` can only be correct for one side —
  /// deriving it per-viewer here is required for the socket path.
  factory ChatMessage.fromJson(Map<String, dynamic> json, {int? myUserId}) {
    final Map<String, List<int>> reactions = {};
    final rawReactions = json['reactions'];
    if (rawReactions is Map) {
      rawReactions.forEach((k, v) {
        if (v is List) {
          reactions[k.toString()] = v
              .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .toList();
        }
      });
    }

    final senderId = (json['senderId'] as num?)?.toInt() ?? 0;
    final isMe = myUserId != null
        ? senderId == myUserId
        : (json['isMe'] as bool? ?? false);

    return ChatMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      conversationId: (json['conversationId'] as num?)?.toInt() ?? 0,
      senderId: senderId,
      senderUsername: json['senderUsername'] as String? ?? '',
      body: json['body'] as String? ?? '',
      attachmentUrl: json['attachmentUrl'] as String?,
      attachmentType: json['attachmentType'] as String?,
      metadata: json['metadata'] is Map
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
      replyToId: (json['replyToId'] as num?)?.toInt(),
      replyTo: json['replyTo'] != null && json['replyTo'] is Map
          ? ChatMessage.fromJson(
              Map<String, dynamic>.from(json['replyTo'] as Map),
              myUserId: myUserId)
          : null,
      reactions: reactions,
      readByUserIds: (json['readByUserIds'] as List?)
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .toList() ??
          const [],
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      deleted: json['deleted'] == true,
      isMe: isMe,
      pinnedAt: json['pinnedAt'] != null
          ? DateTime.tryParse(json['pinnedAt'].toString())
          : null,
      starredAt: json['starredAt'] != null
          ? DateTime.tryParse(json['starredAt'].toString())
          : null,
    );
  }

  final int id;
  final int conversationId;
  final int senderId;
  final String senderUsername;
  final String body;
  final String? attachmentUrl;
  final String? attachmentType;
  final Map<String, dynamic>? metadata;
  final int? replyToId;
  final ChatMessage? replyTo;
  final Map<String, List<int>> reactions;
  final List<int> readByUserIds;
  final DateTime createdAt;
  final bool deleted;
  final bool isMe;
  final DateTime? pinnedAt;
  final DateTime? starredAt;
  final String? localId;
  final String status; // sent | pending | failed

  bool get isPending => status == 'pending';
  bool get isFailed => status == 'failed';

  bool get hasAttachment => attachmentUrl != null && attachmentType != null;
  bool get isResult => attachmentType == 'result' && metadata != null;

  ChatMessage copyWith({
    String? body,
    bool? deleted,
    Map<String, List<int>>? reactions,
    List<int>? readByUserIds,
    DateTime? pinnedAt,
    DateTime? starredAt,
    String? status,
    ChatMessage? replyTo,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderUsername: senderUsername,
      body: body ?? this.body,
      attachmentUrl: attachmentUrl,
      attachmentType: attachmentType,
      metadata: metadata,
      replyToId: replyToId,
      replyTo: replyTo ?? this.replyTo,
      reactions: reactions ?? this.reactions,
      readByUserIds: readByUserIds ?? this.readByUserIds,
      createdAt: createdAt,
      deleted: deleted ?? this.deleted,
      isMe: isMe,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      starredAt: starredAt ?? this.starredAt,
      localId: localId,
      status: status ?? this.status,
    );
  }
}

class PinnedMessage {
  PinnedMessage({
    required this.id,
    required this.body,
    required this.senderUsername,
    this.attachmentType,
    this.pinnedAt,
  });

  factory PinnedMessage.fromJson(Map<String, dynamic> json) => PinnedMessage(
        id: json['id'] as int? ?? 0,
        body: json['body'] as String? ?? '',
        senderUsername: json['senderUsername'] as String? ?? '',
        attachmentType: json['attachmentType'] as String?,
        pinnedAt: json['pinnedAt'] != null
            ? DateTime.tryParse(json['pinnedAt'].toString())
            : null,
      );

  final int id;
  final String body;
  final String senderUsername;
  final String? attachmentType;
  final DateTime? pinnedAt;
}

class StarredMessage {
  StarredMessage({
    required this.id,
    required this.conversationId,
    required this.conversationType,
    this.conversationTitle,
    required this.senderUsername,
    required this.body,
    this.attachmentType,
    this.createdAt,
    this.starredAt,
  });

  factory StarredMessage.fromJson(Map<String, dynamic> json) => StarredMessage(
        id: json['id'] as int? ?? 0,
        conversationId: json['conversationId'] as int? ?? 0,
        conversationType: json['conversationType'] as String? ?? 'direct',
        conversationTitle: json['conversationTitle'] as String?,
        senderUsername: json['senderUsername'] as String? ?? '',
        body: json['body'] as String? ?? '',
        attachmentType: json['attachmentType'] as String?,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'].toString())
            : null,
        starredAt: json['starredAt'] != null
            ? DateTime.tryParse(json['starredAt'].toString())
            : null,
      );

  final int id;
  final int conversationId;
  final String conversationType;
  final String? conversationTitle;
  final String senderUsername;
  final String body;
  final String? attachmentType;
  final DateTime? createdAt;
  final DateTime? starredAt;
}

class MessageSearchHit {
  MessageSearchHit({
    required this.id,
    required this.conversationId,
    required this.conversationType,
    this.conversationTitle,
    required this.senderUsername,
    required this.body,
    this.attachmentType,
    this.createdAt,
  });

  factory MessageSearchHit.fromJson(Map<String, dynamic> json) =>
      MessageSearchHit(
        id: json['id'] as int? ?? 0,
        conversationId: json['conversationId'] as int? ?? 0,
        conversationType: json['conversationType'] as String? ?? 'direct',
        conversationTitle: json['conversationTitle'] as String?,
        senderUsername: json['senderUsername'] as String? ?? '',
        body: json['body'] as String? ?? '',
        attachmentType: json['attachmentType'] as String?,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'].toString())
            : null,
      );

  final int id;
  final int conversationId;
  final String conversationType;
  final String? conversationTitle;
  final String senderUsername;
  final String body;
  final String? attachmentType;
  final DateTime? createdAt;
}
