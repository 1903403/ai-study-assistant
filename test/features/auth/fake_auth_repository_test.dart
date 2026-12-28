import 'package:ai_study_assistant/features/auth/data/fake_auth_repository.dart';
import 'package:ai_study_assistant/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeAuthRepository repo;

  setUp(() => repo = FakeAuthRepository(latency: Duration.zero));
  tearDown(() => repo.dispose());

  test('starts signed out', () {
    expect(repo.currentUser, isNull);
  });

  test('signIn sets the current user and emits it', () async {
    // expectLater listens before we act, then checks the emitted sequence.
    final emitted = expectLater(
      repo.authStateChanges(),
      emitsInOrder([isNull, isNotNull]),
    );
    await repo.signIn(email: 'ada@example.com', password: 'secret123');
    await emitted;
    expect(repo.currentUser?.email, 'ada@example.com');
  });

  test('signIn rejects short passwords with a friendly error', () {
    expect(
      () => repo.signIn(email: 'ada@example.com', password: '123'),
      throwsA(isA<AuthException>()),
    );
  });

  test('signOut clears the user', () async {
    await repo.signIn(email: 'ada@example.com', password: 'secret123');
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });
}
