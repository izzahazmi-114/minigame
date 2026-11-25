import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The pantry: white tiles under a humming tube, mugs on hooks over the
/// big steel tea urn, tins on the shelves, a steel counter with Nurul's
/// half-poured teh tarik and her note, and the pedal bin below.

const double _counterBack = -24, _counterFront = 86, _counterBase = 168;

void paintPantry(Canvas c, Rect v, double t) {
  cachedDrawing(c, Rect.fromLTRB(v.left, v.top, v.right, _counterBack), _tiles, cacheKey: 'nt_pantry_tiles');
  floorPlane(c, v, _counterBase - 20, 'nt_pantry_floor', _chequer, depth: 260);
  _tube(c, v);
  _window(c, t);
  _shelves(c);
  _mugHooks(c);
  _counter(c, v);
  _urn(c, t);
  _teh(c);
  _note(c);
  _bin(c);
  roomLight(c, v, const Offset(0, -300), 640, tint: const Color(0xFFE8F4FF), strength: 0.3);
  finish(c, v, strength: 0.4);
}

void _tiles(Canvas cv, Rect r) {
  cv.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFCAD0CC), Color(0xFFE6EAE4)]));
  const s = 24.0;
  for (var y = r.height; y > -s; y -= s) {
    for (var x = 0.0; x < r.width; x += s) {
      final i = (x ~/ s) * 31 + (y ~/ s);
      final tone = (hash(i) - 0.5) * 0.06;
      cv.drawRect(Rect.fromLTWH(x + 1, y - s + 1, s - 2, s - 2), fill(tone > 0 ? lighten(const Color(0xFFDDE2DC), tone) : darken(const Color(0xFFDDE2DC), -tone)));
    }
  }
  final grout = stroke(const Color(0x33606860), 1);
  for (var x = 0.0; x < r.width; x += s) {
    cv.drawLine(Offset(x, 0), Offset(x, r.height), grout);
  }
  for (var y = r.height; y > 0; y -= s) {
    cv.drawLine(Offset(0, y), Offset(r.width, y), grout);
  }
  // A band of green tiles at counter height.
  cv.drawRect(Rect.fromLTWH(0, r.height - 30, r.width, 12), fill(const Color(0xFF3A7A5A)));
}

void _chequer(Canvas cv, Rect r) {
  const s = 40.0;
  for (var y = 0.0; y < r.height; y += s) {
    for (var x = 0.0; x < r.width; x += s) {
      final dark = ((x ~/ s) + (y ~/ s)).isEven;
      cv.drawRect(Rect.fromLTWH(x, y, s, s), fill(dark ? const Color(0xFF2A2C2E) : const Color(0xFFB8B4A8)));
    }
  }
  for (var i = 0; i < 30; i++) {
    cv.drawOval(Rect.fromCenter(center: Offset(hash(i + 50) * r.width, hash(i + 90) * r.height), width: 30 + hash(i) * 40, height: 10), fill(const Color(0x14000000)));
  }
}

void _tube(Canvas c, Rect v) {
  const r = Rect.fromLTRB(-90, -366, 90, -358);
  shadedRect(c, r.inflate(3), const Color(0xFF9AA0A6), radius: 2);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fill(const Color(0xFFF6FBFF)));
  lampGlow(c, r.center, 220, const Color(0xFFDDF0FF));
}

void _window(Canvas c, double t) {
  // A small window high on the wall, its blind half down.
  const r = Rect.fromLTRB(110, -330, 190, -260);
  trainWindow(c, r, t, blind: 0.5, moonX: 0.5);
}

void _shelves(Canvas c) {
  // Tins of Milo and condensed milk, a sugar jar, packets of tea.
  for (final (l, r, y) in const [(-206.0, -86.0, -262.0), (-206.0, -86.0, -196.0)]) {
    shadedRect(c, Rect.fromLTRB(l, y, r, y + 7), const Color(0xFF9AA0A6), light: Alignment.topCenter);
    c.drawRect(Rect.fromLTRB(l, y + 7, r, y + 12), fill(const Color(0x33000000)));
    var x = l + 6;
    var i = y.toInt().abs();
    while (x < r - 16) {
      final w = 14 + hash(i) * 10, h = 22 + hash(i + 7) * 20;
      final col = [const Color(0xFF2A7A3A), const Color(0xFFD8C8A0), const Color(0xFFB03028), const Color(0xFF3A5AA0), const Color(0xFFE8B030)][i % 5];
      shadedRect(c, Rect.fromLTWH(x, y - h, w, h), col, light: Alignment.centerLeft, radius: 2);
      c.drawRect(Rect.fromLTWH(x + 2, y - h * 0.65, w - 4, h * 0.3), fill(const Color(0x55FFFFFF)));
      x += w + 3;
      i++;
    }
  }
}

