import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Padang Besar at dawn: a pink sky over the limestone hills of Perlis, the
/// platform canopy and its hanging station sign, the Bintang Timur standing
/// at the platform with its lamps still lit, and the police waiting.

const double _platformY = 60;

void paintPlatform(Canvas c, Rect v, double t) {
  cachedDrawing(c, Rect.fromLTRB(v.left, v.top, v.right, _platformY), _sky, cacheKey: 'nt_platform_sky');
  _train(c, v);
  floorPlane(c, v, _platformY, 'nt_platform_floor', _concrete, depth: 260);
  _canopy(c, v);
  _sign(c);
  _lampPost(c, -150);
  _lampPost(c, 150);
  _police(c, t);
  roomLight(c, v, const Offset(120, -160), 700, tint: const Color(0xFFFFB0A0), strength: 0.3);
  finish(c, v, strength: 0.4);
}

void _sky(Canvas cv, Rect r) {
  cv.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF2A3466), Color(0xFF7A5A8A), Color(0xFFE89A8A), Color(0xFFF6C890)], const [0, 0.22, 0.42, 0.56]));
  // The sun just under the hills, and a few lit clouds.
  final sun = Offset(r.width * 0.72, r.height * 0.56);
  cv.drawCircle(sun, 90, Paint()..shader = Gradient.radial(sun, 90, const [Color(0x88FFE8B0), Color(0x00FFE8B0)]));
  for (var i = 0; i < 6; i++) {
    final cl = Offset(hash(i + 10) * r.width, r.height * (0.18 + 0.2 * hash(i + 20)));
    cv.drawOval(Rect.fromCenter(center: cl, width: 80 + hash(i) * 90, height: 10 + hash(i + 1) * 8), fill(const Color(0x66FFC0A8)));
  }
  // Limestone hills: steep-sided, round-topped humps, and a nearer ridge.
  final hills = Path()..moveTo(0, r.height);
  var x = -30.0;
  var i = 0;
  while (x < r.width + 30) {
    final w = 50 + hash(i + 40) * 60, h = r.height * (0.36 + 0.1 * hash(i + 60));
    final base = r.height * 0.56;
    hills
      ..lineTo(x, base)
      ..cubicTo(x + w * 0.1, h, x + w * 0.9, h, x + w, base);
    x += w * 0.8;
    i++;
  }
  hills
    ..lineTo(r.width, r.height)
    ..close();
  cv.drawPath(hills, fill(const Color(0xFF5A4A6A)));
  final near = Path()..moveTo(0, r.height);
  for (var x = 0.0; x <= r.width + 20; x += 16) {
    near.lineTo(x, r.height * (0.55 + 0.03 * sin(x * 0.05) + 0.02 * hash((x / 16).floor() + 80)));
  }
  near
    ..lineTo(r.width, r.height)
    ..close();
  cv.drawPath(near, fill(const Color(0xFF3A3248)));
}

void _concrete(Canvas cv, Rect r) {
  cv.drawRect(r, fill(const Color(0xFF8A8478)));
  for (var i = 0; i < 700; i++) {
    cv.drawCircle(Offset(hash(i) * r.width, hash(i + 3000) * r.height), 0.8 + hash(i + 6000), fill((i.isEven ? const Color(0x33FFFFFF) : const Color(0x33000000))));
  }
  for (var x = 0.0; x < r.width; x += 80) {
    cv.drawLine(Offset(x, 60), Offset(x, r.height), stroke(const Color(0x44000000), 1.5));
  }
  // The platform edge: a yellow line and the stone coping.
  cv.drawRect(Rect.fromLTWH(0, 0, r.width, 24), fill(const Color(0xFFB8B2A4)));
  cv.drawRect(Rect.fromLTWH(0, 36, r.width, 8), fill(const Color(0xFFE8C030)));
}

void _train(Canvas c, Rect v) {
  // The Bintang Timur along the platform: cream and maroon, lamps still lit
  // behind its blinds.
  const top = -130.0, bottom = _platformY;
  final body = Rect.fromLTRB(v.left - 10, top, v.right + 10, bottom);
  c.drawRect(body, Paint()..shader = Gradient.linear(body.topCenter, body.bottomCenter, const [Color(0xFFB8B0A0), Color(0xFFE6DCC4), Color(0xFFC8BEA8)], const [0, 0.2, 1]));
  c.drawRect(Rect.fromLTRB(body.left, -50, body.right, -22), fill(const Color(0xFF6A1E22)));
  c.drawRect(Rect.fromLTRB(body.left, -18, body.right, -14), fill(const Color(0xFFC9A15B)));
  c.drawRect(Rect.fromLTRB(body.left, top - 10, body.right, top), Paint()..shader = Gradient.linear(const Offset(0, top - 10), const Offset(0, top), const [Color(0xFF6A6A66), Color(0xFF9A9A92)]));
  for (var x = -26.0 - 74 * 7; x < v.right; x += 74) {
    if (x > -40 && x < 40) continue;
    final w = Rect.fromLTWH(x, -116, 52, 56);
    c.drawRRect(RRect.fromRectAndRadius(w.inflate(4), const Radius.circular(10)), fill(const Color(0xFF8A9096)));
    c.drawRRect(RRect.fromRectAndRadius(w, const Radius.circular(8)), Paint()..shader = Gradient.linear(w.topCenter, w.bottomCenter, const [Color(0xFFFFD8A0), Color(0xFFC88A50)]));
    windowBlind(c, w, 0.4 + 0.3 * hash(x.toInt().abs()), color: const Color(0xFFE8D8B0));
    c.drawRRect(RRect.fromRectAndRadius(w, const Radius.circular(8)), fill(const Color(0x22FFFFFF)));
  }
  // The open door, a step down to the platform.
  const door = Rect.fromLTRB(-14, -122, 34, 52);
  c.drawRect(door.inflate(3), fill(const Color(0xFF5A5A56)));
  c.drawRect(door, Paint()..shader = Gradient.linear(door.topCenter, door.bottomCenter, const [Color(0xFFE8B070), Color(0xFF6A4A2A)]));
  for (final x in [door.left + 6, door.right - 6]) {
    c.drawLine(Offset(x, door.top + 20), Offset(x, door.bottom - 16), stroke(const Color(0xFFB8BEC4), 2));
  }
  c.drawRect(Rect.fromLTRB(body.left, bottom - 10, body.right, bottom), fill(const Color(0xFF2A2A28)));
  c.drawRect(Rect.fromLTRB(body.left, bottom - 4, body.right, bottom + 6), Paint()..shader = Gradient.linear(Offset(0, bottom - 4), Offset(0, bottom + 6), const [Color(0x88000000), Color(0x00000000)]));
}

