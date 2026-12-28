import 'dart:async';

import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// An in-memory [AuthRepository] used in demo mode and in tests.
///
/// Any email and password (6+ characters) "works", so a recruiter trying the
/// web demo can walk through the whole sign-in flow without a real backend.
/// Nothing is stored: refreshing the page signs you out.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AppUser? initialUser,
    this.latency = const Duration(milliseconds: 700),
  }) : _user = initialUser;

  /// Simulated network delay so loading spinners are visible in the demo.
  final Duration latency;

  AppUser? _user;

  // A broadcast controller lets several listeners (router, screens) subscribe.
  final _controller = StreamController<AppUser?>.broadcast();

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
  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
  }) async {
    await Future<void>.delayed(latency);
    _setUser(AppUser(id: 'demo-user', email: email, firstName: firstName));
  }

  @override
  Future<void> sendPasswordReset(String email) => Future<void>.delayed(latency);

  @override
  Future<void> signOut() async => _setUser(null);

  /// Closes the stream controller (call from tests / provider disposal).
  void dispose() => _controller.close();
}
