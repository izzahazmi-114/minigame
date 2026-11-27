import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, FontWeight, TextAlign;

import '../ui/cook_theme.dart';

/// Shared drawing helpers for the kitchen: the table, hands, steam and
/// labels. Every cooking move draws on top of [drawTable].

/// A warm wooden kitchen table filling the 420×760 world.
void drawTable(Canvas c) {
  const r = Rect.fromLTRB(-260, -420, 260, 420);
  c.drawRect(r, Paint()..color = const Color(0xFFE8C49A));
  final grain = Paint()
    ..color = const Color(0x18A0643A)
    ..strokeWidth = 2;
  for (var y = -400.0; y < 400; y += 46) {
    final path = Path()..moveTo(-260, y);
    for (var x = -260.0; x <= 260; x += 40) {
      path.lineTo(x, y + sin(x / 60 + y) * 4);
    }
    c.drawPath(path, grain..style = PaintingStyle.stroke);
  }
}

/// A round chopping board, pot or plate seen from above.
void drawRound(Canvas c, Offset center, double radius, Color fill, {Color? rim}) {
  c.drawCircle(center.translate(0, 6), radius, Paint()..color = const Color(0x33000000));
  c.drawCircle(center, radius, Paint()..color = rim ?? Color.lerp(fill, const Color(0xFF000000), 0.2)!);
  c.drawCircle(center, radius * 0.9, Paint()..color = fill);
}

/// A simple cartoon hand: a palm and four fingers, pointing up from [at].
void drawHand(Canvas c, Offset at, {double size = 40, double angle = 0}) {
  const skin = Color(0xFFE2B48C);
  final edge = Paint()
    ..color = const Color(0x55804A2A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(angle);
  final palm = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, size * 0.55), width: size * 0.9, height: size * 0.8), Radius.circular(size * 0.3));
  c.drawRRect(palm, Paint()..color = skin);
  c.drawRRect(palm, edge);
  for (var i = 0; i < 4; i++) {
    final f = RRect.fromRectAndRadius(Rect.fromLTWH(-size * 0.42 + i * size * 0.22, 0, size * 0.19, size * 0.5), Radius.circular(size * 0.1));
    c.drawRRect(f, Paint()..color = skin);
    c.drawRRect(f, edge);
  }
  c.restore();
}

/// Wavy steam rising from [at]; [time] animates it.
void drawSteam(Canvas c, Offset at, double time, {double width = 60, double alpha = 0.6}) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round;
  for (var i = -1; i <= 1; i++) {
    final rise = (time * 0.8 + i * 0.33) % 1;
    final x = at.dx + i * width / 3;
    final y = at.dy - rise * 70;
    final path = Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + 8, y - 10, x, y - 20)
      ..quadraticBezierTo(x - 8, y - 30, x, y - 40);
    c.drawPath(path, paint..color = Color.fromRGBO(255, 255, 255, alpha * (1 - rise)));
  }
}

/// Centred bold text.
void drawLabel(Canvas c, String text, Offset center, {double size = 18, Color color = CookColors.ink, double maxWidth = 380}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

/// A rounded button drawn in the world; returns nothing, hit-test with the
/// same [rect].
void drawButton(Canvas c, Rect rect, String label, {bool enabled = true}) {
  final rr = RRect.fromRectAndRadius(rect, const Radius.circular(16));
  c.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x33000000));
  c.drawRRect(rr, Paint()..color = enabled ? CookColors.leaf : const Color(0xFFD9C7AE));
  drawLabel(c, label, rect.center, color: enabled ? const Color(0xFFFFFFFF) : const Color(0xFF9C8A72));
}

/// A dashed line, used by guided tries.
void drawDashed(Canvas c, Offset a, Offset b, {Color color = const Color(0xCCFFFFFF), double width = 3, double dash = 10}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
  final len = (b - a).distance;
  if (len == 0) return;
  final dir = (b - a) / len;
  for (var d = 0.0; d < len; d += dash * 2) {
    c.drawLine(a + dir * d, a + dir * min(d + dash, len), paint);
  }
}
