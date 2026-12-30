import 'chat.dart';

/// Everything the chat screens need, whether the data is real or a demo.
///
/// Methods throw [ChatException] with a message that can be shown as it is.
abstract interface class ChatRepository {
  /// The student's chats, most recent first.
  Future<List<Chat>> fetchChats();

  Future<Chat> createChat();

  Future<void> renameChat(String chatId, String title);

  /// Deletes the chat and all its messages.
  Future<void> deleteChat(String chatId);

  /// The chat's messages, oldest first.
  Future<List<ChatMessage>> fetchMessages(String chatId);

  /// Sends [question] and streams the tutor's reply.
  ///
  /// Cancelling the subscription stops the tutor. Sending the same message
  /// again after an error is safe: its id stops it being saved twice.
  Stream<ReplyEvent> ask(String chatId, ChatMessage question);

  /// Gently wakes the AI server, which sleeps when nobody is using it, so the
  /// first question is answered sooner. Never throws.
  Future<void> wakeTutor();
}

/// User-facing chat error.
class ChatException implements Exception {
  const ChatException(this.message);
  final String message;

  static const offline = ChatException(
    "Can't connect. Check your internet and try again.",
  );

  @override
  String toString() => 'ChatException: $message';
}
