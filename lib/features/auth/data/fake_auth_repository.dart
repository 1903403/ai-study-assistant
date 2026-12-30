import 'dart:async';

import '../../profile/data/fake_profile_repository.dart';
import '../../profile/domain/student_profile.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// An in-memory [AuthRepository] used in demo mode and in tests.
///
/// Any email and password (6+ characters) "works", so a recruiter trying the
/// web demo can walk through the whole flow without a real backend.
/// Accounts live in memory only: refreshing the page forgets them.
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

  /// Profiles of accounts created in this session, by lower-case email, so
  /// signing back in shows the same student.
  final _accounts = <String, StudentProfile>{};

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
    // A known account gets its own profile back. Any other email gets the
    // sample student's studies, but greeted by the name in the email.
    final name = nameFromEmail(email);
    final profile =
        _accounts[email.trim().toLowerCase()] ??
        (name == null || name == FakeProfileRepository.sample.firstName
            ? FakeProfileRepository.sample
            : FakeProfileRepository.sample.copyWith(
                firstName: name,
                lastName: '',
              ));
    profiles?.save(profile);
    _setUser(
      AppUser(id: 'demo-user', email: email, firstName: profile.firstName),
    );
  }

  /// Guesses a first name from an email: "raymond.obi21@x.com" → "Raymond".
  /// Returns null when the email doesn't start with letters.
  static String? nameFromEmail(String email) {
    final match = RegExp(
      r'^[a-z]+',
      caseSensitive: false,
    ).stringMatch(email.trim());
    if (match == null) return null;
    return match[0].toUpperCase() + match.substring(1).toLowerCase();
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
    _accounts[email.trim().toLowerCase()] = profile;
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
