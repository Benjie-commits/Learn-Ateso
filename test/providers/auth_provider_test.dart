import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/repositories/auth_repository.dart';
import 'package:learn_ateso/models/app_user.dart';
import 'package:learn_ateso/providers/auth_provider.dart';

/// A repository stub whose `authStateChanges()` stream never re-fires after
/// `upgradeGuestToFullAccount`/`updateAvatar` — reproducing real
/// `FirebaseAuth`'s behavior for `linkWithCredential` (same uid, same
/// underlying user instance, no new auth-state event). `FakeAuthRepository`
/// always re-fires its stream on every change, so it can't catch a
/// regression here; this stub can.
class _NoRestreamAuthRepository implements AuthRepository {
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  @override
  Future<AppUser> signInAnonymously() async {
    _user = const AppUser(id: 'u1', name: 'Guest', email: '', isGuest: true);
    return _user!;
  }

  @override
  Future<AppUser> signUp({required String name, required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<AppUser> logIn({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<AppUser> upgradeGuestToFullAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    _user = AppUser(id: 'u1', name: name, email: email, isGuest: false);
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<AppUser> updateAvatar(String avatarId) async {
    _user = _user!.copyWith(avatarId: avatarId);
    return _user!;
  }

  @override
  Future<AppUser> changeUsername(String newUsername) async {
    _user = _user!.copyWith(name: newUsername);
    return _user!;
  }
}

void main() {
  test(
    'upgradeGuestToFullAccount updates AuthProvider.user even when the '
    'auth-state stream does not re-fire',
    () async {
      final repository = _NoRestreamAuthRepository();
      await repository.signInAnonymously();
      final provider = AuthProvider(repository);

      final success = await provider.upgradeGuestToFullAccount(
        name: 'Test',
        email: 'test@example.com',
        password: 'password123',
      );

      expect(success, isTrue);
      expect(provider.isGuest, isFalse);
      expect(provider.user?.isGuest, isFalse);
    },
  );

  test('changeAvatar updates AuthProvider.user even when the stream does not re-fire', () async {
    final repository = _NoRestreamAuthRepository();
    await repository.signInAnonymously();
    final provider = AuthProvider(repository);

    final success = await provider.changeAvatar('leaf');

    expect(success, isTrue);
    expect(provider.user?.avatarId, 'leaf');
  });
}
