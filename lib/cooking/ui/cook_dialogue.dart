import 'package:flutter/material.dart';

import '../art/portraits.dart';
import '../engine/cook_data.dart';
import 'cook_theme.dart';

/// One line at a time at the bottom of the screen, with the speaker's warm
/// portrait. Tap anywhere to go on.
class CookDialogueBox extends StatelessWidget {
  const CookDialogueBox({super.key, required this.lines, required this.index, required this.onNext});

  final List<Line> lines;
  final int index;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final line = lines[index.clamp(0, lines.length - 1)];
    final (name, color) = speakerInfo[line.speaker]!;
    final narrator = line.speaker == Speaker.narrator;
    final portrait = MediaQuery.sizeOf(context).width < 380 ? 52.0 : 64.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onNext,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          top: false,
          child: Container(
            key: const Key('cook_dialogue'),
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.all(14),
            constraints: const BoxConstraints(maxWidth: 560),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.35), width: 2),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!narrator) ...[
                  SizedBox(width: portrait, height: portrait, child: CustomPaint(painter: CookPortraitPainter(line.speaker))),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!narrator) Text(name, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
                      Text(
                        line.text,
                        style: TextStyle(color: CookColors.ink, fontSize: 17, height: 1.35, fontStyle: narrator ? FontStyle.italic : FontStyle.normal),
                      ),
                      const Align(alignment: Alignment.centerRight, child: Icon(Icons.keyboard_arrow_down_rounded, color: CookColors.wood)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
