import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Cabin 7, the judge's: a box of varnished wood seen from the doorway. The
/// connecting door to Cabin 6 on the left wall, the corridor door on the
/// right with its chain still on, the blind pulled down, his berth under
/// the window with a sheet over him, his wife's photo on the shelf, a tea
/// cup and an empty pill bottle on the folding table, and on the floor his
/// briefcase, his wallet with a clipping, and a pair of hotel slippers.

const Offset _vp = Offset(20, -266);
const Rect _back = Rect.fromLTRB(-100, -350, 140, -40);
const Rect _window = Rect.fromLTRB(-36, -326, 96, -244);

/// The point at [x] on the line from the vanishing point through [corner].
Offset _ray(Offset corner, double x) => Offset(x, _vp.dy + (corner.dy - _vp.dy) * (x - _vp.dx) / (corner.dx - _vp.dx));

void paintCabin7(Canvas c, Rect v, double t) {
  final l = v.left - 10, r = v.right + 10;
  // Ceiling, floor and the side walls, all running to the vanishing point.
  final ceilQuad = Path()
    ..moveTo(_ray(_back.topLeft, l).dx, _ray(_back.topLeft, l).dy)
    ..lineTo(_back.left, _back.top)
    ..lineTo(_back.right, _back.top)
    ..lineTo(_ray(_back.topRight, r).dx, _ray(_back.topRight, r).dy)
    ..lineTo(r, v.top - 10)
    ..lineTo(l, v.top - 10)
    ..close();
  c.drawPath(ceilQuad, Paint()..shader = Gradient.linear(Offset(0, v.top), Offset(0, _back.top), const [Color(0xFF2A2620), Color(0xFF8A806C)]));
  _brokenLamp(c);
  cabinFloor(c, v, _back.bottom, depth: _back.bottom - _vp.dy);
  panelling(c, _back, 'nt_cabin7_wall', pitch: 60);
  for (final left in [true, false]) {
    final near = left ? l : r;
    final top0 = left ? _back.topLeft : _back.topRight, bot0 = left ? _back.bottomLeft : _back.bottomRight;
    final quad = left ? [_ray(top0, near), top0, bot0, _ray(bot0, near)] : [top0, _ray(top0, near), _ray(bot0, near), bot0];
    onQuad(c, quad, 300, 400, (c) => panelling(c, const Rect.fromLTWH(0, 0, 300, 400), 'nt_cabin7_side', pitch: 75));
    c.drawPath(Path()..addPolygon(quad, true), fill(const Color(0x40000000)));
  }
  c.drawLine(_back.bottomLeft, _ray(_back.bottomLeft, l), stroke(const Color(0xFF15100C), 4));
  c.drawLine(_back.bottomRight, _ray(_back.bottomRight, r), stroke(const Color(0xFF15100C), 4));
  c.drawLine(_back.bottomLeft, _back.bottomRight, stroke(const Color(0xFF15100C), 4));
  roomLight(c, v, _window.center, 520, tint: kMoon, strength: 0.55);
  trainWindow(c, _window, t, blind: 1, blindColor: const Color(0xFFC8BC9A));
  _connectingDoor(c);
  _corridorDoor(c);
  _berth(c);
  _shelf(c);
  _table(c);
  _briefcase(c);
  _wallet(c);
  _slippers(c);
  finish(c, v);
}

void glowCabin7(Canvas c, Rect v, double t) {
  // Moonlight leaking round the drawn blind.
  final s = passing(t);
  lampGlow(c, _window.center, 170, Color.lerp(const Color(0xFF2A3E60), const Color(0xFF9A7040), s)!);
  c.drawRRect(RRect.fromRectAndRadius(_window, const Radius.circular(10)), stroke(Color.fromRGBO(150, 180, 230, 0.35 + 0.4 * s), 2));
  c.drawRect(Rect.fromLTRB(_window.left, _window.bottom - 4, _window.right, _window.bottom), fill(Color.fromRGBO(160, 190, 240, 0.4 + 0.4 * s)));
  final shaft = Path()
    ..moveTo(_window.left + 4, _window.bottom + 10)
    ..lineTo(_window.right - 4, _window.bottom + 10)
    ..lineTo(_window.right + 40, -40)
    ..lineTo(_window.left + 20, -40)
    ..close();
  windowLight(c, shaft, const Color(0xFF5A78A8));
  // A thread of corridor light under the corridor door.
  final a = _ray(_back.bottomRight, 150), b = _ray(_back.bottomRight, 212);
  c.drawLine(a.translate(0, -2), b.translate(0, -2), stroke(const Color(0x88FFD8A0), 2));
  lampGlow(c, Offset.lerp(a, b, 0.5)!, 60, const Color(0xFF4A3A26));
}

