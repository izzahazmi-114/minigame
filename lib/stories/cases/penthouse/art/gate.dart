import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// KLIA, Gate C17 at first light: a bright white roof of LED strips, the
/// gate sign, a glass wall onto the apron with a plane at the air bridge,
/// rows of seats, and a lone traveller with a suitcase. Harsh, even light.

const double _floorY = 60;

void paintGate(Canvas c, Rect v, double t) {
  _ceiling(c, v);
  _window(c, v, t);
  stoneFloor(c, v, _floorY, const Color(0xFFB8B4AC), tile: 120, depth: 360);
  _floorShine(c, v);
  _column(c, -170);
  _sign(c, t);
  _board(c);
  floorReflection(c, const Rect.fromLTRB(-200, 100, 200, 176), 176, _seats, depth: 60, opacity: 0.2);
  _seats(c);
  floorReflection(c, const Rect.fromLTRB(110, 140, 170, 260), 260, _traveller, depth: 60, opacity: 0.2);
  _traveller(c);
  // Harsh light everywhere, washing out the shadows.
  c.drawRect(v, fill(const Color(0x14FFFFFF)));
  finish(c, v, strength: 0.3);
}

void _ceiling(Canvas c, Rect v) {
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -200);
  c.drawRect(ceil, Paint()..shader = Gradient.linear(Offset(0, ceil.top), const Offset(0, -200), const [Color(0xFFD8DCE0), Color(0xFFF2F4F6)]));
  // Strip lights running back towards the window.
  for (var i = -6; i <= 6; i++) {
    final x0 = i * 90.0, x1 = i * 40.0;
    c.drawLine(Offset(x0, v.top), Offset(x1, -206), stroke(const Color(0xFFFFFFFF), 5));
    c.drawLine(Offset(x0 + 8, v.top), Offset(x1 + 4, -206), stroke(const Color(0x22000000), 2));
  }
  for (var k = 0; k < 4; k++) {
    final y = -206 - k * 50.0 - k * k * 14;
    if (y < v.top) break;
    c.drawLine(Offset(v.left, y), Offset(v.right, y), stroke(const Color(0x18000000), 2));
  }
  c.drawRect(Rect.fromLTRB(v.left, -206, v.right, -196), fill(const Color(0xFF8A9098)));
}

void _window(Canvas c, Rect v, double t) {
  final glass = Rect.fromLTRB(v.left, -196, v.right, _floorY);
  c.drawRect(glass, Paint()..shader = Gradient.linear(glass.topCenter, glass.bottomCenter, const [Color(0xFF4A6FA5), Color(0xFFB89AB0), Color(0xFFF2B37A)], const [0, 0.55, 1]));
  // The rising sun's glow, the far tree line and the runway lights.
  c.drawCircle(const Offset(-120, -10), 140, Paint()..shader = Gradient.radial(const Offset(-120, -10), 140, const [Color(0x88FFD8A0), Color(0x00FFD8A0)]));
  c.drawRect(Rect.fromLTRB(v.left, -8, v.right, 6), fill(const Color(0xFF3A4A3A)));
  for (var i = 0; i < 40; i++) {
    final x = v.left + hash(i + 600) * v.width;
    c.drawCircle(Offset(x, -8), 6 + hash(i + 620) * 10, fill(const Color(0xFF3A4A3A)));
  }
  c.drawRect(Rect.fromLTRB(v.left, 6, v.right, _floorY), fill(const Color(0xFF6A6A70)));
  for (var x = v.left; x < v.right; x += 18) {
    c.drawCircle(Offset(x, 14), 1.4, fill(const Color(0xFFFFE0A0)));
  }
  _plane(c);
  glassSheen(c, glass, strength: 0.8);
  for (var x = -360.0; x <= 360; x += 90) {
    if (x < v.left - 10 || x > v.right + 10) continue;
    shadedRect(c, Rect.fromLTWH(x - 3, glass.top, 6, glass.height), const Color(0xFFC8CED6), light: Alignment.centerLeft);
  }
  shadedRect(c, Rect.fromLTRB(v.left, -60, v.right, -56), const Color(0xFFC8CED6));
  shadedRect(c, Rect.fromLTRB(v.left, _floorY - 6, v.right, _floorY), const Color(0xFF8A9098));
}

