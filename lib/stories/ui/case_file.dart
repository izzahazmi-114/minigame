import 'dart:math' show sin;

import 'package:flutter/material.dart';

import '../engine/case_data.dart';
import '../scene/paint_kit.dart';
import '../scene/room_art.dart';
import 'case_file_status.dart';

/// The Mystery Stories home as a detective's desk: every case is a paper
/// folder in its own colour, with its number on the tab, a Polaroid of one
/// of its rooms, typewriter text, and stamps for how far you've got.

const Color _ink = Color(0xFF2A1E14);
const List<String> _mono = ['Courier', 'monospace'];

String _padded(int n) => n.toString().padLeft(2, '0');

class CaseFolder extends StatefulWidget {
  CaseFolder({required this.story, required this.number, required this.status, required this.onOpen}) : super(key: Key('case_file_${story.id}'));

  final StoryCase story;
  final int number;
  final CaseFileStatus status;
  final VoidCallback onOpen;

  @override
  State<CaseFolder> createState() => _CaseFolderState();
}

class _CaseFolderState extends State<CaseFolder> with SingleTickerProviderStateMixin {
  late final AnimationController _lift = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
  bool _busy = false;

  @override
  void dispose() {
    _lift.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_busy) return;
    _busy = true;
    await _lift.forward();
    if (!mounted) return;
    widget.onOpen();
    await _lift.reverse();
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.story;
    final st = widget.status;
    final paper = s.coverColor;
    final stampInk = st.state == FileState.solved ? const Color(0xFF8A1A10) : (st.state == FileState.fresh ? const Color(0xFFB81A10) : Color.lerp(paper, Colors.black, 0.65)!);
    return GestureDetector(
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _lift,
        builder: (context, child) => Transform.rotate(angle: -0.01 * _lift.value, child: Transform.scale(scale: 1 + 0.03 * _lift.value, child: child)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The tab with the case number.
            Container(
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: paper, borderRadius: const BorderRadius.vertical(top: Radius.circular(7))),
              child: Text('CASE ${_padded(widget.number)}', style: const TextStyle(fontFamilyFallback: _mono, fontFamily: 'Courier', fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1, color: Color(0xBF2A1E14))),
            ),
            Container(
              margin: const EdgeInsets.only(top: 16),
              constraints: const BoxConstraints(minHeight: 112),
              padding: const EdgeInsets.fromLTRB(108, 12, 12, 14),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14), topLeft: Radius.circular(3)),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(paper, Colors.white, 0.12)!, Color.lerp(paper, Colors.black, 0.1)!]),
                boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 14, offset: Offset(0, 6))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title, style: const TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w900, height: 1.1)),
                  const SizedBox(height: 5),
                  Text(s.tagline, style: const TextStyle(fontFamily: 'Courier', fontFamilyFallback: _mono, color: Color(0xD92A1E14), fontSize: 12, height: 1.3)),
                  const SizedBox(height: 8),
                  if (st.state == FileState.inProgress) ...[
                    Row(key: Key('dots_${s.id}'), children: [
                      for (var i = 0; i < st.chapters; i++)
                        Container(width: 14, height: 4, margin: const EdgeInsets.only(right: 3), decoration: BoxDecoration(color: i < st.chapter ? const Color(0xBF2A1E14) : const Color(0x332A1E14), borderRadius: BorderRadius.circular(2))),
                    ]),
                    const SizedBox(height: 6),
                  ],
                  Text(st.line, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800)),
                  if (st.state == FileState.solved && st.rating != null) Text(st.rating!, style: const TextStyle(color: Color(0xFF8A1A10), fontSize: 12, fontStyle: FontStyle.italic, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            // A coffee ring on some folders.
            if (widget.number.isOdd)
              Positioned(
                right: 26,
                bottom: 12,
                child: IgnorePointer(child: Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x266E461E), width: 3)))),
              ),
            // The Polaroid, clipped on.
            Positioned(
              left: 12,
              top: 30,
              child: Transform.rotate(
                angle: -0.08,
                child: Container(
                  width: 86,
                  height: 80,
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
                  decoration: const BoxDecoration(color: Color(0xFFF4F0E6), boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 3))]),
                  child: ClipRect(child: CustomPaint(painter: PolaroidPainter(s.room(s.coverRoom)), size: Size.infinite)),
                ),
              ),
            ),
            const Positioned(left: 34, top: 20, child: IgnorePointer(child: CustomPaint(size: Size(12, 28), painter: _ClipPainter()))),
            // The stamp, across the foot of the photo.
            Positioned(
              left: 6,
              top: 96,
              width: 100,
              child: IgnorePointer(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _Stamp(textKey: Key('stamp_${s.id}'), text: st.stamp, color: stampInk, big: st.state == FileState.solved)))),
            ),
            if (st.otherPath)
              Positioned(
                right: -4,
                bottom: -12,
                child: Transform.rotate(
                  key: Key('sticky_${s.id}'),
                  angle: 0.06,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: const BoxDecoration(color: Color(0xFFF8E46A), boxShadow: [BoxShadow(color: Color(0x59000000), blurRadius: 4, offset: Offset(0, 2))]),
                    child: const Text('another path…', style: TextStyle(fontFamily: 'Courier', fontFamilyFallback: _mono, color: Color(0xFF3A2A10), fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.textKey, required this.text, required this.color, this.big = false});
  final Key textKey;
  final String text;
  final Color color;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: big ? -0.18 : 0.08,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: big ? 8 : 6, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: color.withValues(alpha: 0.85), width: 2.5), borderRadius: BorderRadius.circular(3)),
        child: Text(text, key: textKey, maxLines: 1, softWrap: false, style: TextStyle(fontFamily: 'Courier', fontFamilyFallback: _mono, color: color.withValues(alpha: 0.85), fontSize: big ? 15 : 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
      ),
    );
  }
}