void _brokenLamp(Canvas c) {
  // The ceiling lamp, its frosted shade cracked and dark.
  const at = Offset(20, -368);
  c.drawOval(Rect.fromCenter(center: at, width: 60, height: 16), fill(const Color(0xFF6A665E)));
  c.drawOval(Rect.fromCenter(center: at.translate(0, 2), width: 44, height: 10), fill(const Color(0xFF3A3A36)));
  c.drawPath(Path()
    ..moveTo(at.dx - 12, at.dy)
    ..lineTo(at.dx - 2, at.dy + 4)
    ..lineTo(at.dx + 4, at.dy - 1)
    ..lineTo(at.dx + 14, at.dy + 3), stroke(const Color(0xFF1A1A18), 1));
}

void _connectingDoor(Canvas c) {
  // The connecting door on the left wall, in perspective, staff keyhole and
  // all, with its brass latch plate at the foot of the frame.
  List<Offset> edge(double x, double h) {
    final f = _ray(_back.bottomLeft, x), top = _ray(_back.topLeft, x);
    return [Offset(x, f.dy + (top.dy - f.dy) * h), f];
  }
  final far = edge(-132, 0.86), near = edge(-210, 0.86);
  final frameFar = edge(-126, 0.9), frameNear = edge(-216, 0.9);
  c.drawPath(Path()..addPolygon([frameNear[0], frameFar[0], frameFar[1], frameNear[1]], true), fill(kVarnishDeep));
  onQuad(c, [near[0], far[0], far[1], near[1]], 80, 220, (c) => cabinDoor(c, const Rect.fromLTWH(0, 0, 80, 220), handleLeft: false, glass: false));
  c.drawPath(Path()..addPolygon([near[0], far[0], far[1], near[1]], true), fill(const Color(0x30000000)));
  // The latch plate on the jamb, with a navy thread caught on it.
  const plate = Rect.fromLTRB(-125, -78, -107, -58);
  c.drawRect(plate.shift(const Offset(1.5, 2)), fill(const Color(0x66000000)));
  c.drawRect(plate, Paint()..shader = Gradient.linear(plate.topLeft, plate.bottomRight, const [Color(0xFFF0D8A0), kBrass, Color(0xFF7A5A28)], const [0, 0.5, 1]));
  c.drawRect(const Rect.fromLTRB(-120, -72, -112, -64), fill(const Color(0xFF1A120A)));
  c.drawCircle(const Offset(-116, -76), 1, fill(const Color(0xFF5A3F18)));
  c.drawCircle(const Offset(-116, -60), 1, fill(const Color(0xFF5A3F18)));
  c.drawPath(Path()
    ..moveTo(-110, -66)
    ..quadraticBezierTo(-104, -62, -108, -54)
    ..quadraticBezierTo(-112, -48, -106, -44), stroke(const Color(0xFF2A3A70), 1.4));
}

void _corridorDoor(Canvas c) {
  // The corridor door on the right wall; the chain still runs from the
  // frame to its slide, fixed.
  final fb = _ray(_back.bottomRight, 148), ft = _ray(_back.topRight, 148);
  final nb = _ray(_back.bottomRight, 236), nt = _ray(_back.topRight, 236);
  final far = [Offset(148, fb.dy + (ft.dy - fb.dy) * 0.86), fb];
  final near = [Offset(236, nb.dy + (nt.dy - nb.dy) * 0.86), nb];
  onQuad(c, [far[0], near[0], near[1], far[1]], 80, 220, (c) => cabinDoor(c, const Rect.fromLTWH(0, 0, 80, 220), handleLeft: true, glass: false));
  c.drawPath(Path()..addPolygon([far[0], near[0], near[1], far[1]], true), fill(const Color(0x22000000)));
  // Keeper on the frame, slide on the door, and the chain between.
  shadedRect(c, const Rect.fromLTRB(150, -124, 158, -96), kBrass, radius: 2);
  shadedRect(c, const Rect.fromLTRB(172, -122, 186, -112), kBrass, radius: 2);
  c.drawLine(const Offset(174, -117), const Offset(186, -117), stroke(const Color(0xFF5A3F18), 1.5));
  final link = stroke(const Color(0xFFD8B870), 1.6);
  for (var k = 0; k < 6; k++) {
    final p = Offset.lerp(const Offset(155, -100), const Offset(178, -117), k / 5)!;
    final sag = sin(k / 5 * pi) * 10;
    c.drawOval(Rect.fromCenter(center: p.translate(0, sag), width: k.isEven ? 6 : 3, height: k.isEven ? 3.5 : 5), link);
  }
}

