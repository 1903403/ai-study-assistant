import 'package:ai_study_assistant/features/chat/data/fake_chat_repository.dart';
import 'package:ai_study_assistant/features/chat/domain/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// Pumps small steps until the scripted reply has finished typing.
Future<void> finishReply(WidgetTester tester) async {
  for (var i = 0; i < 200; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    if (find.byTooltip('Send').evaluate().isNotEmpty) break;
  }
  await settle(tester);
}

Future<void> ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField).last, question);
  await tester.tap(find.byTooltip('Send'));
  await tester.pump();
}

void main() {
  testWidgets('ask a question, get an answer, find it in Chats', (
    tester,
  ) async {
    final fakes = await pumpApp(tester);
    await signIn(tester);

    await tester.tap(find.text('Ask your tutor'));
    await settle(tester);
    expect(find.text('What are we studying?'), findsOneWidget);

    await ask(tester, 'Explain photosynthesis');
    expect(find.text('Explain photosynthesis'), findsOneWidget);
    expect(find.text('Thinking…'), findsOneWidget);
    await finishReply(tester);

    final saved = (await fakes.chats.fetchChats()).first;
    expect(saved.title, 'Explain photosynthesis');
    final messages = await fakes.chats.fetchMessages(saved.id);
    expect(messages.map((m) => m.isUser), [true, false]);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Chats'));
    await settle(tester);
    expect(find.text('Explain photosynthesis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed question can be tried again without a duplicate', (
    tester,
  ) async {
    final fakes = await pumpApp(tester);
    await signIn(tester);
    await tester.tap(find.text('Ask your tutor'));
    await settle(tester);

    fakes.chats.nextError = ChatException.offline;
    await ask(tester, 'Explain photosynthesis');
    await finishReply(tester);
    expect(find.text(ChatException.offline.message), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await finishReply(tester);
    expect(find.text('Try again'), findsNothing);

    final chat = (await fakes.chats.fetchChats()).first;
    expect(await fakes.chats.fetchMessages(chat.id), hasLength(2));
  });

  testWidgets('Stop keeps what the tutor has written', (tester) async {
    final fakes = await pumpApp(
      tester,
      chats: FakeChatRepository(wordDelay: const Duration(milliseconds: 100)),
    );
    await signIn(tester);
    await tester.tap(find.text('Ask your tutor'));
    await settle(tester);

    await ask(tester, 'Explain photosynthesis');
    await tester.pump(const Duration(milliseconds: 1500));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byTooltip('Stop'));
    await settle(tester);

    expect(find.byTooltip('Send'), findsOneWidget);
    final chat = (await fakes.chats.fetchChats()).first;
    final reply = (await fakes.chats.fetchMessages(chat.id)).last;
    expect(reply.isUser, isFalse);
    expect(reply.text, startsWith('Photosynthesis is'));
    expect(reply.text, isNot(contains('Quick check')));
  });

  testWidgets('open a saved chat with maths, then go back', (tester) async {
    await pumpApp(tester);
    await signIn(tester);
    await tester.tap(find.text('Chats'));
    await settle(tester);
    await tester.tap(find.text('Quadratic equations'));
    await settle(tester);
    expect(find.text('Solve 2x² − 5x − 3 = 0'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('Solve 2x² − 5x − 3 = 0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rename and delete a chat', (tester) async {
    final fakes = await pumpApp(tester);
    await signIn(tester);
    await tester.tap(find.text('Chats'));
    await settle(tester);

    await tester.tap(find.byTooltip('Chat options').first);
    await settle(tester);
    await tester.tap(find.text('Rename'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Alkanes revision');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Alkanes revision'), findsOneWidget);

    await tester.tap(find.byTooltip('Chat options').first);
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.text('Delete').last);
    await settle(tester);
    expect(find.text('Alkanes revision'), findsNothing);
    expect(await fakes.chats.fetchChats(), hasLength(2));
  });

  testWidgets('a student with no chats sees how to start', (tester) async {
    await pumpApp(tester, chats: FakeChatRepository(withSamples: false));
    await signIn(tester);
    expect(find.text('Continue studying'), findsNothing);
    await tester.tap(find.text('Chats'));
    await settle(tester);
    expect(find.text('No chats yet'), findsOneWidget);
  });
}
