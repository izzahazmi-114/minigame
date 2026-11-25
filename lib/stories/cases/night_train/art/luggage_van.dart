import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The luggage van at the very back: ribbed steel walls, a barred window on
/// the moon, parcels strapped to the roof on the left, the guard's radio on
/// its bracket, steel cages of post bags along the right, worn boards, and
/// a cracked phone in the dark behind the parcels.

const double _floorY = 40;
const Rect _window = Rect.fromLTRB(-40, -318, 60, -262);
const Offset _radioLed = Offset(176, -246);

void paintLuggageVan(Canvas c, Rect v, double t) {
  c.drawRect(Rect.fromLTRB(v.left, v.top, v.right, -340), Paint()..shader = Gradient.linear(Offset(0, v.top), const Offset(0, -340), const [Color(0xFF14181A), Color(0xFF4A5052)]));
  cachedDrawing(c, Rect.fromLTRB(v.left, -340, v.right, _floorY), _ribbedSteel, cacheKey: 'nt_van_wall');
  floorPlane(c, v, _floorY, 'nt_van_floor', planks(const Color(0xFF5A4630), 'nt_van_boards'));
  kickPlate(c, v, _floorY, color: const Color(0xFF4A4E50));
  _lamp(c);
  _barredWindow(c, t);
  _slidingDoor(c);
  roomLight(c, v, _window.center, 560, tint: kMoon, strength: 0.55);
  _parcels(c);
  _radio(c);
  _phone(c);
  _cages(c);
  finish(c, v, strength: 0.55);
}

void glowLuggageVan(Canvas c, Rect v, double t) {
  // Moonlight through the bars, striped across the boards.
  lampGlow(c, _window.center, 150, const Color(0xFF34507A));
  c.drawRect(_window, fill(const Color(0x334A6A9A)));
  final shaft = Path()
    ..moveTo(_window.left, _window.bottom)
    ..lineTo(_window.right, _window.bottom)
    ..lineTo(_window.right + 70, _floorY + 90)
    ..lineTo(_window.left + 40, _floorY + 90)
    ..close();
  windowLight(c, shaft, const Color(0xFF5A78A8));
  final s = passing(t);
  if (s > 0) lampGlow(c, _window.center, 120, Color.fromRGBO(255, 190, 110, 0.4 * s));
  // The radio's power light and the green glow of its dial.
  led(c, _radioLed, const Color(0xFFFF4A3A), t, rate: 0.7, radius: 30);
  lampGlow(c, const Offset(130, -236), 50, const Color(0xFF3A8A5A));
  c.drawRect(const Rect.fromLTRB(112, -244, 150, -230), fill(const Color(0xAA7AE0A0)));
}

void _ribbedSteel(Canvas cv, Rect r) {
  cv.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF55605A), Color(0xFF3A423E)]));
  for (var x = 0.0; x < r.width; x += 36) {
    cv.drawRect(Rect.fromLTWH(x, 0, 10, r.height), Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + 10, 0), const [Color(0xFF6A766E), Color(0xFF2E3632)]));
    for (var y = 12.0; y < r.height; y += 40) {
      cv.drawCircle(Offset(x + 22, y), 1.8, fill(const Color(0xFF2A302C)));
      cv.drawCircle(Offset(x + 21.4, y - 0.6), 1, fill(const Color(0x667A8A80)));
    }
  }
  // Scuffs, rust streaks and a stencilled van number.
  for (var i = 0; i < 26; i++) {
    final x = hash(i + 10) * r.width, y = hash(i + 30) * r.height;
    cv.drawLine(Offset(x, y), Offset(x + 1, y + 10 + hash(i) * 40), stroke(const Color(0x335A3A1A), 2 + hash(i + 3) * 2));
  }
  cv.drawRect(Rect.fromLTWH(0, r.height - 60, r.width, 3), fill(const Color(0x22000000)));
}

void _lamp(Canvas c) {
  // A caged bulkhead lamp, switched off.
  const at = Offset(-120, -352);
  c.drawOval(Rect.fromCenter(center: at, width: 34, height: 18), fill(const Color(0xFF6A6E66)));
  for (var k = -2; k <= 2; k++) {
    c.drawLine(at.translate(k * 6.0, -8), at.translate(k * 6.0, 8), stroke(const Color(0xFF2A2C2A), 1.4));
  }
}

void _barredWindow(Canvas c, double t) {
  shadedRect(c, _window.inflate(6), const Color(0xFF5A6460), radius: 3);
  nightGlass(c, _window, t, moonX: 0.6);
  for (var x = _window.left + 14; x < _window.right; x += 16) {
    c.drawLine(Offset(x, _window.top), Offset(x, _window.bottom), stroke(const Color(0xFF1A1E1C), 3.4));
    c.drawLine(Offset(x - 1, _window.top), Offset(x - 1, _window.bottom), stroke(const Color(0x447A8A80), 1));
  }
}

