import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The dining car, lit and warm: little red-shaded lamps on white cloths,
/// windows down the left with their blinds half drawn, the varnished
/// counter down the right, and the pantry door at the far end. The five of
/// them wait at the far tables; Salmah's teh tarik, Roslan's log and punch,
/// Nurul's order pad on the tea trolley, and Victor's table nearest you.

const Rect _end = Rect.fromLTRB(-150, -372, 150, -212);
const Offset _vp = Offset(0, -300);


void paintDiningCar(Canvas c, Rect v, double t) {
  final top = v.top - 10, bottom = v.bottom + 10;
  c.drawRect(v, fill(const Color(0xFF2A1A12)));
  // Floor: a deep red carpet running to the far end.
  floorPlane(c, v, _end.bottom, 'nt_dining_floor', _carpet, depth: 120);
  // The side walls, in perspective.
  for (final left in [true, false]) {
    final tc = left ? _end.topLeft : _end.topRight, bc = left ? _end.bottomLeft : _end.bottomRight;
    final x = left ? v.left - 10 : v.right + 10;
    final tNear = Offset(x, _vp.dy + (tc.dy - _vp.dy) * (x - _vp.dx) / (tc.dx - _vp.dx));
    final bNear = Offset(x, _vp.dy + (bc.dy - _vp.dy) * (x - _vp.dx) / (bc.dx - _vp.dx));
    final quad = left ? [tNear, tc, bc, bNear] : [tc, tNear, bNear, bc];
    onQuad(c, quad, 300, 400, (c) => panelling(c, const Rect.fromLTWH(0, 0, 300, 400), 'nt_dining_side', pitch: 75, base: const Color(0xFF7A4424)));
    if (left) _windows(c, quad, t);
  }
  c.drawRect(Rect.fromLTRB(v.left, top, v.right, _end.top), Paint()..shader = Gradient.linear(Offset(0, top), Offset(0, _end.top), const [Color(0xFF3A3024), Color(0xFFC8B898)]));
  _endWall(c, t);
  _ceilingLamps(c);
  _farTables(c);
  _counter(c);
  _salmahTable(c);
  _trolley(c);
  _victorTable(c);
  // Warm lamplight over everything, a little darker at the edges.
  roomLight(c, v, const Offset(0, -80), 620, strength: 0.35);
  c.drawRect(Rect.fromLTRB(v.left, top, v.right, bottom), fill(const Color(0x0AFFB060)));
  finish(c, v, strength: 0.4);
}

void _carpet(Canvas cv, Rect r) {
  cv.drawRect(r, fill(const Color(0xFF5A1A1C)));
  final gold = fill(const Color(0x30C9A15B));
  for (var y = 12.0; y < r.height; y += 24) {
    for (var x = ((y ~/ 24).isOdd ? 12.0 : 0.0); x < r.width; x += 24) {
      cv.drawPath(Path()
        ..moveTo(x, y - 4)
        ..lineTo(x + 4, y)
        ..lineTo(x, y + 4)
        ..lineTo(x - 4, y)
        ..close(), gold);
    }
  }
  for (final x in [r.width * 0.25, r.width * 0.75]) {
    cv.drawRect(Rect.fromLTWH(x - 3, 0, 6, r.height), fill(const Color(0x66C9A15B)));
  }
}

void _windows(Canvas c, List<Offset> quad, double t) {
  // Three windows down the left wall, blinds half drawn on the night.
  onQuad(c, quad, 300, 400, (c) {
    for (var k = 0; k < 3; k++) {
      final w = Rect.fromLTWH(118 + k * 62.0, 84, 46, 110);
      c.drawRRect(RRect.fromRectAndRadius(w.inflate(6), const Radius.circular(12)), fill(const Color(0xFFA8AEB4)));
      nightGlass(c, w, t + k * 1.3, moonX: 0.3 + k * 0.2);
      windowBlind(c, w, 0.45, color: const Color(0xFFE8D8B0));
    }
  });
}

