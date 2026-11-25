import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Carriage B: open berths in two tiers behind green curtains, a blue night
/// light in the roof, one curtain glowing from a reading lamp, the uncle in
/// B10 peering out, and Wei Jie's ticket tucked into the curtain of B09.

const double _floorY = 76;
const double _upperTop = -318, _upperBottom = -184;
const double _lowerTop = -150, _lowerBottom = 58;

/// Each bay's left and right edge, and its two berth numbers (upper, lower).
const List<(double, double, String, String)> _bays = [(-226, -94, '10', '09'), (-84, 30, '12', '11'), (40, 214, '14', '13')];

void paintCarriageB(Canvas c, Rect v, double t) {
  ceiling(c, v, -340, base: const Color(0xFFA89C84));
  panelling(c, Rect.fromLTRB(v.left, -340, v.right, _floorY), 'nt_carriage_b_wall', pitch: 64, base: const Color(0xFF5A3420));
  floorPlane(c, v, _floorY, 'nt_carriage_b_floor', lino(base: const Color(0xFF465048)));
  kickPlate(c, v, _floorY);
  for (final x in [-130.0, 100.0]) {
    _nightLight(c, Offset(x, -360));
  }
  for (var i = 0; i < _bays.length; i++) {
    _bay(c, i, t);
  }
  _neighbour(c);
  _ticket(c);
  _plates(c);
  _underBerths(c);
  roomLight(c, v, const Offset(0, -200), 560, tint: kMoon, strength: 0.55);
  finish(c, v);
}

void glowCarriageB(Canvas c, Rect v, double t) {
  for (final x in [-130.0, 100.0]) {
    lampGlow(c, Offset(x, -354), 150, const Color(0xFF3A5A9A));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, -360), width: 40, height: 7), const Radius.circular(3)), fill(const Color(0xFF9AB8F0)));
  }
  // Someone reading late behind the curtain of B13: the cloth glows.
  final k = 0.95 + 0.05 * sin(t * 2.3);
  lampGlow(c, const Offset(150, -60), 130 * k, const Color(0xFFB08040));
  c.drawRect(const Rect.fromLTRB(60, _lowerTop, 206, _lowerBottom), Paint()..shader = Gradient.radial(const Offset(150, -60), 110, const [Color(0x55FFC27A), Color(0x00FFC27A)]));
  // A radio's tuning dial on the ledge of B11, turned very low.
  lampGlow(c, const Offset(-20, -162), 30, const Color(0xFFFF9A40));
  c.drawRect(const Rect.fromLTRB(-28, -166, -12, -160), fill(const Color(0xFFFFB060)));
}

void _nightLight(Canvas c, Offset p) {
  final r = Rect.fromCenter(center: p, width: 48, height: 12);
  shadedRect(c, r, const Color(0xFF8A8E92), radius: 4);
  c.drawRRect(RRect.fromRectAndRadius(r.deflate(3), const Radius.circular(3)), fill(const Color(0xFF6A84B4)));
}

void _bay(Canvas c, int i, double t) {
  final (l, r, up, low) = _bays[i];
  // The berth box: a dark recess, the upper berth's ledge, a step ladder.
  c.drawRect(Rect.fromLTRB(l, _upperTop - 6, r, _lowerBottom + 10), fill(const Color(0xFF140C08)));
  shadedRect(c, Rect.fromLTRB(l - 4, _upperBottom, r + 4, _upperBottom + 18), kVarnish, light: Alignment.topCenter);
  c.drawRect(Rect.fromLTRB(l - 4, _upperBottom + 18, r + 4, _upperBottom + 22), fill(const Color(0xFF9A7A40)));
  shadedRect(c, Rect.fromLTRB(l - 4, _lowerBottom, r + 4, _floorY - 2), kVarnishDark, light: Alignment.topCenter);
  berthCurtain(c, Rect.fromLTRB(l + 2, _upperTop, r - 2, _upperBottom - 2), t, seed: i * 3);
  berthCurtain(c, Rect.fromLTRB(l + 2, _lowerTop, r - 2, _lowerBottom - 2), t, seed: i * 3 + 1);
  // Varnished bulkheads either side.
  for (final x in [l - 10, r]) {
    shadedRect(c, Rect.fromLTRB(x, _upperTop - 12, x + 10, _floorY - 2), kVarnish, light: Alignment.centerLeft);
  }
  // A chrome ladder up to the top berth.
  if (i < 2) {
    final x = r - 14;
    c.drawLine(Offset(x, _upperBottom + 22), Offset(x - 4, _lowerTop + 30), stroke(const Color(0xFFB0B4B8), 2.4));
    c.drawLine(Offset(x + 10, _upperBottom + 22), Offset(x + 6, _lowerTop + 30), stroke(const Color(0xFFB0B4B8), 2.4));
    for (var k = 1; k < 3; k++) {
      final y = _upperBottom + 22 + k * 20.0;
      c.drawLine(Offset(x - k * 1.0, y), Offset(x + 10 - k * 1.0, y), stroke(const Color(0xFF9AA0A6), 2));
    }
  }
}