void _slidingDoor(Canvas c) {
  // The van's big sliding door, its runner and a heavy latch.
  const r = Rect.fromLTRB(-4, -240, 92, _floorY - 2);
  c.drawRect(r.inflate(3), fill(const Color(0xFF2A302C)));
  shadedRect(c, r, const Color(0xFF4E5A54));
  for (final y in [r.top + 60, r.top + 150]) {
    c.drawLine(Offset(r.left + 4, y), Offset(r.right - 4, y), stroke(const Color(0x55000000), 2));
  }
  shadedRect(c, Rect.fromLTRB(r.left - 30, r.top - 12, r.right + 30, r.top - 4), const Color(0xFF6A726E), light: Alignment.topCenter);
  shadedRect(c, Rect.fromLTRB(r.left + 6, r.center.dy - 6, r.left + 30, r.center.dy + 6), const Color(0xFF8A9298), radius: 2);
  c.drawRect(Rect.fromLTRB(r.left + 10, r.top + 14, r.left + 50, r.top + 34), fill(const Color(0xCCE8E0C0)));
  typeLines(c, Rect.fromLTRB(r.left + 13, r.top + 18, r.left + 47, r.top + 32), color: const Color(0xFFB03028), step: 5, seed: 111, weight: 2);
}

void _parcels(Canvas c) {
  // Parcels stacked to the roof, strapped with webbing.
  const boxes = [
    Rect.fromLTRB(-206, -60, -120, 40), Rect.fromLTRB(-118, -40, -34, 40), Rect.fromLTRB(-32, -10, 14, 40),
    Rect.fromLTRB(-200, -148, -132, -60), Rect.fromLTRB(-130, -120, -46, -40), Rect.fromLTRB(-44, -70, 10, -10),
    Rect.fromLTRB(-196, -226, -112, -148), Rect.fromLTRB(-110, -190, -50, -120), Rect.fromLTRB(-48, -122, 4, -70),
    Rect.fromLTRB(-186, -318, -116, -226), Rect.fromLTRB(-114, -266, -54, -190),
  ];
  contactShadow(c, const Rect.fromLTRB(-210, 30, 18, 46), opacity: 0.6);
  for (var i = 0; i < boxes.length; i++) {
    final b = boxes[i];
    final col = [const Color(0xFF9A7A50), const Color(0xFF8A6A42), const Color(0xFFB08A5A), const Color(0xFF7A5E3A)][i % 4];
    shadedRect(c, b, col, light: Alignment.topLeft, radius: 1);
    // String, a label and a stamp.
    c.drawLine(Offset(b.center.dx, b.top), Offset(b.center.dx, b.bottom), stroke(const Color(0xAAE8D8B0), 1.2));
    c.drawLine(Offset(b.left, b.center.dy), Offset(b.right, b.center.dy), stroke(const Color(0xAAE8D8B0), 1.2));
    if (hash(i + 120) > 0.35) {
      final l = Rect.fromLTWH(b.left + 6, b.top + 6, min(26, b.width * 0.4), min(16, b.height * 0.3));
      c.drawRect(l, fill(const Color(0xFFF0EAD8)));
      typeLines(c, l.deflate(3), color: const Color(0xFF3A3A4A), step: 3, seed: i * 5, weight: 0.9);
    }
    if (hash(i + 140) > 0.6) c.drawCircle(Offset(b.right - 12, b.bottom - 12), 5, stroke(const Color(0x99B03028), 1.4));
  }
  // Two orange straps cinched to rings on the wall.
  for (final y in [-180.0, -30.0]) {
    c.drawLine(Offset(-212, y), Offset(18, y + 10), stroke(const Color(0xFFD0702A), 6)..strokeCap = StrokeCap.butt);
    shadedRect(c, Rect.fromCenter(center: Offset(-80, y + 5), width: 14, height: 10), kSteel, radius: 2);
  }
}

void _radio(Canvas c) {
  // The guard's radio on its wall bracket, handset on its hook.
  shadedRect(c, const Rect.fromLTRB(100, -204, 192, -196), kSteel, light: Alignment.topCenter);
  c.drawLine(const Offset(106, -196), const Offset(120, -170), stroke(kSteel, 3));
  c.drawLine(const Offset(186, -196), const Offset(172, -170), stroke(kSteel, 3));
  const body = Rect.fromLTRB(104, -258, 188, -204);
  wallShadow(c, body);
  shadedRect(c, body, const Color(0xFF2A2E2C), radius: 4);
  c.drawRect(const Rect.fromLTRB(110, -246, 152, -228), fill(const Color(0xFF1A2A1E)));
  c.drawRect(const Rect.fromLTRB(112, -244, 150, -230), fill(const Color(0xFF3A6A4A)));
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(116 + k * 7.0, -242), Offset(116 + k * 7.0, -236), stroke(const Color(0xFF1A2A1E), 1));
  }
  for (final x in [160.0, 176.0]) {
    brass(c, Offset(x, -222), 4.4);
  }
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(112, -222 + k * 4.0), Offset(150, -222 + k * 4.0), stroke(const Color(0xFF3E4442), 1.6));
  }
  c.drawCircle(_radioLed, 2, fill(const Color(0xFF8A2A1A)));
  // Handset and its coiled cord.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(92, -268, 104, -224), const Radius.circular(5)), fill(const Color(0xFF1A1C1C)));
  final cord = Path()..moveTo(98, -224);
  for (var k = 1; k <= 8; k++) {
    cord.quadraticBezierTo(92 + (k.isEven ? 0 : 10), -220 + k * 3.0, 100 + k * 0.5, -218 + k * 3.0);
  }
  c.drawPath(cord, stroke(const Color(0xFF1A1C1C), 1.6));
  c.drawLine(const Offset(150, -258), const Offset(156, -300), stroke(const Color(0xFF1A1C1C), 2.4));
}

