import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Cabin 6, booked and empty: the connecting door to Cabin 7 with its brass
/// handle and keyhole, the blind half down on the night, the corridor door
/// with the booking card in its holder, a berth made tight and never slept
/// in, a bottle of water, and a work boot's print on the floor.

const double _floorY = 40;
const Rect _window = Rect.fromLTRB(-100, -306, 40, -214);

void paintCabin6(Canvas c, Rect v, double t) {
  ceiling(c, v, -342);
  panelling(c, Rect.fromLTRB(v.left, -342, v.right, _floorY), 'nt_cabin6_wall', pitch: 76);
  cabinFloor(c, v, _floorY);
  kickPlate(c, v, _floorY);
  roomLight(c, v, _window.center, 520, tint: kMoon, strength: 0.5);
  trainWindow(c, _window, t, blind: 0.5, moonX: 0.6);
  _connectingDoor(c);
  _corridorDoor(c);
  _berth(c);
  _bottle(c);
  _bootPrint(c);
  finish(c, v);
}

void glowCabin6(Canvas c, Rect v, double t) {
  windowGlow(c, _window, t, blind: 0.5, floorY: _floorY, lean: 30);
  // Corridor light under the door.
  c.drawRect(const Rect.fromLTRB(100, 34, 202, 38), fill(const Color(0x99FFD8A0)));
  lampGlow(c, const Offset(151, 40), 70, const Color(0xFF5A4630));
  // The brass catches what little light there is.
  c.drawCircle(const Offset(-182, -96), 2, fill(const Color(0x88F6E1A8)));
}

void _connectingDoor(Canvas c) {
  const r = Rect.fromLTRB(-260, -272, -154, _floorY - 2);
  shadedRect(c, r.inflate(6), kVarnishDeep, radius: 2);
  shadedRect(c, r, darken(kVarnish, 0.08));
  for (final p in [const Rect.fromLTRB(-246, -252, -168, -118), const Rect.fromLTRB(-246, -96, -168, 20)]) {
    shadedRect(c, p, darken(kVarnish, 0.25), light: Alignment.bottomRight);
    c.drawRect(p.deflate(4), stroke(darken(kVarnish, 0.4), 1));
  }
  // Escutcheon, lever handle and the staff keyhole below it.
  final plate = RRect.fromRectAndRadius(const Rect.fromLTRB(-187, -110, -173, -40), const Radius.circular(4));
  c.drawRRect(plate.shift(const Offset(1.5, 2)), fill(const Color(0x66000000)));
  c.drawRRect(plate, Paint()..shader = Gradient.linear(const Offset(-187, 0), const Offset(-173, 0), const [Color(0xFFF0D8A0), kBrass, Color(0xFF7A5A28)], const [0, 0.4, 1]));
  c.drawLine(const Offset(-180, -92), const Offset(-200, -88), stroke(const Color(0x66000000), 6));
  c.drawLine(const Offset(-180, -94), const Offset(-201, -90), stroke(kBrass, 5));
  brass(c, const Offset(-180, -94), 5);
  c.drawLine(const Offset(-197, -92), const Offset(-182, -96), stroke(const Color(0x99FFF2C8), 1.2));
  c.drawCircle(const Offset(-180, -60), 3, fill(const Color(0xFF0E0A06)));
  c.drawPath(Path()
    ..moveTo(-181.5, -59)
    ..lineTo(-182.5, -52)
    ..lineTo(-177.5, -52)
    ..lineTo(-178.5, -59)
    ..close(), fill(const Color(0xFF0E0A06)));
  // Fresh brass filings, scattered below the keyhole.
  for (var i = 0; i < 18; i++) {
    final x = -192 + hash(i + 40) * 24;
    final y = -44 + hash(i + 60) * 26;
    c.drawCircle(Offset(x, y), 0.8 + hash(i + 80) * 1.1, fill(const Color(0xFFE8C878)));
  }
}

void _corridorDoor(Canvas c) {
  const r = Rect.fromLTRB(98, -284, 204, _floorY - 2);
  cabinDoor(c, r, handleLeft: true);
  // The booking card in its brass holder.
  const holder = Rect.fromLTRB(106, -206, 166, -176);
  wallShadow(c, holder, dx: 2, dy: 3);
  shadedRect(c, holder, kBrass, radius: 2);
  const card = Rect.fromLTRB(110, -202, 162, -180);
  c.drawRect(card, fill(const Color(0xFFF4EEDC)));
  c.drawRect(const Rect.fromLTRB(110, -202, 162, -197), fill(const Color(0xFF2A4A8A)));
  typeLines(c, const Rect.fromLTRB(114, -194, 158, -182), color: const Color(0xFF2A2A3A), step: 4, seed: 6, weight: 1.2);
  // The inspector's tick.
  c.drawPath(Path()
    ..moveTo(146, -186)
    ..lineTo(150, -182)
    ..lineTo(158, -192), stroke(const Color(0xFFC0302A), 1.6));
}

