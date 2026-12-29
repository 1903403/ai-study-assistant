import 'dart:async';

import '../../profile/data/fake_profile_repository.dart';
import '../../profile/domain/student_profile.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// An in-memory [AuthRepository] used in demo mode and in tests.
///
/// Any email and password (6+ characters) "works", so a recruiter trying the
/// web demo can walk through the whole flow without a real backend.
/// Nothing is stored: refreshing the page signs you out.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AppUser? initialUser,
    this.profiles,
    this.latency = const Duration(milliseconds: 700),
  }) : _user = initialUser;

  /// Optional fake profile store, so sign-up in demo mode saves the
  /// onboarding answers just like the real database trigger does.
  final FakeProfileRepository? profiles;

  /// Simulated network delay so loading spinners are visible in the demo.
  final Duration latency;

  AppUser? _user;

  // Broadcast controllers let several listeners (router, screens) subscribe.
  final _controller = StreamController<AppUser?>.broadcast();
  final _recovery = StreamController<void>.broadcast();

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() async* {
    // Emit the current value first so new listeners don't wait for a change.
    yield _user;
    yield* _controller.stream;
  }

  void _setUser(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await Future<void>.delayed(latency);
    if (password.length < 6) {
      throw const AuthException('Incorrect email or password.');
    }
    _setUser(AppUser(id: 'demo-user', email: email, firstName: 'Chiamaka'));
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required StudentProfile profile,
  }) async {
    await Future<void>.delayed(latency);
    if (email.toLowerCase() == 'taken@example.com') {
      throw const AuthException('An account with this email already exists.');
    }
    profiles?.save(profile);
    _setUser(
      AppUser(id: 'demo-user', email: email, firstName: profile.firstName),
    );
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) => Future<void>.delayed(latency);

  @override
  Stream<void> passwordRecoveryEvents() => _recovery.stream;

  /// Test helper: pretend the user opened a password-reset link.
  void simulatePasswordRecovery() => _recovery.add(null);

  @override
  Future<void> updatePassword(String newPassword) =>
      Future<void>.delayed(latency);

  @override
  Future<void> signOut() async => _setUser(null);

  /// Closes the stream controllers (call from tests / provider disposal).
  void dispose() {
    _controller.close();
    _recovery.close();
  }
}
