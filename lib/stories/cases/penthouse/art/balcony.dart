import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The balcony, thirty floors up: the city and the twin towers beyond a
/// frameless glass rail, two hanging egg chairs, a high table with Sofia's
/// glass, the planter, the smart-lock panel, police tape, and the things
/// left on the teak deck.

const double _deckY = 160;

void paintBalcony(Canvas c, Rect v, double t) {
  skyline(c, Rect.fromLTRB(v.left, v.top, v.right, _deckY), t, base: 150, scale: 0.9);
  _soffit(c, v);
  boardFloor(c, v, _deckY, const Color(0xFF6E5038), 'pf_balcony_deck', across: true);
  _sideWall(c, v);
  roomLight(c, v, const Offset(0, 40), 560, strength: 0.45);
  _deckLight(c);
  _rail(c, v);
  _chairs(c);
  _tape(c, v, t);
  _table(c);
  _planter(c);
  _phone(c);
  _ashtray(c);
  _lockPanel(c);
  finish(c, v, strength: 0.45);
}

void _soffit(Canvas c, Rect v) {
  // The concrete overhang above, with a row of warm downlights.
  final s = Rect.fromLTRB(v.left, v.top, v.right, -352);
  if (s.height > 0) c.drawRect(s, Paint()..shader = Gradient.linear(s.topCenter, s.bottomCenter, const [Color(0xFF15161C), Color(0xFF2A2B33)]));
  shadedRect(c, Rect.fromLTRB(v.left, -360, v.right, -348), const Color(0xFF3A3B44));
  for (var x = -150.0; x <= 150; x += 100) {
    c.drawOval(Rect.fromCenter(center: Offset(x, -356), width: 14, height: 4), fill(const Color(0xFFFFF0C8)));
    lampGlow(c, Offset(x, -350), 36, kWarm);
  }
}

void _sideWall(Canvas c, Rect v) {
  // The penthouse's outer wall running towards us on the left.
  final wall = Path()
    ..moveTo(v.left, v.top)
    ..lineTo(-176, v.top)
    ..lineTo(-176, 168)
    ..lineTo(v.left, 236 + (-176 - v.left) * 0.6)
    ..close();
  c.save();
  c.clipPath(wall);
  wallpaper(c, Rect.fromLTRB(v.left, v.top, -176, v.bottom), const Color(0xFF4E4C54), WallPattern.plaster, cacheKey: 'pf_balcony_wall');
  for (var y = -300.0; y < 200; y += 80) {
    c.drawLine(Offset(v.left, y + 20), Offset(-176, y), stroke(const Color(0x40000000), 1.5));
  }
  c.restore();
  c.drawLine(Offset(-176, v.top), const Offset(-176, 168), stroke(const Color(0xFF6A6872), 2));
  // Warm light spilling out of the living-room door behind us.
  final spill = Path()
    ..moveTo(-210, 236)
    ..lineTo(-120, 250)
    ..lineTo(-90, 360)
    ..lineTo(-230, 380)
    ..close();
  windowLight(c, spill, kWarm);
  shadedRect(c, const Rect.fromLTWH(-196, 300, 70, 26), const Color(0xFF3A3430), light: Alignment.topCenter, radius: 2);
}

void _deckLight(Canvas c) {
  for (var x = -150.0; x <= 150; x += 100) {
    c.drawOval(
      Rect.fromCenter(center: Offset(x, 230), width: 150, height: 60),
      Paint()
        ..shader = Gradient.radial(Offset(x, 230), 75, const [Color(0x30FFC27A), Color(0x00FFC27A)])
        ..blendMode = BlendMode.plus,
    );
  }
}

