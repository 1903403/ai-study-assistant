import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../profile/domain/student_profile.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// The real [AuthRepository], backed by Supabase Auth.
///
/// Its job is translation: Supabase types and errors in, our own [AppUser]
/// and friendly [AuthException] messages out. No Supabase type leaks past
/// this file, which is what lets screens stay backend-agnostic.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;

  sb.GoTrueClient get _auth => _client.auth;

  /// Where the password-reset email link sends the user.
  /// * Phone: a deep link that opens the app (registered in
  ///   AndroidManifest.xml and Info.plist).
  /// * Web: back to the page the app is running on.
  /// Both must also be listed under Authentication → URL Configuration →
  /// Redirect URLs in the Supabase dashboard.
  static const mobileResetRedirect = 'com.abdulsalam.studia://reset-password';

  String get _resetRedirect => kIsWeb ? Uri.base.origin : mobileResetRedirect;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _auth.onAuthStateChange.map((s) => _toAppUser(s.session?.user));
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required StudentProfile profile,
  }) async {
    final res = await _guard(
      () => _auth.signUp(
        email: email.trim(),
        password: password,
        // Saved as the user's metadata; the `handle_new_user` database
        // trigger copies it into the `profiles` table.
        data: profile.toJson(),
      ),
    );
    // With "Confirm email" off, Supabase returns a session immediately.
    return res.session != null;
  }

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(email.trim(), redirectTo: _resetRedirect),
  );

  @override
  Stream<void> passwordRecoveryEvents() => _auth.onAuthStateChange
      .where((s) => s.event == sb.AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: newPassword)));

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  // ---------------------------------------------------------------------------

  static AppUser? _toAppUser(sb.User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      firstName: user.userMetadata?['first_name'] as String?,
    );
  }

  /// Runs a Supabase call and converts any failure into an [AuthException]
  /// with a message a student can understand.
  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on sb.AuthException catch (e) {
      throw AuthException(_friendly(e));
    } catch (_) {
      throw const AuthException(
        'Could not reach the server. Check your internet connection and try again.',
      );
    }
  }

  static String _friendly(sb.AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'Incorrect email or password.';
    }
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (m.contains('database error saving new user')) {
      return 'We couldn\'t create your account. Please check your details and try again.';
    }
    if (m.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox for the link.';
    }
    if (m.contains('rate limit') || e.statusCode == '429') {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (m.contains('password') && m.contains('characters')) {
      return 'Password must be at least 8 characters.';
    }
    if (m.contains('same') && m.contains('password')) {
      return 'Your new password must be different from the old one.';
    }
    return e.message;
  }
}
