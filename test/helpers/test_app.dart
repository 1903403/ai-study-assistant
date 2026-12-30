import 'package:ai_study_assistant/app.dart';
import 'package:ai_study_assistant/core/storage/preferences.dart';
import 'package:ai_study_assistant/features/auth/data/fake_auth_repository.dart';
import 'package:ai_study_assistant/features/auth/presentation/auth_providers.dart';
import 'package:ai_study_assistant/features/chat/data/fake_chat_repository.dart';
import 'package:ai_study_assistant/features/chat/presentation/chat_providers.dart';
import 'package:ai_study_assistant/features/profile/data/fake_profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared setup for widget tests: pumps the whole app on a phone-sized
/// screen with in-memory fakes (no network, no delays).
///
/// Returns the fakes so a test can inspect what was saved.
Future<
  ({
    FakeAuthRepository auth,
    FakeProfileRepository profiles,
    FakeChatRepository chats,
  })
>
pumpApp(WidgetTester tester, {FakeChatRepository? chats}) async {
  tester.view.physicalSize = const Size(1170, 2532); // iPhone-ish, 3x
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final profiles = FakeProfileRepository();
  final auth = FakeAuthRepository(profiles: profiles, latency: Duration.zero);

  chats ??= FakeChatRepository(wordDelay: const Duration(milliseconds: 1));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        chatRepositoryProvider.overrideWithValue(chats),
      ],
      child: const StudiaApp(),
    ),
  );
  return (auth: auth, profiles: profiles, chats: chats);
}

/// Pumps enough frames for a navigation or animation to finish.
///
/// We can't use pumpAndSettle: the welcome screen has an endless "breathing"
/// animation, so the app never fully settles.
Future<void> settle(WidgetTester tester, [int seconds = 1]) async {
  await tester.pump();
  await tester.pump(Duration(seconds: seconds));
  // One more short frame for anything that started during the long one
  // (e.g. an error banner's entrance animation after a failed request).
  await tester.pump(const Duration(milliseconds: 500));
}

/// Waits through the splash screen and lands on the welcome screen.
Future<void> passSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2500));
  await settle(tester);
}

/// Finds the text field whose label is [label] (e.g. 'Email').
Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Signs in from the welcome screen and lands on Home.
Future<void> signIn(WidgetTester tester) async {
  await passSplash(tester);
  await tester.tap(find.text('I already have an account'));
  await settle(tester);
  await tester.enterText(field('Email'), 'ada@example.com');
  await tester.enterText(field('Password'), 'secret123');
  await tester.tap(find.text('Sign in'));
  await settle(tester);
  await settle(tester);
}
