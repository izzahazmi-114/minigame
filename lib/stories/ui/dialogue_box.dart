import 'package:flutter/material.dart';

import '../engine/case_data.dart';
import 'portraits.dart';
import 'story_theme.dart';

/// Names and colours for speakers who aren't suspects.
const Map<String, (String, Color)> extraSpeakers = {
  'aziz': ('Inspector Aziz', Color(0xFF5C7A99)),
  'harun': ('Tan Sri Harun', Color(0xFFB08D57)),
};

/// One line of dialogue at a time; tap to go on. Narration is in italics
/// with no portrait.
class DialogueBox extends StatelessWidget {
  const DialogueBox({
    super.key,
    required this.story,
    required this.lines,
    required this.index,
    required this.onNext,
    this.replies = const [],
    this.onReply,
  });

  final StoryCase story;
  final List<Line> lines;
  final int index;
  final VoidCallback onNext;

  /// Things the player can say. Shown on the last line, in place of the
  /// continue arrow, in the same style as the dialogue text.
  final List<String> replies;
  final ValueChanged<int>? onReply;

  (String, Color)? _speaker(String? id) {
    if (id == null) return null;
    for (final s in story.suspects) {
      if (s.id == id) return (s.name, s.color);
    }
    return story.extraSpeakers[id] ?? extraSpeakers[id] ?? (id, Colors.white54);
  }

  @override
  Widget build(BuildContext context) {
    final line = lines[index.clamp(0, lines.length - 1)];
    final who = _speaker(line.speaker);
    final size = MediaQuery.sizeOf(context);
    final portrait = size.width < 380 ? 48.0 : 64.0;
    return GestureDetector(
      key: const Key('dialogue'),
      behavior: HitTestBehavior.opaque,
      onTap: onNext,
      child: Align(
        alignment: Alignment.bottomCenter,
        // Keep clear of the phone's bottom bar / home indicator.
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 26),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: KeyedSubtree(
                key: ValueKey(index),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 0.45 * size.height),
                  child: Container(
                    key: const Key('dialogue_panel'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xEE120A0C),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: (who?.$2 ?? StoryColors.ember).withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (who != null) ...[
                          SizedBox(
                            width: portrait,
                            height: portrait,
                            child: CustomPaint(
                              painter: PortraitPainter(who.$2, line.speaker),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (who != null)
                                Text(
                                  who.$1,
                                  style: TextStyle(
                                    color: who.$2,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              if (who != null) const SizedBox(height: 4),
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Text(
                                    line.text,
                                    style: TextStyle(
                                      color: StoryColors.bone,
                                      fontSize: 17,
                                      height: 1.35,
                                      fontStyle: who == null
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (replies.isNotEmpty && index >= lines.length - 1)
                                for (var i = 0; i < replies.length; i++)
                                  GestureDetector(
                                    key: Key('reply_$i'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => onReply?.call(i),
                                    // Every reply looks the same, so no choice stands out, but each
                                    // reads as a button you can tap.
                                    child: Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(top: 6),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                      decoration: BoxDecoration(
                                        color: const Color(0x14FFFFFF),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: (who?.$2 ?? StoryColors.ember).withValues(alpha: 0.5)),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.chevron_right, size: 18, color: who?.$2 ?? StoryColors.ember),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              replies[i],
                                              style: const TextStyle(color: StoryColors.bone, fontSize: 16, height: 1.3),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                              else
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Icon(
                                    index < lines.length - 1
                                        ? Icons.play_arrow
                                        : Icons.stop,
                                    color: Colors.white38,
                                    size: 14,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
