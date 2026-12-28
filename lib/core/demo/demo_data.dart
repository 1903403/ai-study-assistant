/// Realistic, invented sample data for demo mode (`--dart-define=DEMO=true`).
///
/// The public web demo has no backend, so screens show this instead.
/// Everything here is made up; no real student data.
library;

/// A recent study chat shown on the Home screen.
class DemoChat {
  const DemoChat({
    required this.title,
    required this.subject,
    required this.preview,
    required this.updatedLabel,
  });

  final String title;
  final String subject;
  final String preview;

  /// Human-friendly "last active" text, e.g. "2h ago".
  final String updatedLabel;
}

abstract final class DemoData {
  static const studentFirstName = 'Chiamaka';
  static const level = 'SS2 · Science';
  static const examGoal = 'WAEC 2027';

  /// Consecutive days studied: shown as a streak on Home.
  static const streakDays = 6;

  /// Questions answered this week, out of a weekly goal.
  static const weeklyAnswered = 42;
  static const weeklyGoal = 60;

  static const recentChats = [
    DemoChat(
      title: 'Organic chemistry: alkanes',
      subject: 'Chemistry',
      preview: 'Alkanes are saturated hydrocarbons with the general formula CₙH₂ₙ₊₂…',
      updatedLabel: '2h ago',
    ),
    DemoChat(
      title: 'Quadratic equations',
      subject: 'Mathematics',
      preview: 'Using the formula x = (−b ± √(b² − 4ac)) / 2a, we get x = 3 or x = −½.',
      updatedLabel: 'Yesterday',
    ),
    DemoChat(
      title: 'Newton\'s laws of motion',
      subject: 'Physics',
      preview: 'A 5 kg box pushed with 20 N accelerates at 4 m/s² (F = ma).',
      updatedLabel: 'Mon',
    ),
  ];
}
