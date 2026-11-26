import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The laundry room at the stairwell end: one tired tube, pale green tiles,
/// a folding rack hung with work shirts and the white cardigan, two coin
/// washers under a shelf of softeners, a low bench, and the squeaky door.

const double _wallBottom = -10;

void paintLaundry(Canvas c, Rect v, double t) {
  cachedDrawing(c, Rect.fromLTRB(v.left, v.top, v.right, _wallBottom), _wallTiles, cacheKey: 'u9_laundry_wall');
  floorPlane(c, v, _wallBottom, 'u9_laundry_floor', tiles(base: const Color(0xFF8A9088), size: 56), depth: 280);
  // The tube, with a flicker now and then.
  final flick = sin(t * 23) > 0.96 ? 0.4 : 1.0;
  tube(c, Rect.fromCenter(center: Offset(0, v.top + 22), width: 110, height: 7), lit: flick > 0.5);
  _window(c, t);
  _shelfAndWashers(c, t);
  _rack(c, t);
  _bench(c);
  // The door, swung in on your left.
  door(c, Rect.fromLTRB(-206, 104, -96, v.bottom + 20), leaf: const Color(0xFF8A9AA0), handleLeft: false);
  c.drawRect(Rect.fromLTRB(-96, 104, -84, v.bottom + 20), fill(const Color(0xFF2A2C2E)));
  roomLight(c, v, Offset(0, v.top + 22), 560, tint: const Color(0xFFE8F4E8), strength: 0.55 * flick + 0.1);
  finish(c, v, strength: 0.5);
}

void _wallTiles(Canvas cv, Rect r) {
  cv.drawRect(r, fill(const Color(0xFFB8C8C0)));
  const s = 22.0;
  var i = 0;
  for (var y = r.height; y > -s; y -= s) {
    for (var x = 0.0; x < r.width; x += s) {
      final tone = (hash(i++) - 0.5) * 0.06;
      cv.drawRect(Rect.fromLTWH(x + 1, y - s + 1, s - 2, s - 2), fill(tone > 0 ? lighten(const Color(0xFFC0D0C8), tone) : darken(const Color(0xFFC0D0C8), -tone)));
    }
  }
  // Damp creeping up from the floor.
  cv.drawRect(Rect.fromLTWH(0, r.height - 60, r.width, 60), Paint()..shader = Gradient.linear(Offset(0, r.height - 60), Offset(0, r.height), const [Color(0x00000000), Color(0x30403820)]));
}

void _window(Canvas c, double t) {
  // A high louvred window onto the stairwell's dark.
  const r = Rect.fromLTRB(-40, -340, 60, -290);
  shadedRect(c, r.inflate(4), const Color(0xFFC8CCD0));
  c.drawRect(r, fill(const Color(0xFF1E2430)));
  for (var y = r.top + 6; y < r.bottom; y += 9) {
    c.drawRect(Rect.fromLTRB(r.left, y, r.right, y + 4), fill(const Color(0x55B8C8D8)));
  }
}

void _shelfAndWashers(Canvas c, double t) {
  shelf(c, const Rect.fromLTRB(22, -206, 188, -198), color: const Color(0xFFB8B0A0));
  bottles(c, 24, 186, -206, 3, const [Color(0xFF4AA0E8), Color(0xFFE88AB0), Color(0xFFF2F2F0), Color(0xFF8AC85A), Color(0xFFE8C84A)]);
  for (var k = 0; k < 2; k++) {
    final m = Rect.fromLTWH(24 + k * 84.0, -146, 78, 128);
    contactShadow(c, m, opacity: 0.5);
    shadedRect(c, m, const Color(0xFFE8ECEC), radius: 4);
    c.drawRect(Rect.fromLTWH(m.left + 4, m.top + 4, m.width - 8, 16), fill(const Color(0xFFC8CCCC)));
    c.drawRect(Rect.fromLTWH(m.left + 8, m.top + 8, 22, 8), fill(const Color(0xFF2A3A2A)));
    c.drawCircle(Offset(m.right - 14, m.top + 12), 4, fill(const Color(0xFF6A6E72)));
    final drum = Offset(m.center.dx, m.top + 72);
    c.drawCircle(drum, 28, fill(const Color(0xFFB8BCBE)));
    c.drawCircle(drum, 22, Paint()..shader = Gradient.radial(drum.translate(-6, -6), 26, const [Color(0xFF6A8AA0), Color(0xFF1E2A34)]));
    c.drawCircle(drum, 22, stroke(const Color(0x88FFFFFF), 1.5));
  }
  // The broken one.
  paper(c, const Rect.fromLTRB(118, -70, 168, -52), color: const Color(0xFFF8F0D0), seed: 4, ink: const Color(0xFFC8302A));
}

