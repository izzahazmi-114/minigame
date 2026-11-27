import 'dart:ui';

import 'package:flutter/widgets.dart' show CustomPainter;

import '../engine/cook_data.dart';

/// Names and colours for each speaker.
const Map<Speaker, (String, Color)> speakerInfo = {
  Speaker.nenek: ('Nenek', Color(0xFFB0476B)),
  Speaker.atuk: ('Atuk', Color(0xFF3F7A57)),
  Speaker.mama: ('Mama', Color(0xFF5C6BC0)),
  Speaker.cousin: ('Cousin Aina', Color(0xFFE08A2E)),
  Speaker.narrator: ('', Color(0xFF8A7560)),
};

/// A friendly bust on a cream tile: Nenek's grey bun and batik kebaya,
/// Atuk's white songkok, Mama's tudung, the cousin's short hair.
void drawCookPortrait(Canvas c, Rect r, Speaker s) {
  final s0 = r.shortestSide;
  final center = r.center;
  final tile = RRect.fromRectAndRadius(r, Radius.circular(s0 * 0.22));
  c.drawRRect(tile, Paint()..color = const Color(0xFFFFEBCF));
  if (s == Speaker.narrator) return;
  c.save();
  c.clipRRect(tile);
  final (_, color) = speakerInfo[s]!;

  // Shoulders in their clothes; Nenek's kebaya has a batik dot pattern.
  final body = Rect.fromCenter(center: center.translate(0, s0 * 0.5), width: s0 * 0.95, height: s0 * 0.62);
  c.drawOval(body, Paint()..color = color);
  if (s == Speaker.nenek) {
    final dot = Paint()..color = const Color(0x66FFE08A);
    for (var i = 0; i < 6; i++) {
      c.drawCircle(body.center.translate((i - 2.5) * s0 * 0.13, -s0 * 0.08 + (i.isEven ? 0 : s0 * 0.07)), s0 * 0.03, dot);
    }
  }

  // Head.
  const skin = Color(0xFFD9A47A);
  final head = Rect.fromCenter(center: center.translate(0, -s0 * 0.04), width: s0 * 0.4, height: s0 * 0.46);

  switch (s) {
    case Speaker.mama:
      // Tudung framing the face.
      c.drawOval(head.inflate(s0 * 0.07), Paint()..color = const Color(0xFF7986CB));
      c.drawPath(
        Path()
          ..moveTo(head.left - s0 * 0.07, head.center.dy)
          ..quadraticBezierTo(center.dx, head.bottom + s0 * 0.35, head.right + s0 * 0.07, head.center.dy)
          ..close(),
        Paint()..color = const Color(0xFF7986CB),
      );
    default:
      break;
  }
  c.drawOval(head, Paint()..color = skin);

  switch (s) {
    case Speaker.nenek:
      final grey = Paint()..color = const Color(0xFFCFCFCF);
      c.drawArc(head.inflate(s0 * 0.02), 3.3, 2.8, true, grey);
      c.drawCircle(head.topCenter.translate(0, -s0 * 0.02), s0 * 0.1, grey);
    case Speaker.atuk:
      c.drawRect(Rect.fromCenter(center: head.topCenter.translate(0, s0 * 0.03), width: s0 * 0.42, height: s0 * 0.14), Paint()..color = const Color(0xFFFAFAFA));
      // A neat grey moustache.
      c.drawOval(Rect.fromCenter(center: head.center.translate(0, s0 * 0.1), width: s0 * 0.16, height: s0 * 0.04), Paint()..color = const Color(0xFFBDBDBD));
    case Speaker.cousin:
      c.drawArc(head.inflate(s0 * 0.03), 3.1, 3.2, true, Paint()..color = const Color(0xFF3A2518));
    default:
      break;
  }

  // A warm smile and kind eyes.
  final ink = Paint()
    ..color = const Color(0xFF3A2518)
    ..strokeWidth = s0 * 0.025
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  c.drawArc(Rect.fromCenter(center: head.center.translate(-s0 * 0.08, -s0 * 0.02), width: s0 * 0.07, height: s0 * 0.05), 3.4, 2.6, false, ink);
  c.drawArc(Rect.fromCenter(center: head.center.translate(s0 * 0.08, -s0 * 0.02), width: s0 * 0.07, height: s0 * 0.05), 3.4, 2.6, false, ink);
  c.drawArc(Rect.fromCenter(center: head.center.translate(0, s0 * 0.1), width: s0 * 0.14, height: s0 * 0.09), 0.3, 2.5, false, ink);
  c.drawCircle(head.center.translate(-s0 * 0.13, s0 * 0.06), s0 * 0.03, Paint()..color = const Color(0x55E57373));
  c.drawCircle(head.center.translate(s0 * 0.13, s0 * 0.06), s0 * 0.03, Paint()..color = const Color(0x55E57373));
  c.restore();
}

class CookPortraitPainter extends CustomPainter {
  CookPortraitPainter(this.speaker);

  final Speaker speaker;

  @override
  void paint(Canvas canvas, Size size) => drawCookPortrait(canvas, Offset.zero & size, speaker);

  @override
  bool shouldRepaint(CookPortraitPainter old) => old.speaker != speaker;
}