void _endWall(Canvas c, double t) {
  panelling(c, _end, 'nt_dining_end', pitch: 50, base: const Color(0xFF7A4424));
  // The door through to the pantry, its window warm.
  const door = Rect.fromLTRB(-30, -330, 30, -214);
  cabinDoor(c, door, handleLeft: false);
  c.drawRect(const Rect.fromLTRB(-21, -322, 21, -282), Paint()..shader = Gradient.linear(const Offset(0, -322), const Offset(0, -282), const [Color(0xFFFFE0A8), Color(0xFFD8A060)]));
  // A clock over the door, and a menu board.
  c.drawCircle(const Offset(0, -350), 12, fill(const Color(0xFF8A6A33)));
  c.drawCircle(const Offset(0, -350), 10, fill(const Color(0xFFF4EEDC)));
  c.drawLine(const Offset(0, -350), const Offset(0, -357), stroke(const Color(0xFF1A1A1A), 1.4));
  c.drawLine(const Offset(0, -350), const Offset(5, -347), stroke(const Color(0xFF1A1A1A), 1.4));
  const menu = Rect.fromLTRB(60, -320, 120, -262);
  wallShadow(c, menu, dx: 2, dy: 3);
  shadedRect(c, menu.inflate(3), kVarnishDark);
  c.drawRect(menu, fill(const Color(0xFF1E2A22)));
  typeLines(c, menu.deflate(7), color: const Color(0xCCE8E0C8), step: 6, seed: 31, weight: 1.4);
  c.drawLine(Offset(_end.left, _end.bottom), Offset(_end.right, _end.bottom), stroke(const Color(0xFF1A0E08), 3));
}

void _ceilingLamps(Canvas c) {
  for (final y in [-388.0, -410.0]) {
    final w = y == -388 ? 50.0 : 80.0;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, y), width: w, height: 8), const Radius.circular(4)), fill(const Color(0xFFFFF0D0)));
    lampGlow(c, Offset(0, y), w * 1.6, kLamp);
  }
}

/// A small table lamp with a pleated red shade; its warm pool.
void _tableLamp(Canvas c, Offset base, double s) {
  c.drawOval(Rect.fromCenter(center: base, width: 12 * s, height: 4 * s), fill(const Color(0xFF8A6A33)));
  c.drawLine(base, base.translate(0, -16 * s), stroke(kBrass, 2 * s));
  final shade = Path()
    ..moveTo(base.dx - 5 * s, base.dy - 26 * s)
    ..lineTo(base.dx + 5 * s, base.dy - 26 * s)
    ..lineTo(base.dx + 9 * s, base.dy - 14 * s)
    ..lineTo(base.dx - 9 * s, base.dy - 14 * s)
    ..close();
  lampGlow(c, base.translate(0, -16 * s), 70 * s, kLamp);
  c.drawPath(shade, Paint()..shader = Gradient.linear(base.translate(0, -26 * s), base.translate(0, -14 * s), const [Color(0xFFE06A4A), Color(0xFFB0302A)]));
  c.drawLine(base.translate(-9 * s, -14 * s), base.translate(9 * s, -14 * s), stroke(const Color(0xFFFFD8A0), 1.2 * s));
}

/// A table with a white cloth: top surface between [y0] (far) and [y1]
/// (near), from [l] to [r], with a skirt of [drop] and a lamp.
void _clothTable(Canvas c, double l, double r, double y0, double y1, double drop, {double lampAt = 0.5}) {
  final inset = (y1 - y0) * 0.12;
  contactShadow(c, Rect.fromLTRB(l, y1 + drop - 6, r, y1 + drop + 10), opacity: 0.5);
  for (final x in [l + 8, r - 8]) {
    c.drawLine(Offset(x, y1 + drop - 4), Offset(x, y1 + drop + 22 * drop / 20), stroke(kVarnishDark, 4));
  }
  c.drawPath(Path()
    ..moveTo(l + inset, y0)
    ..lineTo(r - inset, y0)
    ..lineTo(r, y1)
    ..lineTo(l, y1)
    ..close(), Paint()..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), const [Color(0xFFE8E2D4), Color(0xFFFFFCF4)]));
  c.drawRect(Rect.fromLTRB(l, y1, r, y1 + drop), Paint()..shader = Gradient.linear(Offset(0, y1), Offset(0, y1 + drop), const [Color(0xFFF4F0E6), Color(0xFFC8C2B4)]));
  for (var x = l + 10; x < r; x += 14) {
    c.drawLine(Offset(x, y1 + 2), Offset(x, y1 + drop - 1), stroke(const Color(0x14000000), 2));
  }
  _tableLamp(c, Offset(l + (r - l) * lampAt, y0 + (y1 - y0) * 0.35), min(1.8, (y1 - y0) / 40));
}

void _farTables(Canvas c) {
  // The five of them at the far tables, waiting.
  const people = [
    (Offset(-78, -284), Color(0xFF2E5A8A), false, false),
    (Offset(-46, -290), Color(0xFF8A2A4A), true, false),
    (Offset(-12, -286), Color(0xFF3A3A3A), false, false),
    (Offset(40, -288), Color(0xFF5A6A3A), false, true),
    (Offset(76, -284), Color(0xFF1E2A48), false, false),
  ];
  for (final (at, top, tudung, longHair) in people) {
    seated(c, at, 0.9, top: top, tudung: tudung, longHair: longHair, hair: tudung ? const Color(0xFF6A3A5A) : const Color(0xFF1A1412));
  }
  _clothTable(c, -100, -4, -262, -244, 12);
  _clothTable(c, 18, 104, -262, -244, 12);
}

