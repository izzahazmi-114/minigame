import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Cabin 3, yours: the window on the night with its blind half up, a
/// reading lamp, the corner washbasin under its mirror, your jacket on the
/// hook, the made-up berth with your notebook, and your bag on the floor.

const double _floorY = -40;
const Rect _window = Rect.fromLTRB(-66, -306, 66, -224);
const Offset _lamp = Offset(-96, -238);

void paintCabin3(Canvas c, Rect v, double t) {
  ceiling(c, v, -342);
  panelling(c, Rect.fromLTRB(v.left, -342, v.right, _floorY), 'nt_cabin3_wall', pitch: 76);
  cabinFloor(c, v, _floorY);
  kickPlate(c, v, _floorY);
  roomLight(c, v, _lamp, 520, strength: 0.5);
  trainWindow(c, _window, t, blind: 0.3, moonX: 0.25);
  wallLamp(c, _lamp);
  _basin(c);
  _jacket(c);
  _berth(c, t);
  _bag(c);
  finish(c, v);
}

void glowCabin3(Canvas c, Rect v, double t) {
  windowGlow(c, _window, t, blind: 0.3, floorY: -40, lean: 60, strength: 0.9);
  wallLampGlow(c, _lamp, radius: 150, t: t);
  // The lamp's pool on the berth.
  c.drawOval(const Rect.fromLTRB(-60, 20, 120, 70), Paint()..shader = Gradient.radial(const Offset(20, 45), 90, const [Color(0x33FFC27A), Color(0x00FFC27A)]));
}

void _basin(Canvas c) {
  // A mirror over a fold-down washbasin cabinet in the corner.
  const mirror = Rect.fromLTRB(-198, -300, -126, -214);
  wallShadow(c, mirror.inflate(5));
  shadedRect(c, mirror.inflate(5), kBrass, radius: 4);
  c.drawRect(mirror, Paint()..shader = Gradient.linear(mirror.topLeft, mirror.bottomRight, const [Color(0xFF7A8A9A), Color(0xFF3A4654), Color(0xFF5A6A7A)], const [0, 0.55, 1]));
  c.drawLine(mirror.topLeft.translate(10, 6), mirror.bottomLeft.translate(26, -10), stroke(const Color(0x33FFFFFF), 6));
  const cab = Rect.fromLTRB(-204, -176, -120, _floorY + 2);
  contactShadow(c, cab, opacity: 0.4);
  shadedRect(c, cab, kVarnishDark);
  // The basin lid folded up, a tap, and a towel rail.
  final lid = Rect.fromLTRB(cab.left + 6, cab.top - 50, cab.right - 6, cab.top);
  shadedRect(c, lid, const Color(0xFF9AA0A6), radius: 3);
  c.drawRect(lid.deflate(6), stroke(const Color(0x55000000), 1));
  brass(c, Offset(lid.center.dx, lid.bottom - 8), 3);
  shadedRect(c, Rect.fromLTRB(cab.left - 2, cab.top, cab.right + 2, cab.top + 8), const Color(0xFFB8BEC4), light: Alignment.topCenter);
  for (var k = 0; k < 2; k++) {
    final d = Rect.fromLTWH(cab.left + 6, cab.top + 16 + k * 60.0, cab.width - 12, 52);
    shadedRect(c, d, kVarnish, light: Alignment.bottomRight);
    brass(c, Offset(d.right - 8, d.center.dy), 2.4);
  }
  c.drawLine(Offset(cab.left + 4, cab.top + 12), Offset(cab.right - 4, cab.top + 12), stroke(kBrass, 2));
  c.drawRect(Rect.fromLTRB(cab.left + 14, cab.top + 12, cab.left + 40, cab.top + 50), fill(const Color(0xFFE8E2D2)));
}

void _jacket(Canvas c) {
  // Your linen jacket and a straw hat on the brass hooks.
  brass(c, const Offset(170, -300), 3.4);
  brass(c, const Offset(196, -300), 3.4);
  final coat = Path()
    ..moveTo(170, -298)
    ..quadraticBezierTo(150, -292, 146, -270)
    ..lineTo(140, -160)
    ..lineTo(198, -160)
    ..lineTo(192, -270)
    ..quadraticBezierTo(188, -292, 170, -298)
    ..close();
  final b = coat.getBounds();
  wallShadow(c, b.deflate(6));
  c.drawPath(coat, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, const [Color(0xFFCEC2A4), Color(0xFFA89A7A), Color(0xFF7E7258)], const [0, 0.5, 1]));
  c.drawLine(const Offset(170, -294), const Offset(168, -162), stroke(const Color(0x44000000), 1.4));
  c.drawOval(const Rect.fromLTRB(176, -312, 216, -296), fill(const Color(0xFFC8A868)));
  c.drawOval(const Rect.fromLTRB(186, -322, 206, -302), fill(const Color(0xFFB8985A)));
  c.drawRect(const Rect.fromLTRB(186, -308, 206, -304), fill(const Color(0xFF3A2A1A)));
}