void _rack(Canvas c, double t) {
  // A folding steel rack, three rails, and Friday's washing.
  const l = -186.0, r = -46.0;
  for (final x in [l, r]) {
    c.drawLine(Offset(x, -246), Offset(x - 8, 20), stroke(const Color(0xFFA8AEB2), 3));
    c.drawLine(Offset(x, -246), Offset(x + 8, 20), stroke(const Color(0xFF8A9096), 3));
  }
  contactShadow(c, const Rect.fromLTRB(l - 10, 10, r + 10, 24), opacity: 0.4);
  for (final y in [-240.0, -150.0, -36.0]) {
    c.drawLine(Offset(l, y), Offset(r, y), stroke(const Color(0xFFC8CED2), 3));
  }
  // Shirts on the top rail.
  for (var k = 0; k < 3; k++) {
    final x = l + 8 + k * 30.0;
    final sway = sin(t * 0.8 + k) * 1.5;
    final col = const [Color(0xFFE8EEF4), Color(0xFF8AA8C8), Color(0xFFF2E8E0)][k];
    c.drawPath(Path()
      ..moveTo(x, -240)
      ..lineTo(x + 26, -240)
      ..lineTo(x + 24 + sway, -170)
      ..lineTo(x + 2 + sway, -170)
      ..close(), Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + 26, 0), [lighten(col, 0.1), darken(col, 0.12)]));
  }
  // A towel on the middle rail.
  c.drawRect(const Rect.fromLTRB(-150, -150, -96, -96), fill(const Color(0xFFE8A04A)));
  for (var y = -144.0; y < -98; y += 8) {
    c.drawLine(Offset(-150, y), Offset(-96, y), stroke(const Color(0x22000000), 1));
  }
  // The low rail: where the cardigan hung. A police slip is clipped there
  // now, and the empty peg.
  paper(c, const Rect.fromLTRB(-150, -30, -100, 0), color: const Color(0xFFF8F4E8), seed: 12, ink: const Color(0xFF2A2A6A));
  c.drawRect(const Rect.fromLTRB(-130, -38, -122, -26), fill(const Color(0xFFE84A6A)));
  c.drawRect(const Rect.fromLTRB(-180, -36, -160, -12), fill(const Color(0xFFF4F4F2)));
  c.drawRect(const Rect.fromLTRB(-90, -38, -84, -28), fill(const Color(0xFF4AA0E8)));
}

void _bench(Canvas c) {
  // A low wooden bench: a laundry basket, a box of pegs, a bare end.
  const top = Rect.fromLTRB(40, 56, 192, 66);
  for (final x in [48.0, 180.0]) {
    c.drawRect(Rect.fromLTWH(x, 66, 6, 34), fill(const Color(0xFF6A4A30)));
  }
  contactShadow(c, const Rect.fromLTRB(40, 90, 192, 102), opacity: 0.35);
  shadedRect(c, top, const Color(0xFF9A7048), light: Alignment.topCenter);
  final basket = Rect.fromLTRB(50, 22, 106, 56);
  c.drawRRect(RRect.fromRectAndRadius(basket, const Radius.circular(4)), fill(const Color(0xFF4A8AC8)));
  for (var x = basket.left + 6; x < basket.right; x += 8) {
    c.drawLine(Offset(x, basket.top + 6), Offset(x, basket.bottom - 4), stroke(const Color(0xFF2A5A8A), 2));
  }
  c.drawOval(Rect.fromLTRB(basket.left + 4, basket.top - 6, basket.right - 4, basket.top + 8), fill(const Color(0xFFE8E0D8)));
  shadedRect(c, const Rect.fromLTRB(116, 42, 142, 56), const Color(0xFFE8C84A), radius: 2);
}
