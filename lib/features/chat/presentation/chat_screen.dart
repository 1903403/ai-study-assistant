import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gpt_markdown/gpt_markdown.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/adaptive.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'chat_providers.dart';
import 'chats_tab.dart';

/// A conversation with the tutor.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key, required this.chatKey, this.hint});

  /// A chat id, or [ChatController.newKey].
  final String chatKey;

  /// Text shown in the empty message box, e.g. "Type the problem…".
  final String? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(chatControllerProvider(chatKey));
    final controller = ref.read(chatControllerProvider(chatKey).notifier);
    final title = ref
        .watch(chatsProvider)
        .value
        ?.where((c) => c.id == chatKey)
        .firstOrNull
        ?.title;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(AppIcons.back(context)),
          // After a page refresh on the web there is nothing to go back to.
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        title: Text(title ?? 'Your tutor', overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(
                  child: switch (state) {
                    ChatState(loading: true) => const Center(
                      child: AdaptiveSpinner(size: 28),
                    ),
                    ChatState(:final loadError?) => ChatNotice(
                      icon: Icons.cloud_off_rounded,
                      title: "Couldn't open this chat",
                      body: loadError,
                      action: 'Try again',
                      onAction: controller.load,
                    ),
                    ChatState(messages: []) => _Suggestions(
                      onPick: controller.send,
                    ),
                    _ => _MessageList(state: state, onRetry: controller.retry),
                  },
                ),
                if (state.loadError == null)
                  _Composer(
                    hint: hint ?? 'Ask anything…',
                    enabled: !state.loading,
                    replying: state.replying,
                    remaining: state.remaining,
                    onSend: controller.send,
                    onStop: controller.stop,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown in a new chat: a greeting and a few questions to tap.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onPick});
  final ValueChanged<String> onPick;

  static const _questions = [
    'Explain photosynthesis',
    'Solve a quadratic equation',
    "What is Newton's second law?",
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'What are we studying?',
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask a question, or start with one of these.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final q in _questions)
                  ActionChip(label: Text(q), onPressed: () => onPick(q)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The conversation, plus the reply being written or an error at the end.
class _MessageList extends StatelessWidget {
  const _MessageList({required this.state, required this.onRetry});

  final ChatState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      for (final m in state.messages) _Bubble(key: ValueKey(m.id), message: m),
      if (state.replying)
        state.draft.isEmpty
            ? _Thinking(slow: state.slow)
            : _TutorText(text: state.draft),
      if (state.sendError case final error?)
        _SendError(message: error, onRetry: onRetry),
    ];
    // `reverse` starts at the bottom and stays there as the reply grows,
    // unless the student scrolls up to read something.
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (_, i) => items[items.length - 1 - i],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (!message.isUser) return _TutorText(text: message.text);
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(6),
          ),
        ),
        child: SelectableText(
          message.text,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: scheme.onPrimary),
        ),
      ),
    );
  }
}

/// The tutor's words, with Markdown and maths, on a full-width card so
/// equations have room.
class _TutorText extends StatelessWidget {
  const _TutorText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: SelectionArea(
            child: GptMarkdown(
              text,
              style: Theme.of(context).textTheme.bodyLarge,
              // Never download images named in AI text: the address could be
              // used to leak what the student wrote.
              imageBuilder: (_, _, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown between sending a question and the first word of the reply.
class _Thinking extends StatelessWidget {
  const _Thinking({required this.slow});
  final bool slow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        const SizedBox(width: 8),
        const AdaptiveSpinner(size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            slow
                ? 'Waking up your tutor… this can take about a minute.'
                : 'Thinking…',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _SendError extends StatelessWidget {
  const _SendError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.error_outline_rounded, size: 20, color: scheme.error),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.error),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}

/// The message box, with a Send button that becomes Stop during a reply.
class _Composer extends StatefulWidget {
  const _Composer({
    required this.hint,
    required this.enabled,
    required this.replying,
    required this.remaining,
    required this.onSend,
    required this.onStop,
  });

  final String hint;
  final bool enabled;
  final bool replying;
  final int? remaining;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (!widget.enabled || widget.replying || _text.text.trim().isEmpty) return;
    widget.onSend(_text.text);
    _text.clear();
  }

  /// With a real keyboard, Enter sends and Shift+Enter starts a new line.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final isEnter = event.logicalKey == LogicalKeyboardKey.enter;
    if (!isEnter || HardwareKeyboard.instance.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _send();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final left = widget.remaining;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Focus(
                  onKeyEvent: _onKey,
                  child: TextField(
                    controller: _text,
                    enabled: widget.enabled,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 4000, // same limit as the server
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      counterText: '', // hide "0/4000"
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                tooltip: widget.replying ? 'Stop' : 'Send',
                style: IconButton.styleFrom(fixedSize: const Size(56, 56)),
                icon: Icon(
                  widget.replying
                      ? Icons.stop_rounded
                      : Icons.arrow_upward_rounded,
                ),
                onPressed: widget.replying
                    ? widget.onStop
                    : (widget.enabled ? _send : null),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            left != null && left <= 5
                ? '$left ${left == 1 ? 'message' : 'messages'} left today'
                : "Studia can make mistakes. Don't share private details.",
            textAlign: TextAlign.center,
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