void _berth(Canvas c) {
  // The judge's berth under the window, and the shape under the sheet.
  const front = Rect.fromLTRB(-100, -182, 112, -42);
  shadedRect(c, front, kVarnish, light: Alignment.topCenter);
  for (var k = 0; k < 2; k++) {
    final d = Rect.fromLTWH(front.left + 10 + k * 104.0, front.top + 36, 92, 80);
    shadedRect(c, d, darken(kVarnish, 0.15), light: Alignment.bottomRight);
    brass(c, Offset(d.center.dx, d.top + 12), 3);
  }
  c.drawRect(Rect.fromLTRB(front.left, front.top, front.right, front.top + 4), fill(const Color(0xFF9A7A40)));
  c.drawRect(Rect.fromLTRB(front.left, front.top - 12, front.right, front.top), fill(const Color(0xFFE6E0D0)));
  // A sheet over a still body, head to the left on the pillow.
  final sheet = Path()
    ..moveTo(-100, -182)
    ..lineTo(-100, -194)
    ..quadraticBezierTo(-90, -214, -66, -210)
    ..quadraticBezierTo(-50, -204, -40, -212)
    ..quadraticBezierTo(-6, -222, 24, -208)
    ..quadraticBezierTo(48, -202, 64, -208)
    ..quadraticBezierTo(84, -214, 96, -200)
    ..lineTo(112, -194)
    ..lineTo(112, -170)
    ..lineTo(-100, -170)
    ..close();
  final b = sheet.getBounds();
  c.drawPath(sheet, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xFFF4F0E6), Color(0xFFB8B2A4)]));
  for (final x in const [-58.0, -10.0, 40.0, 80.0]) {
    c.drawPath(Path()
      ..moveTo(x, -206)
      ..quadraticBezierTo(x + 6, -190, x + 2, -172), stroke(const Color(0x22000000), 2));
  }
  // His hand, fallen from under the sheet.
  c.drawLine(const Offset(-20, -176), const Offset(-22, -158), stroke(kSkinDark, 5));
  c.drawCircle(const Offset(-22, -156), 3.6, fill(kSkinDark));
}

void _shelf(Canvas c) {
  // A corner shelf, and his late wife's photo in a silver frame.
  shadedRect(c, const Rect.fromLTRB(114, -152, 182, -144), kVarnishDark, light: Alignment.topCenter);
  c.drawRect(const Rect.fromLTRB(114, -144, 182, -138), fill(const Color(0x55000000)));
  const frame = Rect.fromLTRB(126, -214, 172, -154);
  wallShadow(c, frame, dx: 3, dy: 4);
  shadedRect(c, frame, const Color(0xFFB8BEC4), radius: 2);
  const pic = Rect.fromLTRB(132, -208, 166, -160);
  c.drawRect(pic, Paint()..shader = Gradient.linear(pic.topCenter, pic.bottomCenter, const [Color(0xFFC8B898), Color(0xFF8A7458)]));
  seated(c, const Offset(149, -192), 0.8, top: const Color(0xFF6A3A5A), hair: const Color(0xFF3A2A3A), tudung: true);
  c.drawLine(const Offset(150, -166), const Offset(164, -162), stroke(const Color(0xFF1A1A3A), 0.9));
}