void _berth(Canvas c) {
  // The berth under the window, its back to the wall, made tight: a padded
  // backrest, a smooth sheet, crisp corners, a folded towel.
  const l = -128.0, r = 38.0;
  final back = Rect.fromLTRB(l + 4, -34, r - 4, 6);
  c.drawRRect(RRect.fromRectAndRadius(back.shift(const Offset(0, 4)), const Radius.circular(6)), fill(const Color(0x44000000)));
  c.drawRRect(RRect.fromRectAndRadius(back, const Radius.circular(6)), Paint()..shader = Gradient.linear(back.topCenter, back.bottomCenter, const [Color(0xFF3A5A7A), Color(0xFF243A52)]));
  for (var x = back.left + 28; x < back.right - 10; x += 28) {
    c.drawCircle(Offset(x, back.center.dy), 1.6, fill(const Color(0xFF16263A)));
  }
  const front = Rect.fromLTRB(l - 8, 46, r + 8, 96);
  contactShadow(c, Rect.fromLTRB(front.left, front.bottom - 8, front.right, front.bottom + 6), opacity: 0.6);
  shadedRect(c, front, kVarnish, light: Alignment.topCenter);
  for (var x = front.left + 60; x < front.right - 10; x += 60) {
    c.drawLine(Offset(x, front.top + 8), Offset(x, front.bottom - 6), stroke(const Color(0x44000000), 1.5));
  }
  c.drawRect(Rect.fromLTRB(front.left, front.top, front.right, front.top + 4), fill(const Color(0xFF9A7A40)));
  final top = Path()
    ..moveTo(l, 4)
    ..lineTo(r, 4)
    ..lineTo(r + 8, 46)
    ..lineTo(l - 8, 46)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 4), const Offset(0, 46), const [Color(0xFFD6D0C2), Color(0xFFF2ECDE)]));
  // The sheet turned down over a tight railway blanket.
  final blanket = Path()
    ..moveTo(l + 2, 14)
    ..lineTo(r - 44, 14)
    ..lineTo(r - 42, 46)
    ..lineTo(l - 6, 46)
    ..close();
  c.drawPath(blanket, fill(const Color(0xFF7A2A2A)));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(l + 14 + k * 40.0, 16), Offset(l + 8 + k * 42.0, 44), stroke(const Color(0x55D8B070), 1.4));
  }
  c.drawPath(Path()
    ..moveTo(r - 44, 14)
    ..lineTo(r - 34, 14)
    ..lineTo(r - 32, 46)
    ..lineTo(r - 42, 46)
    ..close(), fill(const Color(0xFFF6F2E8)));
  // Crisp hospital corners at the foot.
  c.drawPath(Path()
    ..moveTo(l - 8, 46)
    ..lineTo(l, 58)
    ..lineTo(l - 8, 70)
    ..close(), fill(const Color(0xFFE8E2D4)));
  final pillow = RRect.fromRectAndRadius(Rect.fromLTRB(r - 30, 8, r - 2, 36), const Radius.circular(9));
  c.drawRRect(pillow.shift(const Offset(0, 3)), fill(const Color(0x33000000)));
  c.drawRRect(pillow, Paint()..shader = Gradient.linear(pillow.outerRect.topLeft, pillow.outerRect.bottomRight, const [Color(0xFFFFFFFF), Color(0xFFD8D2C4)]));
  berthEnd(c, l - 14, 12, -40, 96);
  berthEnd(c, r + 2, 12, -44, 96);
  const towel = Rect.fromLTRB(l + 30, 18, l + 70, 32);
  shadedRect(c, towel, const Color(0xFFE8E4DA), light: Alignment.topCenter, radius: 2);
  c.drawLine(Offset(towel.left, towel.center.dy), Offset(towel.right, towel.center.dy), stroke(const Color(0xFF8A2A2A), 1.4));
}

void _bottle(Canvas c) {
  // A complimentary bottle of water, seal unbroken.
  const r = Rect.fromLTRB(66, 140, 84, 174);
  contactShadow(c, r, opacity: 0.4);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, const [Color(0x88C8E0F0), Color(0xCC7FA6C0), Color(0x88A8C8DC)], const [0, 0.5, 1]));
  c.drawRect(const Rect.fromLTRB(66, 150, 84, 160), fill(const Color(0xFF2A6AAA)));
  c.drawRect(const Rect.fromLTRB(70, 133, 80, 140), fill(const Color(0xAAB8D4E4)));
  c.drawRect(const Rect.fromLTRB(70, 129, 80, 134), fill(const Color(0xFF2A6AAA)));
  c.drawLine(const Offset(70, 143), const Offset(70, 170), stroke(const Color(0x66FFFFFF), 1.5));
}

void _bootPrint(Canvas c) {
  // A heavy work boot's print in grime, by the connecting door.
  c.save();
  c.translate(-124, 220);
  c.rotate(-0.25);
  c.scale(1, 0.55);
  final ink = fill(const Color(0x7A16100A));
  c.drawPath(Path()
    ..moveTo(-26, -10)
    ..quadraticBezierTo(-30, -22, -14, -24)
    ..lineTo(12, -22)
    ..quadraticBezierTo(22, -18, 16, -6)
    ..lineTo(8, 0)
    ..lineTo(-20, 2)
    ..close(), ink);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-16, 8, 8, 24), const Radius.circular(5)), ink);
  final tread = stroke(const Color(0x553A2A1A), 2);
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(-22 + k * 8.0, -18), Offset(-20 + k * 8.0, -4), tread);
  }
  c.drawLine(const Offset(-12, 14), const Offset(4, 14), tread);
  c.drawLine(const Offset(-12, 19), const Offset(4, 19), tread);
  c.restore();
}