void _plane(Canvas c) {
  // A wide-body at the air bridge: white fuselage, a tail in blue and red.
  final body = RRect.fromRectAndRadius(const Rect.fromLTWH(-180, -40, 340, 44), const Radius.circular(22));
  c.drawRRect(body, Paint()..shader = Gradient.linear(const Offset(0, -40), const Offset(0, 4), const [Color(0xFFFFFFFF), Color(0xFFD8DCE4), Color(0xFF9AA0AA)], const [0, 0.55, 1]));
  c.drawRect(const Rect.fromLTWH(-150, -14, 300, 4), fill(const Color(0xFF1A3A8A)));
  for (var x = -140.0; x < 120; x += 12) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, -28, 6, 7), const Radius.circular(2)), fill(const Color(0xFF2A3A4A)));
  }
  c.drawPath(
    Path()
      ..moveTo(-180, -18)
      ..quadraticBezierTo(-196, -22, -200, -10)
      ..lineTo(-180, 0)
      ..close(),
    fill(const Color(0xFF4A5A6A)),
  );
  final tail = Path()
    ..moveTo(110, -36)
    ..lineTo(150, -120)
    ..lineTo(176, -120)
    ..lineTo(164, -32)
    ..close();
  c.drawPath(tail, Paint()..shader = Gradient.linear(const Offset(150, -120), const Offset(150, -32), const [Color(0xFF1A3A8A), Color(0xFFD7263D)]));
  c.drawPath(
    Path()
      ..moveTo(-40, -6)
      ..lineTo(60, -6)
      ..lineTo(110, 22)
      ..lineTo(90, 26)
      ..close(),
    fill(const Color(0xFFB8BEC8)),
  );
  shadedRect(c, const Rect.fromLTWH(40, 12, 40, 18), const Color(0xFF8A9098), radius: 8);
  for (final x in [-120.0, 30.0]) {
    c.drawLine(Offset(x, 4), Offset(x, 30), stroke(const Color(0xFF3A3C42), 3));
    c.drawCircle(Offset(x, 34), 6, fill(const Color(0xFF1A1A1E)));
  }
  // The air bridge reaching out to the forward door.
  final bridge = Path()
    ..moveTo(-210, -50)
    ..lineTo(-150, -44)
    ..lineTo(-150, -8)
    ..lineTo(-210, -10)
    ..close();
  c.drawPath(bridge, fill(const Color(0xFF8A8E96)));
  c.drawRect(const Rect.fromLTWH(-176, -38, 20, 22), fill(const Color(0xFF3A3E46)));
  c.drawLine(const Offset(-190, -8), const Offset(-190, 50), stroke(const Color(0xFF5A5E66), 4));
}

void _floorShine(Canvas c, Rect v) {
  // The bright window smeared down the polished floor.
  final r = Rect.fromLTRB(v.left, _floorY, v.right, _floorY + 160);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0x55F2C8A0), Color(0x00F2C8A0)]));
  for (var x = -360.0; x <= 360; x += 90) {
    c.drawRect(Rect.fromLTWH(x - 3, _floorY, 6, 120), Paint()..shader = Gradient.linear(Offset(0, _floorY), Offset(0, _floorY + 120), const [Color(0x33000000), Color(0x00000000)]));
  }
}

void _column(Canvas c, double x) {
  // One of KLIA's tapering columns, flaring into the roof.
  final col = Path()
    ..moveTo(x - 10, _floorY + 60)
    ..lineTo(x - 7, -180)
    ..quadraticBezierTo(x - 20, -260, x - 70, -300)
    ..lineTo(x + 70, -300)
    ..quadraticBezierTo(x + 20, -260, x + 7, -180)
    ..lineTo(x + 10, _floorY + 60)
    ..close();
  c.drawPath(col, Paint()..shader = Gradient.linear(Offset(x - 70, 0), Offset(x + 70, 0), const [Color(0xFFE8ECF0), Color(0xFFB8BEC6), Color(0xFF8A9098)], const [0, 0.5, 1]));
  contactShadow(c, Rect.fromLTRB(x - 16, _floorY + 54, x + 16, _floorY + 62), opacity: 0.3);
}

