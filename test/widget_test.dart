import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_app.dart';

/// Widget tests for the main flow: splash → welcome → sign in → home,
/// plus sign-in validation and errors.
void main() {
  testWidgets('splash leads to welcome; signing in reaches home', (
    tester,
  ) async {
    await pumpApp(tester);

    // Splash shows the app name, then hands over to the welcome screen.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Studia'), findsOneWidget);
    await passSplash(tester);
    expect(find.text('Create an account'), findsOneWidget);

    // Open sign in.
    await tester.tap(find.text('I already have an account'));
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);

    // Fill the form and sign in.
    await tester.enterText(field('Email'), 'ada@example.com');
    await tester.enterText(field('Password'), 'secret123');
    await tester.tap(find.text('Sign in'));
    await settle(tester);
    await settle(tester);

    // Home greets the person who signed in, not the sample student.
    expect(find.textContaining('Ada'), findsOneWidget);
    expect(find.textContaining('Chiamaka'), findsNothing);
    expect(find.text('What would you like to do?'), findsOneWidget);
  });

  testWidgets('sign in validates empty fields without calling the server', (
    tester,
  ) async {
    final fakes = await pumpApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('I already have an account'));
    await settle(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(fakes.auth.currentUser, isNull);
  });

  testWidgets('wrong password shows a friendly error', (tester) async {
    await pumpApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('I already have an account'));
    await settle(tester);

    await tester.enterText(field('Email'), 'ada@example.com');
    // The fake rejects passwords shorter than 6 characters.
    await tester.enterText(field('Password'), '123');
    await tester.tap(find.text('Sign in'));
    await settle(tester);

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('forgot password sends a link and confirms', (tester) async {
    await pumpApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('I already have an account'));
    await settle(tester);

    await tester.tap(find.text('Forgot password?'));
    await settle(tester);
    await tester.enterText(field('Email'), 'ada@example.com');
    await tester.tap(find.text('Send reset link'));
    await settle(tester);

    expect(find.text('Check your inbox'), findsOneWidget);
  });
}
