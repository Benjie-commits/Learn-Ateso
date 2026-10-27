const defaultAvatarId = 'sun';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isGuest,
    this.avatarId = defaultAvatarId,
  });

  final String id;
  final String name;
  final String email;
  final bool isGuest;

  /// One of `core/avatars.dart`'s preset IDs. Never a photo — the first
  /// release has no photo upload (product spec section 12).
  final String avatarId;

  AppUser copyWith({String? name, String? email, bool? isGuest, String? avatarId}) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      isGuest: isGuest ?? this.isGuest,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      isGuest: map['isGuest'] as bool? ?? true,
      avatarId: map['avatarId'] as String? ?? defaultAvatarId,
    );
  }

  Map<String, dynamic> toMap() {
    return {'name': name, 'email': email, 'isGuest': isGuest, 'avatarId': avatarId};
  }
}