void _sign(Canvas c, double t) {
  // The gate sign, hanging: yellow C17 on black, and the flight line.
  for (final x in [-80.0, 80.0]) {
    c.drawLine(Offset(x, -400), Offset(x, -300), stroke(const Color(0xFF5A5E66), 2));
  }
  const r = Rect.fromLTRB(-90, -300, 90, -250);
  c.drawRect(r.shift(const Offset(0, 5)), fill(const Color(0x33000000)));
  shadedRect(c, r, const Color(0xFF1A1A1E), radius: 3);
  c.drawRect(const Rect.fromLTRB(-84, -294, -26, -256), fill(const Color(0xFFF2C94C)));
  segments(c, 'C17', const Rect.fromLTRB(-78, -288, -32, -262), const Color(0xFF1A1A1E));
  typeLines(c, const Rect.fromLTRB(-16, -290, 80, -258), color: const Color(0xFFF4F4F0), step: 9, seed: 7, weight: 3);
}

void _board(Canvas c) {
  // A departures screen on a stand by the gate desk.
  shadedRect(c, const Rect.fromLTWH(-114, 0, 8, 120), const Color(0xFF5A5E66));
  contactShadow(c, const Rect.fromLTRB(-130, 112, -90, 122), opacity: 0.3);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-150, -60, -70, 0), const Radius.circular(3)), fill(const Color(0xFF14161A)));
  const s = Rect.fromLTRB(-146, -56, -74, -4);
  glowScreen(c, s, const Color(0xFF0E2A5A), spill: 0.5);
  c.drawRect(Rect.fromLTWH(s.left, s.top, s.width, 8), fill(const Color(0xFFF2C94C)));
  for (var k = 0; k < 5; k++) {
    final y = s.top + 13 + k * 8.0;
    c.drawRect(Rect.fromLTWH(s.left + 4, y, 16, 3), fill(const Color(0xFFF4F4F0)));
    c.drawRect(Rect.fromLTWH(s.left + 24, y, 26, 3), fill(const Color(0xAAF4F4F0)));
    c.drawRect(Rect.fromLTWH(s.right - 16, y, 12, 3), fill(k == 0 ? const Color(0xFF3DDC84) : const Color(0xFFF2C94C)));
  }
}

void _seats(Canvas c) {
  // Two rows of linked gate seats in black leather and chrome.
  for (final (y, x0, n, s) in [(118.0, -150.0, 6, 0.85), (150.0, -190.0, 7, 1.0)]) {
    final w = 34 * s;
    contactShadow(c, Rect.fromLTRB(x0, y + 22 * s, x0 + n * (w + 4), y + 28 * s), opacity: 0.35);
    shadedRect(c, Rect.fromLTRB(x0, y + 14 * s, x0 + n * (w + 4), y + 18 * s), const Color(0xFFB8BEC8));
    for (var i = 0; i < n; i++) {
      final x = x0 + i * (w + 4);
      shadedRect(c, Rect.fromLTWH(x, y - 24 * s, w, 22 * s), const Color(0xFF26282C), light: Alignment.topCenter, radius: 4);
      shadedRect(c, Rect.fromLTWH(x, y - 4 * s, w, 10 * s), const Color(0xFF34363C), light: Alignment.topCenter, radius: 3);
      c.drawLine(Offset(x + w + 2, y - 10 * s), Offset(x + w + 2, y + 6 * s), stroke(const Color(0xFFC8CED6), 2));
    }
    for (final lx in [x0 + 10, x0 + n * (w + 4) - 14]) {
      c.drawLine(Offset(lx, y + 18 * s), Offset(lx - 4, y + 26 * s), stroke(const Color(0xFF8A9098), 3));
      c.drawLine(Offset(lx, y + 18 * s), Offset(lx + 4, y + 26 * s), stroke(const Color(0xFF8A9098), 3));
    }
  }
}

void _traveller(Canvas c) {
  // A lone traveller by the window, towing a suitcase.
  standing(c, const Rect.fromLTRB(128, 150, 156, 260), suit: const Color(0xFF3A3A40), shirt: const Color(0xFFE8E4DC), skin: const Color(0xFFB08A6A));
  c.drawLine(const Offset(154, 200), const Offset(164, 208), stroke(const Color(0xFF3A3A40), 4));
  c.drawLine(const Offset(164, 208), const Offset(170, 230), stroke(const Color(0xFF8A9098), 2));
  shadedRect(c, const Rect.fromLTRB(162, 228, 186, 258), const Color(0xFF7A2A3A), light: Alignment.centerLeft, radius: 4);
  for (final x in [166.0, 182.0]) {
    c.drawCircle(Offset(x, 259), 2, fill(const Color(0xFF1A1A1E)));
  }
  c.drawLine(const Offset(168, 236), const Offset(180, 236), stroke(const Color(0x33000000), 1));
}
