/// Every route path in the app, in one place, so there are no "magic strings"
/// scattered across screens. Use `context.go(Routes.home)` etc.
abstract final class Routes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';

  /// "Choose a new password", opened from the reset email. Private: the
  /// reset link signs the user in with a temporary recovery session.
  static const resetPassword = '/reset-password';
  static const home = '/home';

  /// A new chat. The chat is only saved once the first question is sent.
  static const newChat = '/chats/new';

  /// An existing chat, e.g. "/chats/3f2a…".
  static String chat(String id) => '/chats/$id';

  /// Routes a signed-out user is allowed to see.
  static const public = {splash, welcome, signIn, signUp, forgotPassword};
}

/// Decides where a user should be sent, given where they are trying to go.
///
/// Returns a new path to redirect to, or `null` to let them continue.
/// It is a pure function (no Flutter, no Riverpod) so it is easy to unit test,
/// see `test/core/router/redirect_test.dart`.
///
/// Rules:
/// 1. The splash screen decides for itself when to move on, so never redirect
///    away from it.
/// 2. Signed-out users trying to open a private page go to the welcome screen.
/// 3. Signed-in users trying to open a sign-in/sign-up page go home.
String? authRedirect({required String location, required bool isSignedIn}) {
  if (location == Routes.splash) return null;

  final isPublic = Routes.public.contains(location);
  if (!isSignedIn && !isPublic) return Routes.welcome;
  if (isSignedIn && isPublic) return Routes.home;
  return null;
}
