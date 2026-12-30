import 'package:ai_study_assistant/core/utils/uuid.dart';
import 'package:ai_study_assistant/features/chat/data/supabase_chat_repository.dart';
import 'package:ai_study_assistant/features/chat/domain/chat.dart';
import 'package:ai_study_assistant/features/chat/presentation/chat_tile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('timeLabel uses calendar days', () {
    final now = DateTime(2026, 12, 30, 9); // a Wednesday morning
    String label(DateTime t) => timeLabel(t, now: now);
    expect(label(DateTime(2026, 12, 30, 8, 59, 30)), 'Just now');
    expect(label(DateTime(2026, 12, 30, 8, 45)), '15m ago');
    expect(label(DateTime(2026, 12, 30, 7)), '2h ago');
    expect(label(DateTime(2026, 12, 29, 23)), 'Yesterday');
    expect(label(DateTime(2026, 12, 28, 9)), 'Mon');
    expect(label(DateTime(2026, 12, 12)), '12 Dec');
  });

  test('previews drop Markdown and LaTeX marks', () {
    expect(plainPreview('**Answer:**\n\n\\(x = 3\\)'), 'Answer: x = 3');
  });

  test('newUuid makes valid, different ids', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(newUuid(), matches(pattern));
    expect(newUuid(), isNot(newUuid()));
  });

  test('chatFromRow reads a chat with and without messages', () {
    final row = {
      'id': 'c1',
      'title': 'Osmosis',
      'updated_at': '2026-12-30T08:00:00+00:00',
    };
    expect(chatFromRow(row).preview, '');
    final withMessage = chatFromRow({
      ...row,
      'messages': [
        {'content': 'Water moves'},
      ],
    });
    expect(withMessage.preview, 'Water moves');
    expect(withMessage.title, 'Osmosis');
  });
}
