import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/chat.dart';
import '../domain/chat_repository.dart';

/// Talks to our Python AI service (see `backend/app/chat.py`).
class TutorApi {
  TutorApi({
    required String baseUrl,
    required this.getToken,
    http.Client? client,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;

  /// Returns the student's current login token, or null if signed out.
  final Future<String?> Function() getToken;

  /// Generous, because a sleeping server takes about a minute to start.
  static const _timeout = Duration(seconds: 100);

  /// Sends a question and streams the reply.
  ///
  /// This uses a StreamController instead of an `async*` function because an
  /// `async*` function only notices it was cancelled at its next `yield`.
  /// Here, pressing Stop closes the connection immediately.
  Stream<ReplyEvent> ask(String chatId, ChatMessage question) {
    final abort = Completer<void>();
    late final StreamController<ReplyEvent> controller;
    controller = StreamController(
      onListen: () async {
        try {
          await _send(chatId, question, abort.future, controller);
        } on ChatException catch (e) {
          if (!controller.isClosed) controller.addError(e);
        } on http.ClientException {
          // Also thrown by our own abort, when nobody is listening any more.
          if (!controller.isClosed) controller.addError(ChatException.offline);
        } on TimeoutException {
          if (!abort.isCompleted) abort.complete();
          if (!controller.isClosed) {
            controller.addError(
              const ChatException('Your tutor took too long. Try again.'),
            );
          }
        } catch (_) {
          if (!controller.isClosed) {
            controller.addError(
              const ChatException('Something went wrong. Please try again.'),
            );
          }
        } finally {
          if (!controller.isClosed) unawaited(controller.close());
        }
      },
      onCancel: () {
        if (!abort.isCompleted) abort.complete();
      },
    );
    return controller.stream;
  }

  Future<void> _send(
    String chatId,
    ChatMessage question,
    Future<void> abort,
    StreamController<ReplyEvent> out,
  ) async {
    if (_baseUrl.isEmpty) {
      throw const ChatException("The tutor isn't connected yet.");
    }
    final token = await getToken();
    if (token == null) throw const ChatException('Please sign in again.');

    final request =
        http.AbortableRequest(
            'POST',
            Uri.parse('$_baseUrl/chats/$chatId/messages'),
            abortTrigger: abort,
          )
          ..headers['Authorization'] = 'Bearer $token'
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({'id': question.id, 'text': question.text});

    final response = await _client.send(request).timeout(_timeout);
    if (response.statusCode != 200) {
      throw ChatException(errorMessage(await response.stream.bytesToString()));
    }

    var finished = false;
    final lines = response.stream
        .timeout(_timeout)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (out.isClosed || !out.hasListener) return;
      final event = parseReplyLine(line);
      if (event == null) continue;
      out.add(event);
      finished = event is ReplyDone;
      if (finished) break;
    }
    if (!finished) throw ChatException.offline; // cut off part-way
  }

  /// Wakes the server. Failing is fine: the real request reports problems.
  Future<void> wake() async {
    if (_baseUrl.isEmpty) return;
    try {
      await _client.get(Uri.parse('$_baseUrl/health')).timeout(_timeout);
    } catch (_) {}
  }
}

/// Reads one line of the reply stream, e.g. `data: {"type":"delta",...}`.
///
/// Anything unexpected returns null and is skipped, so malformed data can
/// never crash the app. Throws [ChatException] if the server reports an error.
ReplyEvent? parseReplyLine(String line) {
  if (!line.startsWith('data:')) return null;
  final Object? json;
  try {
    json = jsonDecode(line.substring(5));
  } on FormatException {
    return null;
  }
  return switch (json) {
    {'type': 'delta', 'text': final String text} => ReplyDelta(text),
    {'type': 'done', 'remaining': final int left} => ReplyDone(remaining: left),
    {'type': 'done'} => const ReplyDone(),
    {'type': 'error', 'message': final String message} => throw ChatException(
      message,
    ),
    _ => null,
  };
}

/// The friendly message from an error response, which looks like
/// `{"detail": "You've used all 30 messages…"}`.
String errorMessage(String body) {
  try {
    if (jsonDecode(body) case {'detail': final String detail}) return detail;
  } on FormatException {
    // Not JSON, e.g. an HTML error page from the host.
  }
  return 'Your tutor is unavailable right now. Try again in a minute.';
}
