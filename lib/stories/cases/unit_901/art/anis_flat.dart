import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Unit 9-01, yours: warm wood-look floor, a soft blush wall, fairy lights
/// along the top, the window onto Cheras at night, your phone on the shelf,
/// Mum and Ayah's photo, a little table under printouts, your first sofa
/// and the money plant in its jam jar.

const double _wallBottom = -40;

void paintAnisFlat(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'u9_anis_wall', base: const Color(0xFFE8D2C4));
  floorPlane(c, v, _wallBottom, 'u9_anis_floor', (cv, r) => woodFloor(cv, r, const Color(0xFFB07A4A), cacheKey: 'u9_anis_boards'), depth: 300);
  cityWindow(c, const Rect.fromLTRB(-190, -340, -60, -236), t, 'u9_anis_city');
  _curtain(c, const Rect.fromLTRB(-208, -350, -184, -224));
  _curtain(c, const Rect.fromLTRB(-66, -350, -42, -224));
  _fairyLights(c, v, t);
  _photo(c);
  _shelf(c);
  _table(c);
  _rug(c);
  _sofa(c);
  // The money plant in its jam jar, on a stool.
  shadedRect(c, const Rect.fromLTRB(118, 132, 172, 142), const Color(0xFF9A6A40), light: Alignment.topCenter);
  for (final x in [124.0, 162.0]) {
    c.drawRect(Rect.fromLTWH(x, 142, 5, 30), fill(const Color(0xFF7A5030)));
  }
  plant(c, const Rect.fromLTRB(128, 104, 162, 132), potColor: const Color(0xFF8AB0A8), leaf: const Color(0xFF4A8A3A), seed: 11, height: 54);
  roomLight(c, v, const Offset(-40, -200), 600, tint: const Color(0xFFFFD8A8), strength: 0.35);
  finish(c, v, strength: 0.42);
}

void _curtain(Canvas c, Rect r) {
  for (var k = 0; k < 3; k++) {
    final x = r.left + k * r.width / 3;
    c.drawRect(Rect.fromLTWH(x, r.top, r.width / 3, r.height), fill(k.isEven ? const Color(0xFFF2E8D8) : const Color(0xFFD8CCB8)));
  }
}

void _fairyLights(Canvas c, Rect v, double t) {
  final path = Path()..moveTo(v.left, v.top + 30);
  final bulbs = <Offset>[];
  for (var k = 0; k <= 8; k++) {
    final x0 = v.left + k * v.width / 8;
    final x1 = x0 + v.width / 8;
    path.quadraticBezierTo((x0 + x1) / 2, v.top + 58, x1, v.top + 30);
    for (var j = 1; j < 4; j++) {
      final u = j / 4;
      final x = x0 + (x1 - x0) * u;
      final y = v.top + 30 + 28 * 4 * u * (1 - u) * 0.5 * 2;
      bulbs.add(Offset(x, y));
    }
  }
  c.drawPath(path, stroke(const Color(0xFF3A3A30), 1));
  for (var i = 0; i < bulbs.length; i++) {
    final twinkle = 0.7 + 0.3 * sin(t * 2 + i * 1.7);
    c.drawCircle(bulbs[i], 3, fill(Color.lerp(const Color(0xFFB8903A), const Color(0xFFFFE8A0), twinkle)!));
    lampGlow(c, bulbs[i], 14 * twinkle, const Color(0xFFFFD890));
  }
}

void _photo(Canvas c) {
  const f = Rect.fromLTRB(64, -256, 146, -186);
  c.drawRect(f.shift(const Offset(4, 6)), fill(const Color(0x33000000)));
  shadedRect(c, f, const Color(0xFF8A6A48));
  final p = f.deflate(7);
  c.drawRect(p, Paint()..shader = Gradient.linear(p.topCenter, p.bottomCenter, const [Color(0xFF8AC0E8), Color(0xFFE8E0C8), Color(0xFF7AA05A)], const [0, 0.55, 1]));
  // A kampung house, and Mum and Ayah squinting into the sun.
  c.drawRect(Rect.fromLTWH(p.left + 6, p.top + 16, 40, 20), fill(const Color(0xFFC89A6A)));
  c.drawPath(Path()
    ..moveTo(p.left + 2, p.top + 18)
    ..lineTo(p.left + 26, p.top + 4)
    ..lineTo(p.left + 50, p.top + 18)
    ..close(), fill(const Color(0xFF8A3A2A)));
  standing(c, Rect.fromLTWH(p.right - 34, p.top + 18, 12, 36), top: const Color(0xFF6A8AA0), tudung: const Color(0xFFD87A8A), skirt: true, legs: const Color(0xFF5A3A5A));
  standing(c, Rect.fromLTWH(p.right - 20, p.top + 16, 13, 38), top: const Color(0xFFE8E0D0), legs: const Color(0xFF3A3A40));
}

