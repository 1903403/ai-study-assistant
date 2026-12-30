import 'dart:async';
import 'dart:convert';

import 'package:ai_study_assistant/features/chat/data/tutor_api.dart';
import 'package:ai_study_assistant/features/chat/domain/chat.dart';
import 'package:ai_study_assistant/features/chat/domain/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const question = ChatMessage(id: 'q1', isUser: true, text: 'What is osmosis?');

/// An API whose server always gives [body], sent in the given pieces.
TutorApi api(List<String> body, {int status = 200, String? token = 'token'}) =>
    TutorApi(
      baseUrl: 'https://tutor.example/',
      getToken: () async => token,
      client: MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.fromIterable(body.map(utf8.encode)),
          status,
        ),
      ),
    );

Matcher failsWith(String message) =>
    throwsA(isA<ChatException>().having((e) => e.message, 'message', message));

void main() {
  test('streams the reply, even when lines arrive split up', () async {
    final events = await api([
      'data: {"type":"delta","te',
      'xt":"Water "}\n\ndata: {"type":"delta","text":"moves"}\n\n',
      'data: {"type":"done","remaining":7}\n\n',
    ]).ask('c1', question).toList();

    expect(
      events.whereType<ReplyDelta>().map((e) => e.text).join(),
      'Water moves',
    );
    expect((events.last as ReplyDone).remaining, 7);
  });

  test('sends the token, message id and text to the right address', () async {
    late http.BaseRequest sent;
    late String body;
    final tutor = TutorApi(
      baseUrl: 'https://tutor.example/',
      getToken: () async => 'token',
      client: MockClient.streaming((request, stream) async {
        sent = request;
        body = await stream.bytesToString();
        return http.StreamedResponse(
          Stream.value(utf8.encode('data: {"type":"done"}\n')),
          200,
        );
      }),
    );
    await tutor.ask('c1', question).drain<void>();
    expect(sent.url.toString(), 'https://tutor.example/chats/c1/messages');
    expect(sent.headers['Authorization'], 'Bearer token');
    expect(jsonDecode(body), {'id': 'q1', 'text': 'What is osmosis?'});
  });

  test('malformed lines are skipped, not crashed on', () {
    for (final line in [
      '',
      ': keep-alive',
      'data: not json',
      'data: []',
      'data: {"type":"delta","text":5}',
      'data: {"type":"surprise"}',
    ]) {
      expect(parseReplyLine(line), isNull, reason: line);
    }
  });

  test('server errors are shown in its own words', () {
    expect(
      api([
        '{"detail":"No messages left."}',
      ], status: 429).ask('c1', question).toList(),
      failsWith('No messages left.'),
    );
    expect(
      api(['data: {"type":"error","message":"Tutor is busy."}\n'])
          .ask('c1', question)
          .toList(),
      failsWith('Tutor is busy.'),
    );
  });

  test('an HTML error page becomes a friendly message', () {
    expect(errorMessage('<html>Bad gateway</html>'), contains('unavailable'));
  });

  test('a reply cut off part-way is an error', () {
    expect(
      api(['data: {"type":"delta","text":"Wat"}\n'])
          .ask('c1', question)
          .toList(),
      failsWith(ChatException.offline.message),
    );
  });

  test('signed-out students are asked to sign in', () {
    expect(
      api([], token: null).ask('c1', question).toList(),
      failsWith('Please sign in again.'),
    );
  });

  test('cancelling closes the connection straight away', () async {
    final aborted = Completer<void>();
    final tutor = TutorApi(
      baseUrl: 'https://tutor.example',
      getToken: () async => 'token',
      client: MockClient.streaming((request, _) async {
        unawaited(
          (request as http.Abortable).abortTrigger!.then(
            (_) => aborted.complete(),
          ),
        );
        // A reply that starts and then never continues.
        final body = StreamController<List<int>>()
          ..add(utf8.encode('data: {"type":"delta","text":"Hi"}\n'));
        return http.StreamedResponse(body.stream, 200);
      }),
    );
    final first = Completer<void>();
    final reply = tutor.ask('c1', question).listen((_) => first.complete());
    await first.future;
    await reply.cancel();
    await aborted.future.timeout(const Duration(seconds: 1));
  });
}
