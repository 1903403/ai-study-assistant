import '../domain/chat.dart';
import '../domain/chat_repository.dart';

/// In-memory chats for demo mode and tests, with a scripted "tutor".
///
/// The content is invented and typed out word by word, so the demo feels like
/// the real thing without a server or an AI key.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    this.wordDelay = const Duration(milliseconds: 35),
    bool withSamples = true,
  }) {
    if (withSamples) _addSamples();
  }

  /// Pause between words, so the reply appears to be typed.
  final Duration wordDelay;

  /// Test helper: when set, the next question fails with this error.
  ChatException? nextError;

  final _chats = <String, Chat>{};
  final _messages = <String, List<ChatMessage>>{};
  int _nextId = 1;
  int _remaining = 30;

  String _id(String kind) => '$kind-${_nextId++}';

  void _addSamples() {
    void add(String title, Duration age, String question, String answer) {
      final id = _id('demo');
      _chats[id] = Chat(
        id: id,
        title: title,
        updatedAt: DateTime.now().subtract(age),
        preview: answer,
      );
      _messages[id] = [
        ChatMessage(id: _id('m'), isUser: true, text: question),
        ChatMessage(id: _id('m'), isUser: false, text: answer),
      ];
    }

    add(
      'Organic chemistry: alkanes',
      const Duration(hours: 2),
      'What are alkanes?',
      'Alkanes are **saturated hydrocarbons**: they contain only carbon and '
          'hydrogen, joined by single bonds.\n\n'
          r'Their general formula is \(C_nH_{2n+2}\).'
          '\n\n- Methane: '
          r'\(CH_4\)'
          ' (the main part of natural gas)\n- Ethane: '
          r'\(C_2H_6\)'
          '\n- Propane: '
          r'\(C_3H_8\)'
          ' (found in cooking gas)\n\n'
          '**Quick check:** what is the formula of butane, with 4 carbons?',
    );
    add(
      'Quadratic equations',
      const Duration(days: 1),
      'Solve 2x² − 5x − 3 = 0',
      _quadratic,
    );
    add(
      "Newton's laws of motion",
      const Duration(days: 3),
      'A 5 kg box is pushed with 20 N. What is its acceleration?',
      _newton,
    );
  }

  static const _quadratic =
      r'Use the quadratic formula with \(a = 2\), \(b = -5\), \(c = -3\).'
      '\n\n'
      r'\[x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}\]'
      '\n\n**1. Work out the part under the root**\n\n'
      r'\[(-5)^2 - 4(2)(-3) = 25 + 24 = 49\]'
      '\n\n**2. Substitute**\n\n'
      r'\[x = \frac{5 \pm 7}{4}\]'
      '\n\n'
      r'**Answer:** \(x = 3\) or \(x = -\frac{1}{2}\)';

  static const _newton =
      "This is Newton's second law: force = mass × acceleration.\n\n"
      '**1. Rearrange for acceleration**\n\n'
      r'\[a = \frac{F}{m}\]'
      '\n\n**2. Put the numbers in**\n\n'
      r'\[a = \frac{20}{5} = 4\]'
      '\n\n'
      r'**Answer:** \(4\ \text{m/s}^2\), if there is no friction.';

  static const _photosynthesis =
      'Photosynthesis is how green plants **make their own food** using '
      'sunlight.\n\n'
      r'\[6CO_2 + 6H_2O \rightarrow C_6H_{12}O_6 + 6O_2\]'
      '\n\n1. The leaf takes in carbon dioxide from the air.\n'
      '2. The roots supply water.\n'
      '3. Chlorophyll traps energy from sunlight.\n'
      '4. The plant makes glucose and gives out oxygen.\n\n'
      'Think of a cassava plant: it stores that glucose as starch in its '
      'roots, which is what becomes garri.\n\n'
      '**Quick check:** why do most leaves look green?';

  static const _default =
      "Good question! This is the **demo version** of Studia, so I can't "
      'reach the real AI tutor here.\n\n'
      'In the full app I would explain this at your level, step by step, and '
      'remember it for the rest of our chat.\n\nTry one of these to see a '
      'sample answer:\n\n- Explain photosynthesis\n- Solve a quadratic '
      "equation\n- What is Newton's second law?";

  static String _replyTo(String question) {
    final q = question.toLowerCase();
    if (q.contains('photosynth')) return _photosynthesis;
    if (q.contains('quadratic') || q.contains('x²')) return _quadratic;
    if (q.contains('newton') || q.contains('force')) return _newton;
    return _default;
  }

  @override
  Future<List<Chat>> fetchChats() async =>
      _chats.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<Chat> createChat() async {
    final chat = Chat(
      id: _id('chat'),
      title: 'New chat',
      updatedAt: DateTime.now(),
    );
    _chats[chat.id] = chat;
    _messages[chat.id] = [];
    return chat;
  }

  @override
  Future<void> renameChat(String chatId, String title) async =>
      _chats[chatId] = _chats[chatId]!.copyWith(title: title);

  @override
  Future<void> deleteChat(String chatId) async {
    _chats.remove(chatId);
    _messages.remove(chatId);
  }

  @override
  Future<List<ChatMessage>> fetchMessages(String chatId) async {
    final messages = _messages[chatId];
    // Happens in the demo if the page is refreshed inside a chat.
    if (messages == null) {
      throw const ChatException('This chat no longer exists.');
    }
    return List.of(messages);
  }

  @override
  Stream<ReplyEvent> ask(String chatId, ChatMessage question) async* {
    final messages = _messages[chatId]!;
    if (!messages.any((m) => m.id == question.id)) {
      if (messages.isEmpty) {
        await renameChat(chatId, question.text.split('\n').first);
      }
      messages.add(question);
    }
    await Future<void>.delayed(wordDelay * 15); // "thinking"
    if (nextError case final error?) {
      nextError = null;
      throw error;
    }

    final reply = _replyTo(question.text);
    // Like the real server, a stopped reply keeps what was written so far.
    var written = '';
    try {
      for (final word in reply.split(' ')) {
        final piece = written.isEmpty ? word : ' $word';
        written += piece;
        yield ReplyDelta(piece);
        await Future<void>.delayed(wordDelay);
      }
      yield ReplyDone(remaining: --_remaining);
    } finally {
      final chat = _chats[chatId]; // null if deleted meanwhile
      if (written.isNotEmpty && chat != null) {
        messages.add(ChatMessage(id: _id('m'), isUser: false, text: written));
        _chats[chatId] = chat.copyWith(
          preview: written,
          updatedAt: DateTime.now(),
        );
      }
    }
  }

  @override
  Future<void> wakeTutor() async {}
}
