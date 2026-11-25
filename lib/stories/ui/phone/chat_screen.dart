import 'package:flutter/material.dart';

import '../../../services/sound.dart';
import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';
import '../../engine/story_runner.dart';
import 'phone_frame.dart';

/// One conversation: bubbles, then the questions you can ask. Suspects
/// show their patience; at zero they stop replying.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.runner, required this.contactId});

  final StoryRunner runner;
  final String contactId;

  static const String silencedLine = 'Talk to my lawyer, Inspector.';

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  StoryRunner get r => widget.runner;
  final ScrollController _scroll = ScrollController();

  /// Evidence the last answer gave, shown under the chat.
  List<Evidence> _found = const [];

  @override
  void initState() {
    super.initState();
    r.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => r.markRead(widget.contactId));
  }

  @override
  void dispose() {
    r.removeListener(_changed);
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      r.markRead(widget.contactId);
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _ask(ChatQuestion q) {
    Sound.play(Sfx.msgSent, volume: 0.5);
    final out = r.ask(q.id);
    Sound.play(out.silenced ? Sfx.error : Sfx.msgPing, volume: 0.5);
    setState(() => _found = out.found);
  }

  @override
  Widget build(BuildContext context) {
    final c = r.contact(widget.contactId);
    final suspect = c?.kind == ContactKind.suspect;
    final closed = r.isClosed(widget.contactId);
    final silenced = r.isSilenced(widget.contactId) && !closed;
    final questions = r.availableQuestions(widget.contactId);
    return PhoneFrame(
      time: phoneTime(r),
      title: c?.name ?? widget.contactId,
      trailing: suspect && !closed ? _Patience(left: r.patience(widget.contactId)) : null,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                for (final e in r.chatEntries(widget.contactId)) ..._bubblesFor(e),
                if (silenced) const _Banner(ChatScreen.silencedLine),
              ],
            ),
          ),
          if (_found.isNotEmpty)
            Container(
              width: double.infinity,
              color: const Color(0x332F6FED),
              padding: const EdgeInsets.all(8),
              child: Text('📓 Added to notebook: ${_found.map((e) => e.name).join(', ')}', style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w700)),
            ),
          if (closed)
            Container(
              key: const Key('chat_closed'),
              width: double.infinity,
              color: PhoneColors.bar,
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 16),
              child: const Text('This chat has ended.', textAlign: TextAlign.center, style: TextStyle(color: PhoneColors.dim)),
            )
          else if (!silenced)
            Container(
              color: PhoneColors.bar,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: questions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Nothing to ask right now. Find more evidence.', style: TextStyle(color: PhoneColors.dim)),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final q in questions)
                          // A chip that wraps long questions instead of cutting them off.
                          Material(
                            color: const Color(0xFF263A66),
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              key: Key('ask_${q.id}'),
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _ask(q),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                child: Text(q.text, style: const TextStyle(color: PhoneColors.text, fontSize: 14)),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }

  List<Widget> _bubblesFor(String entry) {
    if (entry.startsWith('q:')) {
      final q = r.question(entry.substring(2));
      if (q == null) return const [];
      return [_Bubble(q.text, mine: true), for (final l in q.reply) _Bubble(l.text, mine: false)];
    }
    final m = r.message(entry.substring(2));
    if (m == null) return const [];
    final a = m.attach;
    return [_Bubble(m.text, mine: false, attachment: a == null ? null : r.story.ev(a).name)];
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {required this.mine, this.attachment});

  final String text;
  final bool mine;
  final String? attachment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: mine ? PhoneColors.mine : PhoneColors.theirs,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (attachment != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.attachment, color: PhoneColors.dim, size: 16),
                    const SizedBox(width: 4),
                    Flexible(child: Text(attachment!, style: const TextStyle(color: PhoneColors.dim, fontStyle: FontStyle.italic))),
                  ],
                ),
              ),
            Text(text, style: const TextStyle(color: PhoneColors.text, fontSize: 15, height: 1.3)),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0x33E5484D), borderRadius: BorderRadius.circular(12)),
    child: Column(
      children: [
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('They have stopped replying. New evidence about them may change their mind.', textAlign: TextAlign.center, style: TextStyle(color: PhoneColors.dim, fontSize: 12)),
      ],
    ),
  );
}

/// Three dots: filled for patience left.
class _Patience extends StatelessWidget {
  const _Patience({required this.left});
  final int left;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('patience'),
    padding: const EdgeInsets.only(right: 12),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < StoryRunner.startPatience; i++)
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(shape: BoxShape.circle, color: i < left ? PhoneColors.alert : const Color(0x44FFFFFF)),
          ),
      ],
    ),
  );
}
