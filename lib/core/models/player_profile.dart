/// Public player profile data used across StarJoy features.
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.bio = '',
    this.level = 1,
    this.isVerified = false,
  });

  final String id;
  final String displayName;
  final String? avatarUrl;
  final String bio;
  final int level;
  final bool isVerified;

  PlayerProfile copyWith({
    String? displayName,
    String? avatarUrl,
    String? bio,
    int? level,
    bool? isVerified,
  }) {
    return PlayerProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      level: level ?? this.level,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
