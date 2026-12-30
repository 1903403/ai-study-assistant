import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up/sign_up_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/chat/presentation/chat_page.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import 'routes.dart';

/// Provides the app's [GoRouter].
///
/// go_router handles navigation with URLs (important for the web demo: the
/// browser back button and deep links just work). The `redirect` callback
/// runs before every navigation and enforces the sign-in rules in
/// [authRedirect].
final routerProvider = Provider<GoRouter>((ref) {
  // go_router re-runs `redirect` whenever this notifier fires. We fire it each
  // time the auth state changes, so signing out anywhere in the app
  // immediately bounces the user to the welcome screen.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final isSignedIn = ref.read(authRepositoryProvider).currentUser != null;
      return authRedirect(
        location: state.matchedLocation,
        isSignedIn: isSignedIn,
      );
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Routes.welcome,
        // A gentle fade from the splash into the welcome screen looks more
        // premium than the default slide.
        pageBuilder: (_, state) => _fade(state, const WelcomeScreen()),
      ),
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: Routes.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: Routes.home,
        pageBuilder: (_, state) => _fade(state, const HomeScreen()),
      ),
      // "/chats/new" also matches this, with the id "new".
      GoRoute(
        path: '/chats/:id',
        builder: (_, state) => ChatPage(
          chatKey: state.pathParameters['id']!,
          hint: state.uri.queryParameters['hint'],
        ),
      ),
    ],
  );
  // When the user opens the app from a password-reset email, Supabase signs
  // them in with a temporary session and fires a "recovery" event. We then
  // send them straight to the "choose a new password" screen.
  final recovery = ref
      .read(authRepositoryProvider)
      .passwordRecoveryEvents()
      .listen((_) => router.go(Routes.resetPassword));
  ref.onDispose(recovery.cancel);

  ref.onDispose(router.dispose);
  return router;
});

/// Helper: a page that fades in instead of sliding.
CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}
