/// One conversation in the chat list.
class Chat {
  const Chat({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.preview = '',
  });

  final String id;
  final String title;

  /// The start of the latest message, shown under the title.
  final String preview;
  final DateTime updatedAt;

  Chat copyWith({String? title, String? preview, DateTime? updatedAt}) => Chat(
    id: id,
    title: title ?? this.title,
    preview: preview ?? this.preview,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// One question or answer.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
  });

  final String id;

  /// True for the student's messages, false for the tutor's.
  final bool isUser;
  final String text;
}

/// What arrives while the tutor is replying.
///
/// `sealed` means these are the only kinds, so a `switch` over them is checked
/// by the compiler.
sealed class ReplyEvent {
  const ReplyEvent();
}

/// The next piece of the answer.
class ReplyDelta extends ReplyEvent {
  const ReplyDelta(this.text);
  final String text;
}

/// The answer is complete. [remaining] is how many messages are left today,
/// or null if the server didn't say.
class ReplyDone extends ReplyEvent {
  const ReplyDone({this.remaining});
  final int? remaining;
}

/// "Just now", "5m ago", "2h ago", "Yesterday", "Mon" or "12 Dec".
String timeLabel(DateTime time, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final t = time.toLocal();
  final age = n.difference(t);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes}m ago';
  // Compare calendar days, not hours: 11pm last night is "Yesterday".
  final days = DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  if (days < 1) return '${age.inHours}h ago';
  if (days == 1) return 'Yesterday';
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  if (days < 7) return weekdays[t.weekday - 1];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${t.day} ${months[t.month - 1]}';
}
