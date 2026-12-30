import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../core/config/env.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/fake_chat_repository.dart';
import '../data/supabase_chat_repository.dart';
import '../domain/chat.dart';
import '../domain/chat_repository.dart';

/// Demo chats or real ones, decided in the same way as for sign-in.
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (Env.useFakeBackend) return FakeChatRepository();
  return SupabaseChatRepository(
    Supabase.instance.client,
    aiApiUrl: Env.aiApiUrl,
  );
});

/// The student's chats, most recent first. Reloaded when the user changes, so
/// one student never sees the previous one's list.
///
/// Automatic retries are off: the screen shows the error with a "Try again"
/// button instead of loading for a long time.
final chatsProvider = FutureProvider<List<Chat>>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return const [];
  return ref.watch(chatRepositoryProvider).fetchChats();
}, retry: (_, _) => null);