void _rail(Canvas c, Rect v) {
  // Frameless glass: the lights far below show through it.
  final glass = Rect.fromLTRB(v.left, 112, v.right, _deckY);
  c.drawRect(glass, fill(const Color(0x2A9FD8C8)));
  glassSheen(c, glass, strength: 1.4);
  c.drawRect(Rect.fromLTRB(v.left, 112, v.right, 114), fill(const Color(0x669FE0C8)));
  // Clamps at the panel joints, and a channel along the deck.
  for (var x = -240.0; x <= 240; x += 120) {
    c.drawLine(Offset(x, 112), Offset(x, _deckY), stroke(const Color(0x55BFEAD8), 1));
    shadedRect(c, Rect.fromLTWH(x - 4, 140, 8, 12), const Color(0xFF9AA3AE), radius: 1);
  }
  shadedRect(c, Rect.fromLTRB(v.left, _deckY - 4, v.right, _deckY + 4), const Color(0xFF5A5E66));
  // The steel handrail on top.
  shadedRect(c, Rect.fromLTRB(v.left, 105, v.right, 112), const Color(0xFFB8C2D0), light: Alignment.topCenter, radius: 3);
  c.drawLine(Offset(v.left, 106.5), Offset(v.right, 106.5), stroke(const Color(0xAAFFFFFF), 1));
  // Black heel scuffs on the rail's top bar.
  for (final (x, len) in [(36.0, 18.0), (52.0, 26.0), (74.0, 14.0), (86.0, 10.0)]) {
    c.drawLine(Offset(x, 108), Offset(x + len, 115), stroke(const Color(0xFF151515), 3));
    c.drawLine(Offset(x + 2, 110), Offset(x + len * 0.6, 118), stroke(const Color(0x66151515), 2));
  }
  // A smudged handprint on the inside of the glass, dusted by forensics.
  final smudge = fill(const Color(0x99F5F8FF));
  c.drawOval(const Rect.fromLTWH(-64, 134, 32, 20), smudge);
  for (var i = 0; i < 4; i++) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-63 + i * 8.0, 121 - (i == 1 || i == 2 ? 3 : 0), 6, 15), const Radius.circular(3)), smudge);
  }
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, 136, 6, 12), const Radius.circular(3)), smudge);
  c.drawCircle(const Offset(-48, 138), 22, fill(const Color(0x14FFFFFF)));
}

void _chairs(Canvas c) {
  // Two rattan egg chairs hanging from the soffit, cushions neat.
  for (final cx in [-27.0, 27.0]) {
    c.drawLine(Offset(cx, -350), Offset(cx, 8), stroke(const Color(0xFF8A8F98), 1.5));
    final egg = Path()
      ..moveTo(cx, 8)
      ..cubicTo(cx + 26, 10, cx + 24, 60, cx + 10, 70)
      ..lineTo(cx - 10, 70)
      ..cubicTo(cx - 24, 60, cx - 26, 10, cx, 8)
      ..close();
    final b = egg.getBounds();
    c.drawPath(egg, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, const [Color(0xFFC8A070), Color(0xFF9A7448), Color(0xFF5A4028)], const [0, 0.5, 1]));
    c.save();
    c.clipPath(egg);
    for (var y = b.top; y < b.bottom; y += 4) {
      c.drawLine(Offset(b.left, y), Offset(b.right, y + 3), stroke(const Color(0x40301E10), 1));
    }
    for (var x = b.left; x < b.right; x += 5) {
      c.drawLine(Offset(x, b.top), Offset(x + 2, b.bottom), stroke(const Color(0x22301E10), 1));
    }
    c.restore();
    final opening = Rect.fromLTRB(cx - 15, 22, cx + 13, 64);
    c.drawOval(opening, fill(const Color(0xFF3A2A1C)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(cx - 12, 40, cx + 10, 62), const Radius.circular(8)), Paint()..shader = Gradient.linear(Offset(0, 40), Offset(0, 62), const [Color(0xFFF2EDE2), Color(0xFFC8C0B0)]));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(cx - 10, 28, cx + 8, 44), const Radius.circular(6)), fill(const Color(0xFFE4DDD0)));
  }
}

