import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/adaptive.dart';
import '../domain/chat_repository.dart';
import 'chat_providers.dart';
import 'chat_tile.dart';

/// The Chats tab: every conversation, newest first.
class ChatsTab extends ConsumerWidget {
  const ChatsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final chats = ref.watch(chatsProvider);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  children: [
                    Expanded(child: Text('Chats', style: text.headlineLarge)),
                    IconButton.filled(
                      tooltip: 'New chat',
                      icon: const Icon(Icons.add_rounded),
                      onPressed: () => context.push(Routes.newChat),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (chats) {
                  // Keep showing the list while it refreshes.
                  AsyncValue(:final value?) when value.isNotEmpty =>
                    RefreshIndicator(
                      onRefresh: () => ref
                          .refresh(chatsProvider.future)
                          .then((_) {}, onError: (_) {}),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                        itemCount: value.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) =>
                            ChatTile(chat: value[i], showMenu: true),
                      ),
                    ),
                  AsyncError(:final error) => ChatNotice(
                    icon: Icons.cloud_off_rounded,
                    title: "Couldn't load your chats",
                    body: error is ChatException
                        ? error.message
                        : 'Something went wrong.',
                    action: 'Try again',
                    onAction: () => ref.invalidate(chatsProvider),
                  ),
                  AsyncData() => ChatNotice(
                    icon: AppIcons.chat(context),
                    title: 'No chats yet',
                    body: 'Ask about any topic, or bring a problem to solve.',
                    action: 'Ask your tutor',
                    onAction: () => context.push(Routes.newChat),
                  ),
                  _ => const Center(child: AdaptiveSpinner(size: 28)),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A centred message with a button, for empty and error screens.
class ChatNotice extends StatelessWidget {
  const ChatNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(icon, size: 52, color: scheme.secondary),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: text.headlineSmall),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            // The theme makes buttons full width; keep this one compact.
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(180, 52)),
              onPressed: onAction,
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}