void _canopy(Canvas c, Rect v) {
  // The platform canopy: a corrugated roof edge on green steel columns.
  final roof = Rect.fromLTRB(v.left, v.top, v.right, -300);
  c.drawRect(roof, Paint()..shader = Gradient.linear(roof.topCenter, roof.bottomCenter, const [Color(0xFF1E2620), Color(0xFF3A4A3E)]));
  for (var x = v.left; x < v.right; x += 12) {
    c.drawLine(Offset(x, -312), Offset(x, -300), stroke(const Color(0x33000000), 4));
  }
  shadedRect(c, Rect.fromLTRB(v.left, -304, v.right, -292), const Color(0xFF2E5A3E), light: Alignment.topCenter);
  // Fretted valance along the edge.
  for (var x = v.left; x < v.right; x += 14) {
    c.drawPath(Path()
      ..moveTo(x, -292)
      ..lineTo(x + 14, -292)
      ..lineTo(x + 7, -280)
      ..close(), fill(const Color(0xFF2E5A3E)));
  }
  for (final x in [-200.0, 200.0]) {
    shadedRect(c, Rect.fromLTRB(x - 7, -292, x + 7, v.bottom), const Color(0xFF2E5A3E), light: Alignment.centerLeft);
  }
}

void _sign(Canvas c) {
  // The station name on a sign hung from the canopy.
  for (final x in [-70.0, 70.0]) {
    c.drawLine(Offset(x, -292), Offset(x, -270), stroke(const Color(0xFF2A2A2A), 2));
  }
  const r = Rect.fromLTRB(-96, -272, 96, -232);
  c.drawRect(r.shift(const Offset(3, 4)), fill(const Color(0x55000000)));
  shadedRect(c, r.inflate(3), const Color(0xFF1E3A6A), radius: 2);
  c.drawRect(r, fill(const Color(0xFFF4F0E4)));
  cachedDrawing(c, r, (cv, local) {
    final pb = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: 20, fontWeight: FontWeight.bold))
      ..pushStyle(TextStyle(color: const Color(0xFF1E3A6A), letterSpacing: 2))
      ..addText('PADANG BESAR');
    final p = pb.build()..layout(ParagraphConstraints(width: local.width));
    cv.drawParagraph(p, Offset(0, (local.height - p.height) / 2));
  }, cacheKey: 'nt_platform_sign');
  c.drawLine(Offset(r.left + 4, r.bottom - 5), Offset(r.right - 4, r.bottom - 5), stroke(const Color(0xFFC0302A), 2));
}

void _lampPost(Canvas c, double x) {
  // A platform lamp, still on in the dawn.
  shadedRect(c, Rect.fromLTRB(x - 3, -170, x + 3, 150), const Color(0xFF2E5A3E), light: Alignment.centerLeft);
  c.drawOval(Rect.fromCenter(center: Offset(x, 150), width: 24, height: 8), fill(const Color(0x55000000)));
  final head = Offset(x, -176);
  c.drawPath(Path()
    ..moveTo(x - 14, -170)
    ..lineTo(x + 14, -170)
    ..lineTo(x + 8, -184)
    ..lineTo(x - 8, -184)
    ..close(), fill(const Color(0xFF2E5A3E)));
  c.drawOval(Rect.fromCenter(center: head.translate(0, 8), width: 18, height: 6), fill(const Color(0xFFFFF0C8)));
  lampGlow(c, head.translate(0, 10), 60, kLamp);
}

void _police(Canvas c, double t) {
  // Two officers waiting on the platform.
  const blue = Color(0xFF1E2A4A);
  standing(c, const Rect.fromLTRB(84, 28, 136, 196), suit: blue, cap: const Color(0xFF14182A), skin: kSkinDark);
  standing(c, const Rect.fromLTRB(140, 40, 188, 200), suit: blue, cap: const Color(0xFF14182A));
  // Belts and shoulder flashes.
  for (final (l, r, y) in const [(88.0, 132.0, 120.0), (144.0, 184.0, 126.0)]) {
    c.drawRect(Rect.fromLTRB(l + 6, y, r - 6, y + 5), fill(const Color(0xFF0E0E10)));
    c.drawRect(Rect.fromLTRB(l + 4, y - 64, l + 12, y - 58), fill(const Color(0xFFC0302A)));
  }
}
