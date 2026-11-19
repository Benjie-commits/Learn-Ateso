import 'package:flutter_test/flutter_test.dart';
import 'package:learn_ateso/data/fake/fake_auth_repository.dart';

void main() {
  group('FakeAuthRepository', () {
    test('signInAnonymously creates a guest user', () async {
      final repo = FakeAuthRepository();
      final user = await repo.signInAnonymously();

      expect(user.isGuest, isTrue);
      expect(repo.currentUser?.id, user.id);
    });

    test('upgradeGuestToFullAccount preserves the same user id', () async {
      final repo = FakeAuthRepository();
      final guest = await repo.signInAnonymously();

      final upgraded = await repo.upgradeGuestToFullAccount(
        name: 'test_user',
        email: 'test@example.com',
        password: 'password123',
      );

      expect(upgraded.id, guest.id);
      expect(upgraded.isGuest, isFalse);
      expect(upgraded.email, 'test@example.com');
    });

    test('upgradeGuestToFullAccount throws when there is no guest session', () async {
      final repo = FakeAuthRepository();
      expect(
        () => repo.upgradeGuestToFullAccount(
          name: 'xyz_user',
          email: 'x@example.com',
          password: 'password123',
        ),
        throwsStateError,
      );
    });

    test('logIn rejects wrong password', () async {
      final repo = FakeAuthRepository();
      await repo.signUp(name: 'aaa', email: 'a@example.com', password: 'correct');

      expect(
        () => repo.logIn(email: 'a@example.com', password: 'wrong'),
        throwsStateError,
      );
    });

    test('updateAvatar changes the current user\'s avatar', () async {
      final repo = FakeAuthRepository();
      await repo.signInAnonymously();

      final updated = await repo.updateAvatar('leaf');

      expect(updated.avatarId, 'leaf');
      expect(repo.currentUser?.avatarId, 'leaf');
    });

    test('updateAvatar throws when there is no signed-in user', () async {
      final repo = FakeAuthRepository();
      expect(() => repo.updateAvatar('leaf'), throwsStateError);
    });

    test('signUp rejects an invalid username shape', () async {
      final repo = FakeAuthRepository();
      expect(
        () => repo.signUp(name: 'a b', email: 'a@example.com', password: 'password123'),
        throwsStateError,
      );
    });

    test('signUp rejects a username already taken, case-insensitively', () async {
      final repo = FakeAuthRepository();
      await repo.signUp(name: 'ateso_learner', email: 'a@example.com', password: 'password123');

      expect(
        () => repo.signUp(name: 'Ateso_Learner', email: 'b@example.com', password: 'password123'),
        throwsStateError,
      );
    });

    test('changeUsername claims the new name and releases the old one', () async {
      final repo = FakeAuthRepository();
      await repo.signUp(name: 'old_name', email: 'a@example.com', password: 'password123');

      final updated = await repo.changeUsername('new_name');
      expect(updated.name, 'new_name');

      // The old name is free again.
      await repo.signUp(name: 'old_name', email: 'b@example.com', password: 'password123');
    });

    test('changeUsername throws when there is no signed-in user', () async {
      final repo = FakeAuthRepository();
      expect(() => repo.changeUsername('someone'), throwsStateError);
    });
  });
}
