/// Realistic, invented sample data for demo mode (`--dart-define=DEMO=true`).
///
/// The public web demo has no backend, so screens show this instead.
/// Everything here is made up; no real student data.
library;

abstract final class DemoData {
  static const examGoal = 'WAEC 2027';

  /// Consecutive days studied: shown as a streak on Home.
  static const streakDays = 6;

  /// Questions answered this week, out of a weekly goal.
  static const weeklyAnswered = 42;
  static const weeklyGoal = 60;
}
