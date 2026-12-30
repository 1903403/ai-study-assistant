import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/uuid.dart';
import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import 'chat_providers.dart';

/// Everything the chat screen shows.
class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = false,
    this.loadError,
    this.replying = false,
    this.draft = '',
    this.slow = false,
    this.sendError,
    this.remaining,
  });

  final List<ChatMessage> messages;

  /// True while an existing chat is being opened.
  final bool loading;
  final String? loadError;

  /// True from pressing Send until the reply ends.
  final bool replying;

  /// The reply so far, while it is being written.
  final String draft;

  /// True when the reply hasn't started after a few seconds, which usually
  /// means the free server is waking up.
  final bool slow;

  /// Why the last question failed, or null.
  final String? sendError;

  /// Messages left today, once the server has told us.
  final int? remaining;

  /// [loadError] and [sendError] are cleared unless passed in, because every
  /// new action makes the old error out of date.
  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    String? loadError,
    bool? replying,
    String? draft,
    bool? slow,
    String? sendError,
    int? remaining,
  }) => ChatState(
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    loadError: loadError,
    replying: replying ?? this.replying,
    draft: draft ?? this.draft,
    slow: slow ?? this.slow,
    sendError: sendError,
    remaining: remaining ?? this.remaining,
  );
}

/// Runs one open chat: loading it, sending questions, and collecting replies.
class ChatController extends Notifier<ChatState> {
  ChatController(this.chatKey);

  /// The chat's id, or "new" for a chat that isn't saved yet.
  final String chatKey;

  static const newKey = 'new';

  /// How long to wait before telling the student the tutor is waking up.
  static const slowAfter = Duration(seconds: 4);

  String? _chatId;
  StreamSubscription<ReplyEvent>? _reply;
  Timer? _slowTimer;

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  @override
  ChatState build() {
    ref.onDispose(() {
      // Leaving the screen stops the tutor; the server keeps what it wrote.
      _slowTimer?.cancel();
      _reply?.cancel();
    });
    unawaited(_repo.wakeTutor());
    if (chatKey == newKey) return const ChatState();
    _chatId = chatKey;
    unawaited(Future.microtask(load));
    return const ChatState(loading: true);
  }

  /// Loads the saved messages. Also used by the "Try again" button.
  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(loading: true);
    try {
      final messages = await _repo.fetchMessages(_chatId!);
      if (ref.mounted) {
        state = state.copyWith(messages: messages, loading: false);
      }
    } on ChatException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(loading: false, loadError: e.message);
      }
    }
  }

  Future<void> send(String text) async {
    final question = text.trim();
    if (question.isEmpty || state.replying || state.loading) return;
    // Show the question at once instead of waiting for the server.
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(id: newUuid(), isUser: true, text: question),
      ],
    );
    await _ask();
  }

  /// Sends the last question again after an error.
  Future<void> retry() async {
    if (state.replying || state.sendError == null) return;
    await _ask();
  }

  Future<void> _ask() async {
    final question = state.messages.last;
    state = state.copyWith(replying: true, draft: '', slow: false);
    _slowTimer = Timer(slowAfter, () => state = state.copyWith(slow: true));
    try {
      // A new chat is only created now, so opening the screen and leaving
      // doesn't fill the list with empty chats.
      _chatId ??= (await _repo.createChat()).id;
    } on ChatException catch (e) {
      if (ref.mounted) _finish(error: e.message);
      return;
    }
    // The student may have left or pressed Stop while the chat was created.
    if (!ref.mounted || !state.replying) return;

    _reply = _repo.ask(_chatId!, question).listen(
      (event) {
        switch (event) {
          case ReplyDelta(:final text):
            _slowTimer?.cancel();
            state = state.copyWith(draft: state.draft + text, slow: false);
          case ReplyDone(:final remaining):
            _finish(remaining: remaining);
        }
      },
      onError: (Object e) => _finish(
        error: e is ChatException
            ? e.message
            : 'Something went wrong. Please try again.',
      ),
    );
  }

  /// The Stop button: keeps whatever has been written so far.
  void stop() {
    if (!state.replying) return;
    // Nothing written yet: offer to send the question again.
    _finish(error: state.draft.isEmpty ? 'Stopped.' : null);
  }

  void _finish({String? error, int? remaining}) {
    _slowTimer?.cancel();
    unawaited(_reply?.cancel());
    _reply = null;
    final draft = state.draft.trim();
    state = state.copyWith(
      messages: [
        ...state.messages,
        // After an error the half-finished answer is dropped, because trying
        // again brings back the full one.
        if (error == null && draft.isNotEmpty)
          ChatMessage(id: newUuid(), isUser: false, text: draft),
      ],
      replying: false,
      draft: '',
      slow: false,
      sendError: error,
      remaining: remaining,
    );
    ref.invalidate(chatsProvider); // title, preview and order have changed
  }
}

/// One controller per open chat, thrown away when its screen closes.
final chatControllerProvider = NotifierProvider.autoDispose
    .family<ChatController, ChatState, String>(ChatController.new);
