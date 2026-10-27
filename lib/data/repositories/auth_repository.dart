import '../../models/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<AppUser> signInAnonymously();

  /// [name] doubles as the learner's username (product spec section 12):
  /// 3-20 characters, letters/numbers/underscores, unique case-
  /// insensitively. Throws if the shape is invalid or the username is
  /// already taken — see `core/username_validation.dart`.
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<AppUser> logIn({required String email, required String password});

  /// Upgrades the current guest user to a full account while preserving the
  /// same user id, so progress recorded as a guest carries over untouched.
  /// The Firebase implementation backs this with `linkWithCredential`, which
  /// preserves the Firebase Auth UID the same way. [name] is validated and
  /// claimed as a username the same way as [signUp]'s.
  Future<AppUser> upgradeGuestToFullAccount({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Changes the current user's avatar (one of `core/avatars.dart`'s preset
  /// IDs). Works for guests too.
  Future<AppUser> updateAvatar(String avatarId);

  /// Changes the current user's username — spec section 12: "changing a
  /// username updates the visible name across Profile and the leaderboard
  /// without changing the account ID." Throws if the shape is invalid or
  /// the new username is already taken by someone else.
  Future<AppUser> changeUsername(String newUsername);
}
