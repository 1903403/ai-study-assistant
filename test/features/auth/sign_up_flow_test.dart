import 'package:ai_study_assistant/features/profile/domain/student_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// Walks through all five sign-up steps as a secondary-school student and
/// checks the answers were saved to the profile.
void main() {
  testWidgets('a student can complete the 5-step sign-up', (tester) async {
    final fakes = await pumpApp(tester);
    await passSplash(tester);

    await tester.tap(find.text('Create an account'));
    await settle(tester);

    // Continue is disabled until the step is complete.
    FilledButton continueButton() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(find.text('1 of 5'), findsOneWidget);
    expect(continueButton().onPressed, isNull);

    // Step 1: name.
    await tester.enterText(field('First name'), 'Ada');
    await tester.enterText(field('Last name'), 'Bello');
    await tester.pump();
    expect(continueButton().onPressed, isNotNull);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    // Step 2: level. The title uses her name.
    expect(find.text('Nice to meet you, Ada!'), findsOneWidget);
    await tester.tap(find.text('Secondary school'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);

    // Step 3: class. The stream question appears only for SS classes.
    expect(find.text('Science'), findsNothing);
    await tester.tap(find.text('SS2'));
    await settle(tester);
    expect(continueButton().onPressed, isNull); // stream still needed
    await tester.tap(find.text('Science'));
    await tester.tap(find.text('WAEC'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);

    // Step 4: preferences.
    await tester.tap(find.text('Step by step'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);

    // Step 5: account. Mismatched passwords are caught.
    expect(find.text('5 of 5'), findsOneWidget);
    await tester.enterText(field('Email'), 'ada@example.com');
    await tester.enterText(field('Password'), 'StudyHard1');
    await tester.enterText(field('Confirm password'), 'StudyHard2');
    await tester.tap(find.text('Create my account'));
    await tester.pump();
    expect(find.text('Passwords don\'t match'), findsOneWidget);

    await tester.enterText(field('Confirm password'), 'StudyHard1');
    await tester.tap(find.text('Create my account'));
    await settle(tester);
    await settle(tester);

    // Signed in, and the onboarding answers were saved.
    expect(fakes.auth.currentUser?.email, 'ada@example.com');
    final saved = await fakes.profiles.fetchMyProfile();
    expect(saved?.firstName, 'Ada');
    expect(saved?.level, EducationLevel.secondary);
    expect(saved?.schoolClass, 'SS2');
    expect(saved?.stream, SchoolStream.science);
    expect(saved?.exams, ['WAEC']);
    expect(saved?.explanationStyle, ExplanationStyle.stepByStep);

    // And we land on Home.
    expect(find.text('What would you like to do?'), findsOneWidget);
  });

  testWidgets('going back keeps earlier answers', (tester) async {
    await pumpApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Create an account'));
    await settle(tester);

    await tester.enterText(field('First name'), 'Ada');
    await tester.enterText(field('Last name'), 'Bello');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Bello'), findsOneWidget);
  });
}
