import 'package:ai_study_assistant/core/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the sign-in redirect rules in [authRedirect].
/// Because the function is pure, these tests need no widgets or mocks.
void main() {
  group('authRedirect', () {
    test('never redirects away from the splash screen', () {
      expect(authRedirect(location: Routes.splash, isSignedIn: false), isNull);
      expect(authRedirect(location: Routes.splash, isSignedIn: true), isNull);
    });

    test('sends signed-out users on private pages to welcome', () {
      expect(
        authRedirect(location: Routes.home, isSignedIn: false),
        Routes.welcome,
      );
    });

    test('lets signed-out users see public pages', () {
      for (final page in [Routes.welcome, Routes.signIn, Routes.signUp]) {
        expect(authRedirect(location: page, isSignedIn: false), isNull);
      }
    });

    test('sends signed-in users away from auth pages to home', () {
      for (final page in [Routes.welcome, Routes.signIn, Routes.signUp]) {
        expect(authRedirect(location: page, isSignedIn: true), Routes.home);
      }
    });

    test('lets signed-in users see private pages', () {
      expect(authRedirect(location: Routes.home, isSignedIn: true), isNull);
    });
  });
}