void _mugHooks(Canvas c) {
  // A brass rail of hooks above the urn, a clean mug on each.
  c.drawLine(const Offset(-70, -170), const Offset(70, -170), stroke(kBrass, 3));
  for (var k = 0; k < 6; k++) {
    final x = -60 + k * 24.0;
    c.drawLine(Offset(x, -170), Offset(x, -160), stroke(const Color(0xFF8A6A33), 1.6));
    final m = Rect.fromLTWH(x - 8, -158, 16, 18);
    c.drawRRect(RRect.fromRectAndRadius(m, const Radius.circular(2)), Paint()..shader = Gradient.linear(m.centerLeft, m.centerRight, const [Color(0xFFFFFFFF), Color(0xFFC8C4B8)]));
    c.drawRect(Rect.fromLTWH(m.left, m.top + 6, m.width, 3), fill(k.isEven ? const Color(0xFF2A5AA0) : const Color(0xFFB03028)));
    c.drawArc(Rect.fromLTWH(m.right - 3, m.top + 3, 8, 10), -pi / 2, pi, false, stroke(const Color(0xFFD8D4C8), 2));
  }
}

void _counter(Canvas c, Rect v) {
  final l = v.left - 20, r = v.right + 20;
  final top = Path()
    ..moveTo(l, _counterBack)
    ..lineTo(r, _counterBack)
    ..lineTo(r, _counterFront)
    ..lineTo(l, _counterFront)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, _counterBack), const Offset(0, _counterFront), const [Color(0xFF8A9298), Color(0xFFD0D6DA), Color(0xFFA8B0B6)], const [0, 0.7, 1]));
  for (var i = 0; i < 6; i++) {
    c.drawLine(Offset(-200 + i * 80.0, _counterBack + 4), Offset(-216 + i * 86.0, _counterFront - 4), stroke(const Color(0x18FFFFFF), 6));
  }
  shadedRect(c, Rect.fromLTRB(l, _counterFront, r, _counterFront + 8), const Color(0xFFC8CED2), light: Alignment.topCenter);
  // Cupboard doors below.
  final face = Rect.fromLTRB(l, _counterFront + 8, r, _counterBase);
  c.drawRect(face, fill(const Color(0xFF3A5A4A)));
  for (var x = -670.0; x < r; x += 84) {
    if (x + 78 < l) continue;
    final d = Rect.fromLTWH(x, face.top + 6, 78, face.height - 14);
    shadedRect(c, d, const Color(0xFF4A6E5A), light: Alignment.topLeft);
    c.drawLine(Offset(d.right - 10, d.top + 16), Offset(d.right - 10, d.top + 36), stroke(kSteel, 3));
  }
  c.drawRect(Rect.fromLTRB(face.left, face.bottom - 6, face.right, face.bottom), fill(const Color(0xFF1A1E1C)));
}

void _urn(Canvas c, double t) {
  // The big steel tea urn, with its tap and a gauge glass.
  const body = Rect.fromLTRB(-50, -98, 50, -10);
  contactShadow(c, Rect.fromLTRB(body.left, body.bottom - 6, body.right, body.bottom + 4), opacity: 0.5);
  c.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(10)), Paint()..shader = Gradient.linear(body.centerLeft, body.centerRight, const [Color(0xFF6A7278), Color(0xFFE8ECEE), Color(0xFF9AA2A8), Color(0xFF5A6066)], const [0, 0.3, 0.7, 1]));
  c.drawOval(const Rect.fromLTRB(-52, -106, 52, -90), fill(const Color(0xFFB8C0C6)));
  c.drawOval(const Rect.fromLTRB(-14, -116, 14, -102), fill(const Color(0xFF8A9298)));
  brass(c, const Offset(0, -114), 4);
  for (final x in [-40.0, 40.0]) {
    c.drawLine(Offset(x, -70), Offset(x + (x < 0 ? -10 : 10), -60), stroke(const Color(0xFF1A1A1C), 4));
  }
  c.drawRect(const Rect.fromLTRB(28, -84, 34, -30), fill(const Color(0x88C8A060)));
  c.drawRect(const Rect.fromLTRB(28, -84, 34, -30), stroke(const Color(0xFF6A7076), 1));
  // Tap and a drip tray.
  shadedRect(c, const Rect.fromLTRB(-6, -34, 6, -22), kBrass, radius: 2);
  c.drawLine(const Offset(0, -24), const Offset(0, -16), stroke(const Color(0xFF8A6A33), 3));
  c.drawRect(const Rect.fromLTRB(-20, -10, 20, -4), fill(const Color(0xFF6A7076)));
  // Steam curling from the lid.
  for (var k = 0; k < 3; k++) {
    final ph = (t * 0.4 + k / 3) % 1.0;
    final y = -118 - ph * 60;
    c.drawPath(Path()
      ..moveTo(-6 + k * 6.0, y + 16)
      ..quadraticBezierTo(4 + sin(t + k) * 8, y + 6, -4 + k * 4.0, y - 6), stroke(Color.fromRGBO(255, 255, 255, 0.35 * (1 - ph)), 3));
  }
}