void _counter(Canvas c) {
  // The varnished counter down the right, a brass rail along its edge.
  const it = Offset(112, -206), ib = Offset(94, 66), ot = Offset(170, -206), ob = Offset(300, 66);
  // The near end panel and the long side facing the aisle.
  final end = Rect.fromLTRB(ib.dx - 10, ib.dy, ob.dx, ib.dy + 96);
  contactShadow(c, Rect.fromLTRB(end.left, end.bottom - 8, end.right, end.bottom + 8), opacity: 0.55);
  shadedRect(c, end, kVarnish, light: Alignment.topLeft);
  for (var x = end.left + 12; x < end.right - 20; x += 52) {
    final p = Rect.fromLTWH(x, end.top + 14, 40, end.height - 26);
    shadedRect(c, p, darken(kVarnish, 0.2), light: Alignment.bottomRight);
  }
  c.drawLine(Offset(end.left + 4, end.top + 8), Offset(end.right, end.top + 8), stroke(kBrass, 3));
  final side = [it, ib, Offset(ib.dx - 10, ib.dy), Offset(it.dx - 3, it.dy + 4)];
  c.drawPath(Path()..addPolygon([Offset(it.dx - 3, it.dy), Offset(ib.dx - 10, ib.dy), Offset(ib.dx - 10, ib.dy + 96), Offset(it.dx - 3, it.dy + 26)], true), Paint()..shader = Gradient.linear(it, ib.translate(0, 96), [kVarnishDark, kVarnish]));
  c.drawPath(Path()..addPolygon(side, true), fill(const Color(0xFF9A7A40)));
  c.drawPath(Path()..addPolygon([it, ot, ob, ib], true), Paint()..shader = Gradient.linear(Offset(0, it.dy), Offset(0, ib.dy), [const Color(0xFF5A3018), lighten(kVarnish, 0.12)]));
  c.drawLine(it, ib, stroke(const Color(0xFFE8C878), 2));
  c.drawLine(Offset.lerp(it, ot, 0.5)!, Offset.lerp(ib, ob, 0.5)!, stroke(const Color(0x22FFFFFF), 6));
  // Roslan's ticket-check log, open; his punch beside it; a sugar bowl.
  paper(c, const Rect.fromLTRB(124, -74, 162, -36), turn: 0.08, color: const Color(0xFFF2ECDA), seed: 41, ink: const Color(0xFF3A3A4A));
  paper(c, const Rect.fromLTRB(160, -72, 196, -36), turn: 0.1, color: const Color(0xFFF2ECDA), seed: 47, ink: const Color(0xFF3A3A4A));
  c.drawLine(const Offset(162, -76), const Offset(160, -34), stroke(const Color(0xFF6A2A1A), 2));
  c.save();
  c.translate(160, 24);
  c.rotate(-0.2);
  shadedRect(c, const Rect.fromLTRB(-26, -6, 10, 4), kSteel, radius: 3);
  shadedRect(c, const Rect.fromLTRB(-26, 4, 12, 10), const Color(0xFF6A7076), radius: 3);
  c.drawCircle(const Offset(14, 2), 5, fill(const Color(0xFF3A3E42)));
  c.restore();
  c.drawOval(const Rect.fromLTRB(150, -150, 176, -136), fill(const Color(0xFFE8E4DA)));
  c.drawRect(const Rect.fromLTRB(152, -160, 174, -144), Paint()..shader = Gradient.linear(const Offset(152, 0), const Offset(174, 0), const [Color(0xFFFFFFFF), Color(0xFFC8C2B4)]));
}

void _salmahTable(Canvas c) {
  _clothTable(c, -214, -100, -150, -102, 26, lampAt: 0.75);
  // Her teh tarik in a tall glass, and the stub beside it.
  const g = Rect.fromLTRB(-130, -150, -116, -122);
  c.drawRect(g, Paint()..shader = Gradient.linear(g.topCenter, g.bottomCenter, const [Color(0xFFF2E2C0), Color(0xFFC8925A)]));
  c.drawRect(Rect.fromLTRB(g.left, g.top, g.right, g.top + 5), fill(const Color(0xFFFFF4E0)));
  c.drawRect(g, stroke(const Color(0x66FFFFFF), 1));
  paper(c, const Rect.fromLTRB(-186, -134, -142, -116), turn: -0.1, color: const Color(0xFFF2E6C0), seed: 51, ink: const Color(0xFF2A4A8A));
  c.drawCircle(const Offset(-150, -126), 3, stroke(const Color(0xAAC0302A), 1.2));
}