/// A steel paper clip.
class _ClipPainter extends CustomPainter {
  const _ClipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFB8BCC0);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width / 2)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3, 4, size.width - 6, size.height - 10), Radius.circular(size.width / 2 - 3)), p);
  }

  @override
  bool shouldRepaint(_ClipPainter old) => false;
}

/// A photo of [room]: its drawn scenery at time 0, without the darkness,
/// the torch or any hotspots, cropped to the top of the room.
class PolaroidPainter extends CustomPainter {
  PolaroidPainter(this.room);
  final Room room;

  /// Whether the room's own lights are drawn over its art.
  bool get withGlow => true;

  /// The room world the art is drawn for.
  static const Rect _world = Rect.fromLTWH(-210, -380, 420, 760);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.save();
    canvas.clipRect(frame);
    canvas.drawRect(frame, Paint()..color = const Color(0xFF2B2224));
    final scale = size.width / _world.width;
    final shownHeight = size.height / scale;
    // Centred a little above the middle, where most rooms keep their story.
    final top = (-130 - shownHeight / 2).clamp(_world.top, _world.bottom - shownHeight);
    canvas.scale(scale);
    canvas.translate(-_world.left, -top);
    roomArt(room.art)(canvas, _world, 0);
    // Its lamps and windows too: in the room they shine over the darkness.
    if (withGlow) roomGlow(room.art)?.call(canvas, _world, 0);
    canvas.restore();
    // A little photographic warmth.
    canvas.drawRect(frame, Paint()..color = const Color(0x14FFD890));
  }

  @override
  bool shouldRepaint(PolaroidPainter old) => old.room.id != room.id;
}

/// The sealed envelope where the next case will go.
class SealedEnvelope extends StatelessWidget {
  const SealedEnvelope({super.key, required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(color: const Color(0xFF2A2420), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x40F2E8D8))),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(center: Alignment(-0.3, -0.3), colors: [Color(0xFFD84A3A), Color(0xFF7A1A12)]), boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 4, offset: Offset(0, 2))]),
          ),
          const SizedBox(height: 8),
          Text('CLASSIFIED · CASE ${_padded(number)}', style: const TextStyle(fontFamily: 'Courier', fontFamilyFallback: _mono, color: Color(0x99F2E8D8), fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 8),
          for (final w in const [0.8, 0.6]) ...[
            FractionallySizedBox(widthFactor: w, child: Container(height: 8, decoration: BoxDecoration(color: const Color(0xFF0E0A08), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 5),
          ],
          const SizedBox(height: 4),
          const Text('More cases coming…', style: TextStyle(color: Color(0x80F2E8D8), fontSize: 12, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}

/// A dark wooden desk under a warm lamp, behind the case files.
class DeskBackground extends StatelessWidget {
  const DeskBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: const _DeskPainter(), child: child);
}

class _DeskPainter extends CustomPainter {
  const _DeskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    cachedDrawing(canvas, r, _planks, cacheKey: 'home_desk');
    canvas.drawRect(r, Paint()..shader = RadialGradient(center: Alignment.topCenter, radius: 1.1, colors: const [Color(0x38FFD696), Color(0x00FFD696)], stops: const [0, 0.55]).createShader(r));
    canvas.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x66000000)]).createShader(r));
  }

  static double _hash(int i) {
    final x = sin(i * 12.9898) * 43758.5453;
    return x - x.floorToDouble();
  }

  static void _planks(Canvas c, Rect r) {
    c.drawRect(r, Paint()..color = const Color(0xFF34221A));
    const boards = [Color(0xFF3A2618), Color(0xFF34221A), Color(0xFF3E2A1C)];
    var x = 0.0;
    var i = 0;
    while (x < r.width) {
      final w = 40 + _hash(i) * 30;
      c.drawRect(Rect.fromLTWH(x, 0, w, r.height), Paint()..color = boards[i % boards.length]);
      final grain = Paint()
        ..color = const Color(0x14000000)
        ..strokeWidth = 1;
      for (var g = 0; g < 4; g++) {
        final gx = x + 6 + _hash(i * 7 + g) * (w - 12);
        c.drawLine(Offset(gx, 0), Offset(gx + (_hash(i + g) - 0.5) * 10, r.height), grain);
      }
      c.drawLine(Offset(x, 0), Offset(x, r.height), Paint()
        ..color = const Color(0x40000000)
        ..strokeWidth = 2);
      x += w;
      i++;
    }
  }

  @override
  bool shouldRepaint(_DeskPainter old) => false;
}
