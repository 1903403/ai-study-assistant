import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import 'tutor_api.dart';

/// The real [ChatRepository].
///
/// Listing, renaming and deleting go straight to Supabase, where Row Level
/// Security limits every query to the signed-in student. Only asking a
/// question goes through the Python service, because that needs the AI key.
class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client, {required String aiApiUrl}) {
    _tutor = TutorApi(
      baseUrl: aiApiUrl,
      getToken: () async {
        // Tokens last an hour; refresh first if this one has run out.
        final session = _client.auth.currentSession;
        if (session == null || !session.isExpired) return session?.accessToken;
        try {
          return (await _client.auth.refreshSession()).session?.accessToken;
        } on sb.AuthRetryableFetchException {
          throw ChatException.offline;
        } on sb.AuthException {
          return null;
        }
      },
    );
  }

  final sb.SupabaseClient _client;
  late final TutorApi _tutor;

  @override
  Future<List<Chat>> fetchChats() => _guard('load your chats', () async {
    final rows = await _client
        .from('chats')
        // Also fetch each chat's newest message, for the preview.
        .select('id, title, updated_at, messages(content)')
        .order('updated_at')
        .order('seq', referencedTable: 'messages')
        .limit(1, referencedTable: 'messages')
        .limit(100);
    return rows.map(chatFromRow).toList();
  });

  @override
  Future<Chat> createChat() => _guard('start a chat', () async {
    final row = await _client
        .from('chats')
        .insert(<String, dynamic>{})
        .select('id, title, updated_at')
        .single();
    return chatFromRow(row);
  });

  @override
  Future<void> renameChat(String chatId, String title) => _guard(
    'rename this chat',
    () => _client.from('chats').update({'title': title}).eq('id', chatId),
  );

  @override
  Future<void> deleteChat(String chatId) => _guard(
    'delete this chat',
    () => _client.from('chats').delete().eq('id', chatId),
  );

  @override
  Future<List<ChatMessage>> fetchMessages(String chatId) =>
      _guard('open this chat', () async {
        // Newest 200, then flipped so the oldest comes first.
        final rows = await _client
            .from('messages')
            .select('id, role, content')
            .eq('chat_id', chatId)
            .order('seq')
            .limit(200);
        return [
          for (final r in rows.reversed)
            ChatMessage(
              id: r['id'] as String,
              isUser: r['role'] == 'user',
              text: r['content'] as String,
            ),
        ];
      });

  @override
  Stream<ReplyEvent> ask(String chatId, ChatMessage question) =>
      _tutor.ask(chatId, question);

  @override
  Future<void> wakeTutor() => _tutor.wake();

  /// Turns technical errors into a sentence a student understands.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    try {
      return await run();
    } on sb.PostgrestException {
      // The database answered, but refused.
      throw ChatException("Couldn't $action. Please try again.");
    } on sb.AuthException {
      throw ChatException("Couldn't $action. Please sign in again.");
    } catch (_) {
      throw ChatException.offline;
    }
  }
}

/// Converts a row of the `chats` table.
Chat chatFromRow(Map<String, dynamic> row) {
  final messages = row['messages'] as List? ?? const [];
  return Chat(
    id: row['id'] as String,
    title: row['title'] as String,
    updatedAt: DateTime.parse(row['updated_at'] as String),
    preview: messages.isEmpty
        ? ''
        : (messages.first as Map)['content'] as String? ?? '',
  );
}
