import '../../profile/domain/student_profile.dart';
import 'app_user.dart';

/// The contract every authentication backend must fulfil.
///
/// Screens and providers depend on this interface only, never on Supabase
/// directly. That gives us two implementations that can be swapped freely:
///
/// * `FakeAuthRepository`: in-memory, used in demo mode and in tests.
/// * `SupabaseAuthRepository`: the real one.
abstract interface class AuthRepository {
  /// Emits the current user whenever it changes (sign-in, sign-out, token
  /// refresh). Emits `null` when nobody is signed in.
  Stream<AppUser?> authStateChanges();

  /// The user signed in right now, or `null`.
  AppUser? get currentUser;

  /// Signs in with email and password. Throws an [AuthException] on failure.
  Future<void> signIn({required String email, required String password});

  /// Creates an account. The onboarding answers in [profile] are sent with
  /// the sign-up request, and a database trigger copies them into the
  /// `profiles` table, so the account and profile are created together.
  ///
  /// Returns `true` if the user is signed in straight away, or `false` if
  /// they must confirm their email first (when "Confirm email" is on).
  Future<bool> signUp({
    required String email,
    required String password,
    required StudentProfile profile,
  });

  /// Sends a "reset your password" email containing a link back to the app.
  Future<void> sendPasswordReset(String email);

  /// Fires when the user opens the app from a password-reset link. The app
  /// then shows the "choose a new password" screen.
  Stream<void> passwordRecoveryEvents();

  /// Sets a new password for the signed-in (or recovering) user.
  Future<void> updatePassword(String newPassword);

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
