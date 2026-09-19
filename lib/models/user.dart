class User {
  User({
    required this.id,
    required this.username,
    this.email,
    this.role = 'user',
    this.avatar,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String?, // Optional
      role: json['role'] as String? ?? 'user',
      avatar: json['avatar'] as String?,
    );
  }
  final int id;
  final String username;
  final String? email;
  final String role;
  final String? avatar;

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'role': role,
        'avatar': avatar,
      };
}
