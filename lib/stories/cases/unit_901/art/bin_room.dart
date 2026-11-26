import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The bin room off the guardhouse: a bare bulb in a cage, stained concrete,
/// four big green wheelie bins, a fifth taped off by the police, flattened
/// boxes tied with raffia, and a door with no lock.

const double _wallBottom = -140;

void paintBinRoom(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'u9_bin_wall', base: const Color(0xFF7E8478), pattern: WallPattern.panels);
  floorPlane(c, v, _wallBottom, 'u9_bin_floor', concrete(base: const Color(0xFF6A6C64)), depth: 240);
  // The bulb in its cage.
  c.drawLine(Offset(0, v.top), const Offset(0, -330), stroke(const Color(0xFF2A2A2A), 2));
  c.drawCircle(const Offset(0, -320), 10, fill(const Color(0xFFE8D8A0)));
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(-12 + k * 6.0, -332), Offset(-12 + k * 6.0, -306), stroke(const Color(0xFF3A3A3A), 1.2));
  }
  // Stains running down the wall.
  for (var k = 0; k < 6; k++) {
    final x = -190 + k * 70.0 + hash(k) * 20;
    c.drawRect(Rect.fromLTWH(x, -300 + hash(k + 3) * 60, 6 + hash(k + 5) * 8, 120), Paint()..shader = Gradient.linear(Offset(0, -300), const Offset(0, -140), const [Color(0x00302A1A), Color(0x44302A1A)]));
  }
  _taped(c);
  for (var k = 0; k < 4; k++) {
    _bin(c, Rect.fromLTWH(-192 + k * 55.0, -116, 52, 132), shade: k * 0.04);
  }
  _boxes(c);
  door(c, Rect.fromLTRB(-210, 116, -84, v.bottom + 20), leaf: const Color(0xFF6A7A6A));
  c.drawRect(Rect.fromLTRB(-84, 116, -72, v.bottom + 20), fill(const Color(0xFF141614)));
  roomLight(c, v, const Offset(0, -320), 600, tint: const Color(0xFFFFE8B0), strength: 0.5);
  finish(c, v, strength: 0.5);
}

/// Above the darkness: the bare bulb.
void glowBinRoom(Canvas c, Rect v, double t) {
  final hum = 0.92 + 0.08 * sin(t * 9);
  lampGlow(c, const Offset(0, -320), 150 * hum, const Color(0xFFFFD890));
}

void _bin(Canvas c, Rect r, {double shade = 0}) {
  contactShadow(c, r, opacity: 0.5);
  final body = Color.lerp(const Color(0xFF2E6A3A), const Color(0xFF1A3A22), shade)!;
  final p = Path()
    ..moveTo(r.left + 2, r.top + 14)
    ..lineTo(r.right - 2, r.top + 14)
    ..lineTo(r.right - 5, r.bottom - 8)
    ..lineTo(r.left + 5, r.bottom - 8)
    ..close();
  c.drawPath(p, Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, [lighten(body, 0.12), darken(body, 0.25)]));
  shadedRect(c, Rect.fromLTRB(r.left - 2, r.top + 4, r.right + 2, r.top + 16), darken(body, 0.1), light: Alignment.topCenter, radius: 3);
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(r.left + 10 + k * 14.0, r.top + 26), Offset(r.left + 12 + k * 14.0, r.bottom - 18), stroke(const Color(0x22000000), 3));
  }
  for (final x in [r.left + 8, r.right - 14]) {
    c.drawCircle(Offset(x + 3, r.bottom - 6), 6, fill(const Color(0xFF141414)));
  }
  typeLines(c, Rect.fromLTWH(r.left + 12, r.top + 32, r.width - 24, 6), color: const Color(0xAAE8E8E8), step: 6, weight: 2);
}

void _taped(Canvas c) {
  // The third bin from the door, pulled out, with police tape round it.
  _bin(c, const Rect.fromLTRB(84, -248, 140, -152), shade: 0.1);
  for (final (y0, y1) in const [(-232.0, -214.0), (-196.0, -206.0)]) {
    c.drawPath(Path()
      ..moveTo(46, y0)
      ..quadraticBezierTo(112, y1 + 10, 188, y1), stroke(kTape, 6));
    for (var k = 0; k < 6; k++) {
      final x = 56 + k * 22.0;
      final u = (x - 46) / 142;
      final y = (1 - u) * (1 - u) * y0 + 2 * (1 - u) * u * (y1 + 10) + u * u * y1;
      c.drawLine(Offset(x, y - 2), Offset(x + 8, y + 2), stroke(const Color(0xFF1A1A1A), 2));
    }
  }
  // A cone and a numbered marker on the floor beside it.
  final cone = Path()
    ..moveTo(160, -150)
    ..lineTo(168, -186)
    ..lineTo(176, -150)
    ..close();
  c.drawPath(cone, fill(const Color(0xFFE86A2A)));
  c.drawRect(const Rect.fromLTRB(163, -172, 173, -166), fill(const Color(0xFFF2F2F0)));
}

void _boxes(Canvas c) {
  for (var k = 0; k < 3; k++) {
    final r = Rect.fromLTWH(64 + k * 4.0, 120 - k * 14.0, 112 - k * 8, 16);
    contactShadow(c, r, opacity: 0.3);
    shadedRect(c, r, Color.lerp(const Color(0xFFB8905A), const Color(0xFF9A7448), hash(k))!, light: Alignment.topCenter);
  }
  for (final x in [92.0, 146.0]) {
    c.drawLine(Offset(x, 90), Offset(x + 2, 138), stroke(const Color(0xFFE84A4A), 2));
  }
  c.drawPath(Path()
    ..moveTo(70, 80)
    ..lineTo(118, 70)
    ..lineTo(170, 80)
    ..lineTo(122, 90)
    ..close(), fill(const Color(0xFFC8A06A)));
  c.drawLine(const Offset(92, 80), const Offset(146, 82), stroke(const Color(0xFFE84A4A), 2));
}
