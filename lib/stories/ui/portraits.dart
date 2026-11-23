import 'dart:ui';

import 'package:flutter/widgets.dart' show CustomPainter;

/// Draws a simple bust for a speaker: head, shoulders and a hint of hair,
/// tinted with [color]. Faces stay vague on purpose: it's a dark house.
void drawPortrait(Canvas c, Rect r, Color color, {String? speakerId}) {
  final center = r.center;
  final s = r.shortestSide;
  c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.18)), Paint()..color = const Color(0xFF140C0E));
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.18)));
  c.drawCircle(center.translate(0, -s * 0.05), s * 0.55, Paint()..color = color.withValues(alpha: 0.18));
  // Shoulders.
  c.drawOval(Rect.fromCenter(center: center.translate(0, s * 0.48), width: s * 0.95, height: s * 0.6), Paint()..color = Color.lerp(color, const Color(0xFF000000), 0.45)!);
  // Head.
  const skin = Color(0xFFB98A66);
  c.drawOval(Rect.fromCenter(center: center.translate(0, -s * 0.05), width: s * 0.38, height: s * 0.46), Paint()..color = skin);
  // Hair, by who it is.
  final hair = Paint()..color = const Color(0xFF1B1212);
  switch (speakerId) {
    case 'rohana' || 'som':
      c.drawOval(Rect.fromCenter(center: center.translate(0, -s * 0.16), width: s * 0.46, height: s * 0.32), hair..color = speakerId == 'som' ? const Color(0xFF8D8D8D) : const Color(0xFF1B1212));
    case 'lim' || 'harun':
      c.drawArc(Rect.fromCenter(center: center.translate(0, -s * 0.12), width: s * 0.4, height: s * 0.34), 3.4, 2.6, false, hair..color = const Color(0xFFBDBDBD));
    default:
      c.drawArc(Rect.fromCenter(center: center.translate(0, -s * 0.14), width: s * 0.4, height: s * 0.3), 3.1, 3.2, true, hair);
  }
  // Eyes catch the light.
  final eye = Paint()..color = const Color(0xFF1B1212);
  c.drawCircle(center.translate(-s * 0.07, -s * 0.06), s * 0.02, eye);
  c.drawCircle(center.translate(s * 0.07, -s * 0.06), s * 0.02, eye);
  c.restore();
}

class PortraitPainter extends CustomPainter {
  PortraitPainter(this.color, this.speakerId);
  final Color color;
  final String? speakerId;

  @override
  void paint(Canvas canvas, Size size) => drawPortrait(canvas, Offset.zero & size, color, speakerId: speakerId);

  @override
  bool shouldRepaint(PortraitPainter old) => old.color != color || old.speakerId != speakerId;
}