void _tape(Canvas c, Rect v, double t) {
  // POLIS tape strung from the wall, sagging a little and stirring.
  final sway = sin(t * 1.3) * 2;
  final path = Path()
    ..moveTo(-176, 30)
    ..quadraticBezierTo(0, 4 + sway, v.right, -46);
  c.drawPath(path, stroke(const Color(0x55000000), 9)..strokeCap = StrokeCap.butt);
  c.drawPath(path, stroke(const Color(0xFFF2C94C), 7)..strokeCap = StrokeCap.butt);
  for (final m in path.computeMetrics()) {
    for (var d = 8.0; d < m.length; d += 22) {
      final p = m.getTangentForOffset(d)!;
      c.drawLine(p.position - p.vector * 5, p.position + p.vector * 5, stroke(const Color(0xFF151515), 2.4)..strokeCap = StrokeCap.butt);
    }
  }
  shadedRect(c, const Rect.fromLTWH(-180, 24, 8, 12), const Color(0xFF8A8F98));
}

void _table(Canvas c) {
  // A high steel table with Sofia's wine glass.
  c.drawOval(const Rect.fromLTWH(112, 206, 48, 10), fill(const Color(0x66000000)));
  shadedRect(c, const Rect.fromLTWH(132, 100, 6, 108), const Color(0xFF7A808A), light: Alignment.centerLeft);
  c.drawOval(const Rect.fromLTWH(116, 202, 38, 9), fill(const Color(0xFF5A5E66)));
  c.drawOval(const Rect.fromLTWH(88, 90, 92, 12), fill(const Color(0xFF4A4E56)));
  c.drawOval(const Rect.fromLTWH(88, 88, 92, 11), Paint()..shader = Gradient.linear(const Offset(88, 0), const Offset(180, 0), const [Color(0xFFD8DEE6), Color(0xFF8A919C)]));
  // The glass: bowl, wine, stem and foot, a red mark on the rim.
  final bowl = Path()
    ..moveTo(114, 57)
    ..lineTo(136, 57)
    ..quadraticBezierTo(137, 76, 125, 80)
    ..quadraticBezierTo(113, 76, 114, 57)
    ..close();
  c.drawPath(bowl, fill(const Color(0x55E8F0FF)));
  final wine = Path()
    ..moveTo(115, 68)
    ..lineTo(135, 68)
    ..quadraticBezierTo(135, 77, 125, 79)
    ..quadraticBezierTo(115, 77, 115, 68)
    ..close();
  c.drawPath(wine, fill(const Color(0xDD6A0E22)));
  c.drawOval(const Rect.fromLTWH(115, 66, 20, 4), fill(const Color(0xFF8A1A30)));
  c.drawPath(bowl, stroke(const Color(0xAAE8F0FF), 1));
  c.drawLine(const Offset(117, 60), const Offset(118, 72), stroke(const Color(0xCCFFFFFF), 1.5));
  c.drawLine(const Offset(125, 80), const Offset(125, 89), stroke(const Color(0xCCE8F0FF), 2));
  c.drawOval(const Rect.fromLTWH(118, 87.5, 14, 3.5), fill(const Color(0xCCE8F0FF)));
  c.drawLine(const Offset(116, 57.5), const Offset(125, 57.5), stroke(const Color(0xFFD7263D), 3));
}

void _planter(Canvas c) {
  // A tall planter with a palm, and the cufflink half under it.
  c.drawCircle(const Offset(-157, 224), 8, fill(const Color(0xFFB8BEC8)));
  c.drawCircle(const Offset(-157, 224), 5, Paint()..shader = Gradient.radial(const Offset(-159, 222), 6, const [Color(0xFFFFFFFF), Color(0xFF8A919C)]));
  c.drawLine(const Offset(-150, 226), const Offset(-143, 231), stroke(const Color(0xFFB8BEC8), 2));
  c.drawCircle(const Offset(-142, 231), 1.6, fill(const Color(0xFFD8DEE6)));
  contactShadow(c, const Rect.fromLTRB(-200, 210, -120, 222), opacity: 0.6);
  shadedRect(c, const Rect.fromLTRB(-196, 140, -124, 220), const Color(0xFF3A3C44), light: Alignment.centerLeft, radius: 3);
  shadedRect(c, const Rect.fromLTRB(-198, 136, -122, 144), const Color(0xFF4A4C54), radius: 2);
  c.drawRect(const Rect.fromLTRB(-194, 136, -126, 140), fill(const Color(0xFF2A1E14)));
  for (var i = 0; i < 9; i++) {
    final a = -pi / 2 + (i - 4) * 0.32;
    final len = 60 + hash(i + 300) * 30;
    final tip = Offset(-160 + cos(a) * len * 1.2, 136 + sin(a) * len);
    final mid = Offset(-160 + cos(a) * len * 0.5, 136 + sin(a) * len * 0.75 - 6);
    final frond = Path()
      ..moveTo(-160, 138)
      ..quadraticBezierTo(mid.dx - 6, mid.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(mid.dx + 6, mid.dy + 4, -160, 138)
      ..close();
    c.drawPath(frond, fill(Color.lerp(const Color(0xFF1E5A2A), const Color(0xFF3E8A44), hash(i + 320))!));
    c.drawPath(Path()
      ..moveTo(-160, 138)
      ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy), stroke(const Color(0x55B8E0A0), 1));
  }
}

