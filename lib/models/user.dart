class User {
  const User({
    required this.id,
    required this.username,
    this.email,
    required this.role,
    this.avatar,
    this.cover,
    this.deletionRequestedAt,
    this.deletionScheduledAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'user',
      avatar: json['avatar'] as String?,
      // The server's user JSON always uses `cover_url` (register, login,
      // GET /me all return it that way) — this read `cover` instead, so
      // the cover photo never actually loaded even after a successful
      // upload. `cover` is also checked for anything already persisted
      // locally under the old (wrong) key.
      cover: json['cover_url'] as String? ?? json['cover'] as String?,
      deletionRequestedAt: _parseDate(json['deletion_requested_at']),
      deletionScheduledAt: _parseDate(json['deletion_scheduled_at']),
    );
  }

  final int id;
  final String username;
  final String? email;
  final String role;
  final String? avatar;
  final String? cover;
  final DateTime? deletionRequestedAt;
  final DateTime? deletionScheduledAt;

  /// True when the account is scheduled for deletion (30-day grace).
  bool get pendingDeletion => deletionScheduledAt != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'role': role,
        'avatar': avatar,
        'cover_url': cover,
        'deletion_requested_at': deletionRequestedAt?.toIso8601String(),
        'deletion_scheduled_at': deletionScheduledAt?.toIso8601String(),
      };

  User copyWith({
    int? id,
    String? username,
    String? email,
    String? role,
    String? avatar,
    String? cover,
    DateTime? deletionRequestedAt,
    DateTime? deletionScheduledAt,
    bool clearDeletion = false,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      avatar: avatar ?? this.avatar,
      cover: cover ?? this.cover,
      deletionRequestedAt: clearDeletion ? null : (deletionRequestedAt ?? this.deletionRequestedAt),
      deletionScheduledAt: clearDeletion ? null : (deletionScheduledAt ?? this.deletionScheduledAt),
    );
  }
}

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  return null;
}