void _teh(Canvas c) {
  // A half-poured teh tarik: a steel jug and two mugs side by side.
  const jug = Rect.fromLTRB(92, 4, 116, 56);
  c.drawRRect(RRect.fromRectAndRadius(jug, const Radius.circular(4)), Paint()..shader = Gradient.linear(jug.centerLeft, jug.centerRight, const [Color(0xFF8A9298), Color(0xFFF0F4F6), Color(0xFF7A8288)], const [0, 0.4, 1]));
  c.drawLine(const Offset(116, 18), const Offset(124, 30), stroke(const Color(0xFF9AA2A8), 3));
  c.drawLine(const Offset(92, 6), const Offset(86, 0), stroke(const Color(0xFFB8C0C6), 3));
  for (final (x, full) in [(124.0, 0.5), (142.0, 0.0)]) {
    final m = Rect.fromLTWH(x, 34, 16, 26);
    c.drawRect(m, Paint()..shader = Gradient.linear(m.centerLeft, m.centerRight, const [Color(0xCCFFFFFF), Color(0xAAC8C4B8)]));
    if (full > 0) {
      c.drawRect(Rect.fromLTRB(m.left + 1, m.bottom - m.height * full, m.right - 1, m.bottom - 1), fill(const Color(0xFFC8925A)));
      c.drawRect(Rect.fromLTRB(m.left + 1, m.bottom - m.height * full - 2, m.right - 1, m.bottom - m.height * full + 1), fill(const Color(0xFFE8D2B0)));
    }
    c.drawRect(m, stroke(const Color(0x66FFFFFF), 1));
    c.drawOval(Rect.fromLTRB(m.left - 2, m.bottom - 2, m.right + 2, m.bottom + 3), fill(const Color(0x33000000)));
  }
}

void _note(Canvas c) {
  // Nurul's order pad, a line in her round hand, a pencil.
  paper(c, const Rect.fromLTRB(-162, 44, -88, 76), turn: -0.08, color: const Color(0xFFF8F2DC), seed: 81, ink: const Color(0xFF3A3A6A));
  c.drawRect(const Rect.fromLTRB(-162, 40, -90, 46), fill(const Color(0xFFC0302A)));
  c.drawLine(const Offset(-96, 70), const Offset(-70, 62), stroke(const Color(0xFFE0B040), 2.4));
}

void _bin(Canvas c) {
  // The pedal bin, lid ajar on torn cream pages and tea leaves.
  const r = Rect.fromLTRB(-144, 186, -66, 250);
  contactShadow(c, r, opacity: 0.55);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, const [Color(0xFF6A7278), Color(0xFFC8D0D4), Color(0xFF5A6268)], const [0, 0.35, 1]));
  c.drawOval(Rect.fromLTRB(r.left - 2, r.top - 8, r.right + 2, r.top + 8), fill(const Color(0xFF2A1E14)));
  for (var k = 0; k < 4; k++) {
    paper(c, Rect.fromLTWH(r.left + 8 + k * 14.0, r.top - 10 + (k.isEven ? 0 : 3), 16, 12), turn: (k - 1.5) * 0.4, color: const Color(0xFFF0E6CC), seed: 90 + k, ink: const Color(0xFF3A3A4A));
  }
  c.drawPath(Path()
    ..moveTo(r.left - 2, r.top - 2)
    ..lineTo(r.left + 10, r.top - 40)
    ..lineTo(r.right + 8, r.top - 30)
    ..lineTo(r.right + 2, r.top)
    ..close(), Paint()..shader = Gradient.linear(Offset(r.left, r.top - 40), Offset(r.right, r.top), const [Color(0xFFB8C0C6), Color(0xFF6A7278)]));
  shadedRect(c, Rect.fromLTRB(r.left + 10, r.bottom - 4, r.left + 30, r.bottom + 2), const Color(0xFF3A3E42), radius: 1);
}
