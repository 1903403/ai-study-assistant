import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import 'chat_providers.dart';

/// A chat in a list: used on Home and in the Chats tab.
class ChatTile extends ConsumerWidget {
  const ChatTile({super.key, required this.chat, this.showMenu = false});

  final Chat chat;

  /// Shows the ⋮ menu with Rename and Delete.
  final bool showMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final time = Text(
      timeLabel(chat.updatedAt),
      style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: EdgeInsets.fromLTRB(16, 6, showMenu ? 4 : 16, 6),
        onTap: () => context.push(Routes.chat(chat.id)),
        title: Text(
          chat.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleMedium,
        ),
        subtitle: chat.preview.isEmpty
            ? null
            : Text(
                plainPreview(chat.preview),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
        leading: CircleAvatar(
          backgroundColor: scheme.secondaryContainer,
          child: Text(
            chat.title.characters.first.toUpperCase(),
            style: text.titleMedium?.copyWith(
              color: scheme.onSecondaryContainer,
            ),
          ),
        ),
        trailing: !showMenu
            ? time
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  time,
                  PopupMenuButton<Future<void> Function()>(
                    tooltip: 'Chat options',
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => _rename(context, ref),
                        child: const Text('Rename'),
                      ),
                      PopupMenuItem(
                        value: () => _delete(context, ref),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: chat.title),
    );
    if (title == null || title.isEmpty || title == chat.title) return;
    if (!context.mounted) return;
    await _run(
      context,
      ref,
      () => ref.read(chatRepositoryProvider).renameChat(chat.id, title),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this chat?'),
        content: Text('"${chat.title}" will be deleted for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      ref,
      () => ref.read(chatRepositoryProvider).deleteChat(chat.id),
    );
  }

  /// Runs a change, refreshes the list, and shows any error at the bottom.
  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() change,
  ) async {
    // Fetched first: this tile may be gone by the time the change finishes.
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await change();
      container.invalidate(chatsProvider);
    } on ChatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title});
  final String title;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename chat'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 120, // same limit as the database
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

/// Removes Markdown and LaTeX marks so a one-line preview reads cleanly.
String plainPreview(String markdown) => markdown
    .replaceAll(RegExp(r'\\[()\[\]]|[*#`]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
