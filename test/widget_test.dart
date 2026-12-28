import 'package:ai_study_assistant/app.dart';
import 'package:ai_study_assistant/core/storage/preferences.dart';
import 'package:ai_study_assistant/features/auth/data/fake_auth_repository.dart';
import 'package:ai_study_assistant/features/auth/presentation/auth_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget test for the main milestone-1 flow:
/// splash → welcome → sign in (demo) → home → sign out → welcome.
void main() {
  testWidgets('splash leads to welcome, demo sign-in reaches home', (
    tester,
  ) async {
    // A phone-sized screen so the layout matches a real device.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // In-memory preferences and a fake auth repository with no delay.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(latency: Duration.zero),
          ),
        ],
        child: const StudiaApp(),
      ),
    );

    // Splash: shows the app name.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Studia'), findsOneWidget);

    // After the splash finishes we should be on the welcome screen.
    // (We pump fixed durations instead of pumpAndSettle because the welcome
    // screen has a never-ending "breathing" animation.)
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);

    // Go to sign in and continue with the demo account.
    // go_router handles a navigation on one frame and builds the new page on
    // the next, so we pump twice after each tap.
    await tester.tap(find.text('I already have an account'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Continue with demo account'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    // Home shows the greeting with the demo student's name.
    expect(find.textContaining('Chiamaka'), findsOneWidget);
    expect(find.text('What would you like to do?'), findsOneWidget);
  });
}