void _table(Canvas c) {
  // A folding table with his tea cup and the empty pill bottle.
  final top = Path()
    ..moveTo(-52, 84)
    ..lineTo(100, 84)
    ..lineTo(110, 102)
    ..lineTo(-62, 102)
    ..close();
  for (final x in const [-50.0, 98.0]) {
    c.drawLine(Offset(x, 102), Offset(x + (x < 0 ? -6 : 6), 176), stroke(kVarnishDark, 5));
  }
  contactShadow(c, const Rect.fromLTRB(-62, 168, 110, 180), opacity: 0.4);
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 84), const Offset(0, 102), [lighten(kVarnish, 0.2), kVarnish]));
  shadedRect(c, const Rect.fromLTRB(-62, 102, 110, 108), kVarnishDark);
  // Cup and saucer.
  c.drawOval(const Rect.fromLTRB(42, 82, 80, 92), fill(const Color(0xFFE8E4DA)));
  final cup = Path()
    ..moveTo(48, 66)
    ..lineTo(74, 66)
    ..quadraticBezierTo(72, 86, 61, 87)
    ..quadraticBezierTo(50, 86, 48, 66)
    ..close();
  c.drawPath(cup, Paint()..shader = Gradient.linear(const Offset(48, 0), const Offset(74, 0), const [Color(0xFFFFFFFF), Color(0xFFC8C2B4)]));
  c.drawOval(const Rect.fromLTRB(48, 63, 74, 69), fill(const Color(0xFF6A4424)));
  c.drawArc(const Rect.fromLTRB(70, 70, 80, 80), -pi / 2, pi, false, stroke(const Color(0xFFE0DACC), 2));
  // The pill bottle, empty, its cap off beside it.
  const bottle = Rect.fromLTRB(-36, 64, -16, 92);
  c.drawRRect(RRect.fromRectAndRadius(bottle, const Radius.circular(3)), Paint()..shader = Gradient.linear(bottle.centerLeft, bottle.centerRight, const [Color(0xCCD08A30), Color(0xEE8A4A10)]));
  c.drawRect(const Rect.fromLTRB(-34, 72, -18, 84), fill(const Color(0xFFF4F0E4)));
  typeLines(c, const Rect.fromLTRB(-32, 75, -20, 83), color: const Color(0xFF3A3A4A), step: 3, seed: 3, weight: 0.9);
  c.drawOval(const Rect.fromLTRB(-12, 88, 2, 94), fill(const Color(0xFFF4F0E8)));
}

void _briefcase(Canvas c) {
  // His leather briefcase, a four-digit brass lock.
  const r = Rect.fromLTRB(-178, 178, -72, 226);
  contactShadow(c, r, opacity: 0.6);
  shadedRect(c, r, const Color(0xFF4A2A16), radius: 4);
  c.drawLine(Offset(r.left + 4, r.top + 12), Offset(r.right - 4, r.top + 12), stroke(const Color(0x44000000), 1.5));
  c.drawPath(Path()
    ..moveTo(r.center.dx - 16, r.top)
    ..quadraticBezierTo(r.center.dx, r.top - 14, r.center.dx + 16, r.top), stroke(const Color(0xFF2A160A), 4));
  final lock = Rect.fromCenter(center: Offset(r.center.dx, r.top + 16), width: 30, height: 10);
  shadedRect(c, lock, kBrass, radius: 2);
  for (var k = 0; k < 4; k++) {
    c.drawRect(Rect.fromLTWH(lock.left + 3 + k * 6.4, lock.top + 2, 4.4, 6), fill(const Color(0xFF2A1E10)));
  }
  for (final x in [r.left + 10, r.right - 18]) {
    shadedRect(c, Rect.fromLTWH(x, r.top + 8, 8, 8), kBrass, radius: 1);
  }
}

void _wallet(Canvas c) {
  // His wallet, fallen open, and a newspaper clipping unfolding from it.
  c.save();
  c.translate(100, 222);
  c.rotate(0.08);
  c.drawRect(const Rect.fromLTRB(-36, -12, 0, 14).shift(const Offset(2, 3)), fill(const Color(0x66000000)));
  shadedRect(c, const Rect.fromLTRB(-36, -12, 0, 14), const Color(0xFF2A1A12), radius: 2);
  c.drawRect(const Rect.fromLTRB(-30, -6, -4, 8), fill(const Color(0xFF3A2A1E)));
  c.restore();
  paper(c, const Rect.fromLTRB(96, 204, 138, 236), turn: -0.12, color: const Color(0xFFDCD2B8), seed: 21, ink: const Color(0xFF3A3A3A));
  c.drawRect(const Rect.fromLTRB(100, 208, 132, 213), fill(const Color(0x993A3A3A)));
}

void _slippers(Canvas c) {
  // Hotel slippers, side by side.
  for (final x in const [120.0, 146.0]) {
    final r = Rect.fromLTWH(x, 274, 22, 22);
    contactShadow(c, r, opacity: 0.35);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), fill(const Color(0xFFE8E2D4)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left + 2, r.top, r.right - 2, r.top + 10), const Radius.circular(6)), fill(const Color(0xFFCFC6B2)));
  }
}