void _phone(Canvas c) {
  // Danial's phone, face up on the deck, its screen cracked.
  contactShadow(c, const Rect.fromLTRB(-32, 266, 12, 276), opacity: 0.5);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-30, 250, 40, 24), const Radius.circular(4)), fill(const Color(0xFF0E0E10)));
  glowScreen(c, const Rect.fromLTWH(-27, 253, 34, 18), const Color(0xFF22324F), spill: 0.8);
  final crack = stroke(const Color(0xDDFFFFFF), 1);
  c.drawLine(const Offset(-20, 253), const Offset(-8, 262), crack);
  c.drawLine(const Offset(-8, 262), const Offset(4, 255), crack);
  c.drawLine(const Offset(-8, 262), const Offset(-4, 271), crack);
  c.drawLine(const Offset(-8, 262), const Offset(-24, 268), crack);
  c.drawLine(const Offset(-26, 253), const Offset(-20, 258), stroke(const Color(0x66FFFFFF), 1));
}

void _ashtray(Canvas c) {
  // A glass ashtray with one lipstick-stained cigarette.
  contactShadow(c, const Rect.fromLTRB(138, 258, 172, 268), opacity: 0.5);
  c.drawOval(const Rect.fromLTWH(140, 250, 30, 16), Paint()..shader = Gradient.linear(const Offset(140, 250), const Offset(170, 266), const [Color(0xFF9AA0A8), Color(0xFF4A4E56)]));
  c.drawOval(const Rect.fromLTWH(145, 253, 20, 9), fill(const Color(0xFF3A3C40)));
  c.drawCircle(const Offset(158, 258), 2.5, fill(const Color(0xFF8A8A88)));
  c.drawLine(const Offset(146, 256), const Offset(164, 252), stroke(const Color(0xFFEDEDED), 3));
  c.drawLine(const Offset(144, 256.5), const Offset(148, 255.5), stroke(const Color(0xFFD8A050), 3));
  c.drawCircle(const Offset(145, 256), 1.8, fill(const Color(0xFFD7263D)));
}

void _lockPanel(Canvas c) {
  // The smart-lock panel by the door: a small screen and a red light.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-206, -68, 28, 62), const Radius.circular(4)), fill(const Color(0x55000000)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-208, -70, 28, 62), const Radius.circular(4)), Paint()..shader = Gradient.linear(const Offset(-208, -70), const Offset(-180, -8), const [Color(0xFF3A3A42), Color(0xFF16161A)]));
  glowScreen(c, const Rect.fromLTWH(-204, -62, 20, 18), const Color(0xFF16325C), spill: 0.6);
  c.drawLine(const Offset(-201, -56), const Offset(-189, -56), stroke(const Color(0xAAE5484D), 1.5));
  c.drawLine(const Offset(-201, -51), const Offset(-193, -51), stroke(const Color(0x88DDE6F5), 1));
  lampGlow(c, const Offset(-194, -30), 18, const Color(0xFFE5484D));
  c.drawCircle(const Offset(-194, -30), 5, fill(const Color(0xFFE5484D)));
  c.drawCircle(const Offset(-195.5, -31.5), 1.5, fill(const Color(0xFFFFC8C8)));
  for (var i = 0; i < 3; i++) {
    c.drawCircle(Offset(-201 + i * 7.0, -17), 1.6, fill(const Color(0xFF6A6A74)));
  }
}
