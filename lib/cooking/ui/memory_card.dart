import 'package:flutter/material.dart';

import '../engine/cook_data.dart';
import 'cook_theme.dart';

/// A "remember when…" moment: an old sepia photo with Nenek telling the
/// story underneath, one line per tap.
class MemoryCard extends StatefulWidget {
  const MemoryCard({super.key, required this.beat, required this.paint, required this.onDone});

  final MemoryBeat beat;
  final MemoryPainter paint;
  final VoidCallback onDone;

  @override
  State<MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends State<MemoryCard> {
  int _line = 0;

  void _next() {
    if (_line + 1 < widget.beat.lines.length) {
      setState(() => _line++);
    } else {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.beat.lines[_line];
    return GestureDetector(
      key: const Key('memory_card'),
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFBF3E4),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 14, offset: Offset(0, 6))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Remember when…', style: TextStyle(color: CookColors.ink.withValues(alpha: 0.6), fontStyle: FontStyle.italic)),
                  const SizedBox(height: 4),
                  Text(widget.beat.title, textAlign: TextAlign.center, style: const TextStyle(color: CookColors.ink, fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          0.39, 0.77, 0.19, 0, 0, //
                          0.35, 0.69, 0.17, 0, 0,
                          0.27, 0.53, 0.13, 0, 0,
                          0, 0, 0, 1, 0,
                        ]),
                        child: CustomPaint(painter: _MemoryPainter(widget.paint, widget.beat.sceneId)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(line.text, textAlign: TextAlign.center, style: const TextStyle(color: CookColors.ink, fontSize: 17, height: 1.4)),
                  const SizedBox(height: 6),
                  Text('${_line + 1} / ${widget.beat.lines.length}', style: TextStyle(color: CookColors.ink.withValues(alpha: 0.45), fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MemoryPainter extends CustomPainter {
  _MemoryPainter(this.draw, this.sceneId);

  final MemoryPainter draw;
  final String sceneId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = CookColors.sepia);
    draw(canvas, size, sceneId);
  }

  @override
  bool shouldRepaint(_MemoryPainter old) => old.sceneId != sceneId;
}