void _berth(Canvas c, double t) {
  // The lower berth along the wall: a varnished base, a made-up mattress
  // and a folded blanket, the pillow by the window end.
  const front = Rect.fromLTRB(-34, 70, 214, 124);
  contactShadow(c, Rect.fromLTRB(front.left, front.bottom - 8, front.right, front.bottom + 6), opacity: 0.6);
  shadedRect(c, front, kVarnish, light: Alignment.topCenter);
  for (var x = front.left + 60; x < front.right; x += 62) {
    c.drawLine(Offset(x, front.top + 8), Offset(x, front.bottom - 6), stroke(const Color(0x44000000), 1.5));
  }
  c.drawRect(Rect.fromLTRB(front.left, front.top, front.right, front.top + 4), fill(const Color(0xFF9A7A40)));
  final top = Path()
    ..moveTo(-22, 22)
    ..lineTo(206, 22)
    ..lineTo(214, 70)
    ..lineTo(-34, 70)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 22), const Offset(0, 70), const [Color(0xFFCFC8B8), Color(0xFFEDE6D6)]));
  c.drawLine(const Offset(-34, 70), const Offset(214, 70), stroke(const Color(0xFFB8B0A0), 3));
  // A striped railway blanket folded at the foot.
  final blanket = Path()
    ..moveTo(-20, 26)
    ..lineTo(36, 26)
    ..lineTo(32, 68)
    ..lineTo(-30, 68)
    ..close();
  c.drawPath(blanket, fill(const Color(0xFF7A2A2A)));
  for (var k = 0; k < 4; k++) {
    final y = 32 + k * 10.0;
    c.drawLine(Offset(-24 - k * 1.5, y), Offset(34 - k * 0.5, y), stroke(const Color(0xFFD8B070), 1.4));
  }
  // The pillow.
  final pillow = RRect.fromRectAndRadius(const Rect.fromLTRB(150, 24, 204, 52), const Radius.circular(10));
  c.drawRRect(pillow.shift(const Offset(0, 3)), fill(const Color(0x33000000)));
  c.drawRRect(pillow, Paint()..shader = Gradient.linear(const Offset(150, 24), const Offset(204, 52), const [Color(0xFFFFFFFF), Color(0xFFD8D2C4)]));
  berthEnd(c, -40, 14, -6, 124);
  berthEnd(c, 206, 14, -14, 124);
  // Your notebook lying open on the sheet, a pencil across it.
  c.save();
  c.translate(90, 58);
  c.rotate(-0.06);
  const book = Rect.fromLTRB(-36, -13, 36, 13);
  c.drawRect(book.shift(const Offset(2, 3)), fill(const Color(0x55000000)));
  c.drawRect(book.inflate(2), fill(const Color(0xFF2A3A5A)));
  for (final side in [const Rect.fromLTRB(-35, -12, -1, 12), const Rect.fromLTRB(1, -12, 35, 12)]) {
    c.drawRect(side, fill(const Color(0xFFF4EEDC)));
    typeLines(c, side.deflate(4), color: const Color(0xFF3A4A7A), step: 3.4, seed: side.left.toInt().abs(), weight: 0.9);
  }
  c.drawLine(const Offset(0, -12), const Offset(0, 12), stroke(const Color(0x66000000), 1));
  c.drawLine(const Offset(-20, 16), const Offset(24, 6), stroke(const Color(0xFFE0B040), 2.4));
  c.restore();
}

void _bag(Canvas c) {
  // A leather holdall with two handles and a brass zip.
  const r = Rect.fromLTRB(-178, 156, -82, 206);
  contactShadow(c, r, opacity: 0.6);
  final body = RRect.fromRectAndCorners(r, topLeft: const Radius.circular(20), topRight: const Radius.circular(20), bottomLeft: const Radius.circular(6), bottomRight: const Radius.circular(6));
  c.drawRRect(body, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFF8A5A34), Color(0xFF5A3418), Color(0xFF3A200E)], const [0, 0.5, 1]));
  c.drawLine(Offset(r.left + 14, r.top + 6), Offset(r.right - 14, r.top + 6), stroke(kBrass, 1.6));
  for (final x in [r.left + 30.0, r.right - 30]) {
    c.drawPath(Path()
      ..moveTo(x - 10, r.top + 4)
      ..quadraticBezierTo(x, r.top - 18, x + 10, r.top + 4), stroke(const Color(0xFF3A200E), 3.5));
  }
  c.drawRect(Rect.fromLTRB(r.left + 8, r.top + 22, r.right - 8, r.top + 26), fill(const Color(0x33000000)));
  c.drawRect(Rect.fromLTWH(r.center.dx - 8, r.top + 30, 16, 10), fill(const Color(0xFFE8E0C8)));
}
