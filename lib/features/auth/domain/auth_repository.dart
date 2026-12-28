import 'app_user.dart';

/// The contract every authentication backend must fulfil.
///
/// Screens and providers depend on this interface only, never on Supabase
/// directly. That gives us two implementations that can be swapped freely:
///
/// * `FakeAuthRepository`: in-memory, used in demo mode and in tests.
/// * `SupabaseAuthRepository`: the real one (added in milestone 2).
abstract interface class AuthRepository {
  /// Emits the current user whenever it changes (sign-in, sign-out, token
  /// refresh). Emits `null` when nobody is signed in.
  Stream<AppUser?> authStateChanges();

  /// The user signed in right now, or `null`.
  AppUser? get currentUser;

  /// Signs in with email and password. Throws an [AuthException] on failure.
  Future<void> signIn({required String email, required String password});

  /// Creates an account with email and password. Throws an [AuthException]
  /// on failure.
  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
  });

  /// Sends a "reset your password" email.
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

/// A friendly, user-facing auth error. Repositories translate backend errors
/// into this so screens can simply show [message].
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => 'AuthException: $message';
}