void _trolley(Canvas c) {
  // Nurul's tea trolley in the aisle, her order pad on top.
  const top = Rect.fromLTRB(10, 98, 112, 134);
  for (final x in const [16.0, 106.0]) {
    c.drawLine(Offset(x, top.bottom), Offset(x, 196), stroke(kSteel, 3));
    c.drawCircle(Offset(x, 200), 5, fill(const Color(0xFF1A1A1C)));
  }
  shadedRect(c, const Rect.fromLTRB(12, 166, 110, 172), kSteel);
  c.drawRect(const Rect.fromLTRB(22, 150, 50, 166), fill(const Color(0xFFE8E4DA)));
  c.drawRect(const Rect.fromLTRB(58, 144, 96, 166), Paint()..shader = Gradient.linear(const Offset(58, 0), const Offset(96, 0), const [Color(0xFFD8DCE0), Color(0xFF8A9298)]));
  contactShadow(c, const Rect.fromLTRB(10, 196, 112, 206), opacity: 0.45);
  c.drawPath(Path()
    ..moveTo(top.left + 6, top.top)
    ..lineTo(top.right - 6, top.top)
    ..lineTo(top.right, top.bottom)
    ..lineTo(top.left, top.bottom)
    ..close(), Paint()..shader = Gradient.linear(top.topCenter, top.bottomCenter, const [Color(0xFFB8BEC4), Color(0xFF7A8288)]));
  shadedRect(c, Rect.fromLTRB(top.left, top.bottom, top.right, top.bottom + 4), const Color(0xFF6A7076));
  paper(c, const Rect.fromLTRB(28, 100, 92, 128), turn: -0.06, color: const Color(0xFFF8F2DC), seed: 61, ink: const Color(0xFF3A3A6A));
  c.drawRect(const Rect.fromLTRB(26, 98, 94, 103), fill(const Color(0xFFC0302A)));
}

void _victorTable(Canvas c) {
  _clothTable(c, -236, -6, 108, 250, 40, lampAt: 0.12);
  // Victor's laptop, the stub tucked under it, his cup and notebook.
  final screen = Path()
    ..moveTo(-196, 84)
    ..lineTo(-122, 84)
    ..lineTo(-118, 128)
    ..lineTo(-200, 128)
    ..close();
  c.drawPath(screen, fill(const Color(0xFF2A2C30)));
  c.drawPath(Path()
    ..moveTo(-192, 88)
    ..lineTo(-126, 88)
    ..lineTo(-123, 124)
    ..lineTo(-195, 124)
    ..close(), Paint()..shader = Gradient.linear(const Offset(-192, 88), const Offset(-123, 124), const [Color(0xFF4A6A9A), Color(0xFF2A3A5A)]));
  paper(c, const Rect.fromLTRB(-190, 130, -140, 148), turn: 0.12, color: const Color(0xFFF2E6C0), seed: 71, ink: const Color(0xFF2A4A8A));
  c.drawPath(Path()
    ..moveTo(-204, 128)
    ..lineTo(-114, 128)
    ..lineTo(-106, 142)
    ..lineTo(-210, 142)
    ..close(), Paint()..shader = Gradient.linear(const Offset(0, 128), const Offset(0, 142), const [Color(0xFF8A9298), Color(0xFF5A6066)]));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(-196 + k * 2.0, 132 + k * 3.0), Offset(-122 - k * 1.0, 132 + k * 3.0), stroke(const Color(0x44000000), 1));
  }
  // Coffee cup and saucer.
  c.drawOval(const Rect.fromLTRB(-28, 196, 6, 210), fill(const Color(0xFFE8E4DA)));
  c.drawRect(const Rect.fromLTRB(-22, 180, 0, 202), Paint()..shader = Gradient.linear(const Offset(-22, 0), const Offset(0, 0), const [Color(0xFFFFFFFF), Color(0xFFC8C2B4)]));
  c.drawOval(const Rect.fromLTRB(-22, 177, 0, 184), fill(const Color(0xFF3A2414)));
  // The open notebook.
  for (final side in [const Rect.fromLTRB(-108, 204, -70, 236), const Rect.fromLTRB(-70, 204, -32, 236)]) {
    c.drawRect(side.shift(const Offset(1, 2)), fill(const Color(0x33000000)));
    c.drawRect(side, fill(const Color(0xFFF6F0DE)));
    typeLines(c, side.deflate(5), color: const Color(0xFF2A3A7A), step: 4, seed: side.left.toInt().abs(), weight: 1.1);
  }
  c.drawLine(const Offset(-70, 204), const Offset(-70, 236), stroke(const Color(0x55000000), 1.2));
  c.drawLine(const Offset(-60, 240), const Offset(-30, 230), stroke(const Color(0xFF1A1A1A), 2.4));
}