void _phone(Canvas c) {
  // A slumped post bag in the dark behind the parcels. Nurul's phone lies
  // under its edge, a black case with only one corner showing.
  c.save();
  c.translate(-104, 166);
  c.rotate(-0.3);
  c.scale(1, 0.7);
  const r = Rect.fromLTRB(-30, -16, 30, 16);
  c.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(2, 4)), const Radius.circular(5)), fill(const Color(0x77000000)));
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), fill(const Color(0xFF16161A)));
  c.drawRRect(RRect.fromRectAndRadius(r.deflate(3), const Radius.circular(3)), fill(const Color(0xFF0C0D10)));
  c.drawLine(const Offset(18, -15), const Offset(28, -6), stroke(const Color(0x22FFFFFF), 1));
  c.restore();
  final sack = Path()
    ..moveTo(-214, 184)
    ..quadraticBezierTo(-212, 126, -170, 122)
    ..quadraticBezierTo(-132, 124, -112, 150)
    ..quadraticBezierTo(-98, 168, -104, 186)
    ..close();
  contactShadow(c, const Rect.fromLTRB(-214, 176, -100, 188), opacity: 0.5);
  c.drawPath(sack, Paint()..shader = Gradient.linear(const Offset(-214, 0), const Offset(-100, 0), const [Color(0xFF7A7A70), Color(0xFF4A4A44)]));
  c.drawPath(Path()
    ..moveTo(-186, 130)
    ..quadraticBezierTo(-176, 150, -184, 178), stroke(const Color(0x33000000), 3));
  c.drawLine(const Offset(-172, 124), const Offset(-160, 116), stroke(const Color(0xFF2A2A26), 2.4));
  c.drawRect(const Rect.fromLTWH(-156, 150, 20, 12), fill(const Color(0xFFD8D0B8)));
}

void _cages(Canvas c) {
  // Steel roll cages of grey post bags, strapped in rows.
  for (var k = 0; k < 2; k++) {
    final r = Rect.fromLTWH(52 + k * 72.0, 60, 66, 148);
    contactShadow(c, Rect.fromLTRB(r.left, r.bottom - 8, r.right, r.bottom + 6), opacity: 0.6);
    c.drawRect(r, fill(const Color(0xFF1A1E1C)));
    // Sacks inside.
    for (var s = 0; s < 3; s++) {
      final b = Rect.fromLTWH(r.left + 4, r.top + 8 + s * 46.0, r.width - 8, 42);
      c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(12)), Paint()..shader = Gradient.linear(b.topLeft, b.bottomRight, const [Color(0xFF8A8A80), Color(0xFF4A4A44)]));
      c.drawLine(Offset(b.center.dx - 6, b.top + 2), Offset(b.center.dx + 4, b.top + 10), stroke(const Color(0xFF2A2A26), 2));
      if ((s + k).isEven) c.drawRect(Rect.fromLTWH(b.left + 10, b.top + 14, 18, 11), fill(const Color(0xFFE8E0C8)));
    }
    final mesh = stroke(const Color(0xFFA8B0B4), 1.4);
    for (var x = r.left; x <= r.right + 0.1; x += 11) {
      c.drawLine(Offset(x, r.top), Offset(x, r.bottom), mesh);
    }
    for (var y = r.top; y <= r.bottom + 0.1; y += 18.5) {
      c.drawLine(Offset(r.left, y), Offset(r.right, y), mesh);
    }
    shadedRect(c, Rect.fromLTRB(r.left - 2, r.top - 4, r.right + 2, r.top + 2), kSteel, light: Alignment.topCenter);
    for (final x in [r.left + 8, r.right - 8]) {
      c.drawCircle(Offset(x, r.bottom + 4), 4.4, fill(const Color(0xFF1A1A1C)));
    }
  }
  c.drawLine(const Offset(46, 118), const Offset(196, 112), stroke(const Color(0xFFD0702A), 5)..strokeCap = StrokeCap.butt);
}
