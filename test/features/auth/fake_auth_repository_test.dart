import 'package:ai_study_assistant/features/auth/data/fake_auth_repository.dart';
import 'package:ai_study_assistant/features/auth/domain/auth_repository.dart';
import 'package:ai_study_assistant/features/profile/data/fake_profile_repository.dart';
import 'package:ai_study_assistant/features/profile/domain/student_profile.dart';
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

  test('signing in with a new email uses the name from the email', () async {
    await repo.signIn(email: 'raymond.obi21@example.com', password: 'secret1');
    expect(repo.currentUser?.firstName, 'Raymond');
    expect(FakeAuthRepository.nameFromEmail('123@example.com'), isNull);
  });

  test('signing back in restores the profile saved at sign-up', () async {
    final profiles = FakeProfileRepository();
    final repo = FakeAuthRepository(profiles: profiles, latency: Duration.zero);
    addTearDown(repo.dispose);
    await repo.signUp(
      email: 'ray@example.com',
      password: 'secret123',
      profile: const StudentProfile(firstName: 'Raymond', course: 'Law'),
    );
    await repo.signOut();
    await repo.signIn(email: 'someone@example.com', password: 'secret123');
    await repo.signIn(email: 'Ray@example.com', password: 'secret123');
    expect(repo.currentUser?.firstName, 'Raymond');
    expect((await profiles.fetchMyProfile())?.course, 'Law');
  });

  test('signOut clears the user', () async {
    await repo.signIn(email: 'ada@example.com', password: 'secret123');
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });
}