void _plates(Canvas c) {
  // Berth numbers on enamel plates, top right of each berth.
  for (final (_, r, up, low) in _bays) {
    for (final (y, n) in [(_upperTop - 4.0, up), (_lowerTop - 4.0, low)]) {
      final plate = Rect.fromCenter(center: Offset(r - 22, y + 11), width: 30, height: 17);
      c.drawRRect(RRect.fromRectAndRadius(plate.shift(const Offset(1, 2)), const Radius.circular(2)), fill(const Color(0x55000000)));
      c.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(2)), fill(const Color(0xFFE8E2D0)));
      c.drawRRect(RRect.fromRectAndRadius(plate.deflate(1.5), const Radius.circular(1.5)), stroke(const Color(0xFF2A4A8A), 1));
      for (var k = 0; k < n.length; k++) {
        digit(c, int.parse(n[k]), Offset(plate.center.dx - 5 + k * 10.0, plate.center.dy), scale: 0.95, color: const Color(0xFF1E2A48));
      }
    }
  }
}

void _neighbour(Canvas c) {
  // The uncle in B10, head and a hand poking through his curtain.
  const head = Offset(-146, -224);
  c.drawPath(Path()
    ..moveTo(-176, -184)
    ..quadraticBezierTo(-166, -206, -146, -206)
    ..quadraticBezierTo(-124, -206, -116, -184)
    ..close(), fill(const Color(0xFFDCD6CA)));
  c.drawRect(Rect.fromCenter(center: head.translate(0, 18), width: 10, height: 10), fill(darken(kSkin, 0.2)));
  final face = Rect.fromCenter(center: head, width: 26, height: 32);
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-5, -6), 24, [lighten(kSkin, 0.1), darken(kSkin, 0.25)]));
  c.drawPath(Path()..addArc(face.inflate(1.4), pi * 1.1, pi * 0.8), fill(const Color(0xFFB8B4AC)));
  c.drawLine(head.translate(-7, -2), head.translate(-3, -2), stroke(const Color(0xFF1A120A), 1.6));
  c.drawLine(head.translate(3, -2), head.translate(7, -2), stroke(const Color(0xFF1A120A), 1.6));
  c.drawArc(Rect.fromCenter(center: head.translate(0, 8), width: 10, height: 5), 0, pi, false, stroke(const Color(0xFF5A2A1A), 1.4));
  // Curtain edges pushed aside, and his hand holding one.
  for (final s in [-1.0, 1.0]) {
    c.drawPath(Path()
      ..moveTo(head.dx + s * 16, _upperTop)
      ..quadraticBezierTo(head.dx + s * 24, -240, head.dx + s * 18, _upperBottom - 2)
      ..lineTo(head.dx + s * 30, _upperBottom - 2)
      ..lineTo(head.dx + s * 26, _upperTop)
      ..close(), fill(darken(kCurtain, 0.2)));
  }
  c.drawCircle(head.translate(20, 12), 5, fill(kSkin));
}

void _ticket(Canvas c) {
  // Wei Jie's ticket, tucked into a fold of the B09 curtain.
  c.save();
  c.translate(-146, 20);
  c.rotate(-0.18);
  const r = Rect.fromLTRB(-28, -12, 28, 12);
  c.drawRect(r.shift(const Offset(2, 3)), fill(const Color(0x66000000)));
  c.drawRect(r, fill(const Color(0xFFF2E6C0)));
  c.drawRect(const Rect.fromLTRB(-28, -12, -16, 12), fill(const Color(0xFF2A5AA0)));
  typeLines(c, const Rect.fromLTRB(-12, -7, 24, 8), color: const Color(0xFF2A2A3A), step: 3.6, seed: 9, weight: 1);
  c.restore();
  // The curtain fold over its lower corner.
  c.drawPath(Path()
    ..moveTo(-168, 18)
    ..quadraticBezierTo(-150, 30, -128, 26)
    ..lineTo(-126, 44)
    ..lineTo(-170, 44)
    ..close(), fill(darken(kCurtain, 0.1)));
}

void _underBerths(Canvas c) {
  // Shoes and slippers lined up in the aisle under the berths.
  for (final (x, col) in [(-196.0, const Color(0xFF1A1A1E)), (-60.0, const Color(0xFF6A4A2A)), (84.0, const Color(0xFF2A3A6A)), (170.0, const Color(0xFF1A1A1E))]) {
    for (final dx in [0.0, 16.0]) {
      final r = Rect.fromLTWH(x + dx, _floorY + 6, 14, 10);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), fill(col));
      c.drawRect(Rect.fromLTRB(r.left + 2, r.top, r.right - 2, r.top + 2), fill(lighten(col, 0.2)));
    }
  }
}