void _shelf(Canvas c) {
  // A floating shelf: your phone, a candle, a little pile of books.
  shelf(c, const Rect.fromLTRB(-168, -152, -66, -144), color: const Color(0xFFC89A6A));
  bottles(c, -166, -132, -152, 7, const [Color(0xFF8A5AA0), Color(0xFF5A8AC8), Color(0xFFE8A04A)]);
  final phone = RRect.fromRectAndRadius(const Rect.fromLTRB(-126, -186, -102, -152), const Radius.circular(4));
  c.drawRRect(phone, fill(const Color(0xFF1A1A1E)));
  c.drawRRect(phone.deflate(2), Paint()..shader = Gradient.linear(const Offset(0, -186), const Offset(0, -152), const [Color(0xFF3A6AA8), Color(0xFF8A5AC0)]));
  for (var k = 0; k < 4; k++) {
    c.drawRect(Rect.fromLTWH(-121, -180 + k * 6.0, 14, 3), fill(const Color(0xAAFFFFFF)));
  }
  c.drawCircle(const Offset(-104, -184), 3, fill(const Color(0xFFE84A4A)));
  for (var k = 0; k < 3; k++) {
    shadedRect(c, Rect.fromLTWH(-96, -154 - (k + 1) * 6.0, 26 - k * 2.0, 6), const [Color(0xFF3A6A8A), Color(0xFFC85A4A), Color(0xFFE8C87A)][k], light: Alignment.topCenter);
  }
}

void _table(Canvas c) {
  // The little table against the wall, buried under printouts.
  const top = Rect.fromLTRB(-44, -76, 94, -66);
  for (final x in [-36.0, 82.0]) {
    c.drawRect(Rect.fromLTWH(x, -66, 6, 28), fill(const Color(0xFF7A5030)));
  }
  contactShadow(c, const Rect.fromLTRB(-44, -48, 94, -38), opacity: 0.35);
  shadedRect(c, top, const Color(0xFFB8885A), light: Alignment.topCenter);
  for (var k = 0; k < 5; k++) {
    paper(c, Rect.fromLTWH(-36 + k * 24.0, -100 + hash(k) * 8, 26, 22), turn: (hash(k + 9) - 0.5) * 0.5, seed: 30 + k);
  }
  // A mug and a pen.
  c.drawRect(const Rect.fromLTRB(70, -94, 84, -76), fill(const Color(0xFFE8E0D0)));
  c.drawLine(const Offset(-10, -78), const Offset(14, -84), stroke(const Color(0xFF2A4A8A), 2));
}

void _rug(Canvas c) {
  final rug = Path()
    ..moveTo(-170, 120)
    ..lineTo(150, 120)
    ..lineTo(190, 220)
    ..lineTo(-210, 220)
    ..close();
  c.drawPath(rug, fill(const Color(0xFFD8C0A0)));
  c.drawPath(rug, stroke(const Color(0xFFB8906A), 4));
  for (var k = 1; k < 5; k++) {
    final y = 120 + k * 20.0;
    c.drawLine(Offset(-170 - k * 8.0, y), Offset(150 + k * 8.0, y), stroke(const Color(0x22704A2A), 2));
  }
}

void _sofa(Canvas c) {
  // A two-seater in mustard velvet, with a cushion and a folded throw.
  const back = Rect.fromLTRB(-178, 40, 18, 88);
  const seat = Rect.fromLTRB(-182, 84, 22, 116);
  contactShadow(c, const Rect.fromLTRB(-182, 126, 22, 140), opacity: 0.5);
  for (final x in [-176.0, 10.0]) {
    c.drawRect(Rect.fromLTWH(x, 128, 6, 10), fill(const Color(0xFF3A2A1A)));
  }
  shadedRect(c, back, const Color(0xFFC8962E), radius: 10);
  c.drawLine(const Offset(-80, 46), const Offset(-80, 86), stroke(const Color(0x33000000), 2));
  shadedRect(c, seat, const Color(0xFFD8A63E), light: Alignment.topCenter, radius: 6);
  shadedRect(c, const Rect.fromLTRB(-188, 62, -166, 128), const Color(0xFFB8862A), radius: 8);
  shadedRect(c, const Rect.fromLTRB(10, 62, 32, 128), const Color(0xFFB8862A), radius: 8);
  c.save();
  c.translate(-140, 72);
  c.rotate(-0.2);
  shadedRect(c, const Rect.fromLTWH(-16, -14, 32, 28), const Color(0xFF5A8A8A), radius: 6);
  c.restore();
  shadedRect(c, const Rect.fromLTRB(-40, 82, 2, 98), const Color(0xFFE8DCC8), radius: 3);
}
