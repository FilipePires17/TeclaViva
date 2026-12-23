class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.timezone,
    this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      timezone: (json['timezone'] as String?) ?? 'America/Sao_Paulo',
      createdAt: json['createdAt'] as String?,
    );
  }

  final String id;
  final String email;
  final String displayName;
  final String timezone;
  final String? createdAt;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TV';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'timezone': timezone,
      'createdAt': createdAt,
    };
  }
}

class AuthSession {
  const AuthSession({
    required this.token,
    required this.user,
    required this.apiBaseUrl,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: (json['token'] as String?) ?? '',
      user: AuthUser.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      apiBaseUrl: (json['apiBaseUrl'] as String?) ??
          'https://teclaviva-api.onrender.com',
    );
  }

  final String token;
  final AuthUser user;
  final String apiBaseUrl;

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'user': user.toJson(),
      'apiBaseUrl': apiBaseUrl,
    };
  }
}

class CloudProfileSummary {
  const CloudProfileSummary({
    required this.totalXp,
    required this.level,
    required this.streakDays,
    required this.completedLessonIds,
    required this.totalEvents,
  });

  factory CloudProfileSummary.fromJson(Map<String, dynamic> json) {
    return CloudProfileSummary(
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      completedLessonIds: (json['completedLessonIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      totalEvents: (json['totalEvents'] as num?)?.toInt() ?? 0,
    );
  }

  final int totalXp;
  final int level;
  final int streakDays;
  final List<String> completedLessonIds;
  final int totalEvents;
}
