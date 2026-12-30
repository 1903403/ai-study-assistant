import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/adaptive.dart';
// `deferred` keeps this screen, and the large maths renderer it uses, out of
// the first download on the web. Phones ignore it: everything is in the APK.
import 'chat_screen.dart' deferred as chat;
import 'chats_tab.dart';

/// Loads the chat screen's code the first time a chat is opened, then shows it.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.chatKey, this.hint});

  final String chatKey;
  final String? hint;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  /// Remembered for later chats, so they open without a loading frame.
  static bool _loaded = false;

  late Future<void> _loading = _load();

  Future<void> _load() async {
    if (_loaded) return;
    await chat.loadLibrary();
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _loading,
      builder: (context, snapshot) {
        if (_loaded) {
          return chat.ChatScreen(chatKey: widget.chatKey, hint: widget.hint);
        }
        return Scaffold(
          appBar: AppBar(),
          body: snapshot.hasError
              ? ChatNotice(
                  icon: Icons.cloud_off_rounded,
                  title: "Couldn't open this chat",
                  body: 'Check your internet and try again.',
                  action: 'Try again',
                  onAction: () => setState(() => _loading = _load()),
                )
              : const Center(child: AdaptiveSpinner(size: 28)),
        );
      },
    );
  }
}
