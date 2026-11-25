import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Tan Sri's Bedroom: the wide-open window and its soaked sill, the bed
/// and the still shape under the sheet, the bedside cup and stopped clock,
/// petals on the floor, slippers, and the camphor-wood wardrobe.

const Rect _win = Rect.fromLTWH(60, -290, 120, 170);

void paintBedroom(Canvas c, Rect v, double t) {
  shell(c, v, 'bedroom', wall: const Color(0xFF5E4A50), pattern: WallPattern.stripes);
  roomLight(c, v, const Offset(120, -160), 480, tint: kMoon, strength: 0.55);
  window(c, _win, t, open: true);
  _curtain(c, t);
  _sill(c, t);
  _wardrobe(c);
  _bed(c);
  _bedside(c);
  _petals(c);
  _slippers(c);
  finish(c, v);
}

void glowBedroom(Canvas c, Rect v, double t) {
  windowGlow(c, _win, t, open: true, shaftLean: 30);
  lightningWash(c, v, t);
}

void _curtain(Canvas c, double t) {
  // A thin curtain blown in from the open window.
  final billow = sin(t * 1.3) * 10 + sin(t * 3.1) * 3;
  final p = Path()
    ..moveTo(_win.left - 4, _win.top - 8)
    ..lineTo(_win.left + 26, _win.top - 8)
    ..quadraticBezierTo(_win.left + 40 + billow, _win.center.dy, _win.left + 20 + billow * 1.6, _win.bottom + 30)
    ..lineTo(_win.left - 8 + billow, _win.bottom + 26)
    ..quadraticBezierTo(_win.left - 2, _win.center.dy, _win.left - 4, _win.top - 8)
    ..close();
  c.drawPath(p, fill(const Color(0x88E8E2D6)));
  c.drawPath(p, stroke(const Color(0x44FFFFFF), 1));
  c.drawRect(Rect.fromLTWH(_win.left - 20, _win.top - 14, _win.width + 40, 5), fill(kBrass));
}

void _sill(Canvas c, double t) {
  // Soaked: a dark wet band, beads of water and drips running down.
  c.drawRect(const Rect.fromLTRB(56, -112, 184, -60), Paint()..shader = Gradient.linear(const Offset(0, -112), const Offset(0, -60), const [Color(0x55101820), Color(0x00101820)]));
  c.drawRect(const Rect.fromLTRB(46, -118, 194, -114), fill(const Color(0x88C0D4E8)));
  for (var i = 0; i < 9; i++) {
    final x = 52 + i * 16.0;
    c.drawOval(Rect.fromCenter(center: Offset(x, -116), width: 9, height: 2.5), fill(const Color(0xAAD8E8F4)));
  }
  for (var i = 0; i < 4; i++) {
    final x = 70 + i * 34.0;
    final y = -104 + ((t * 40 + i * 13) % 30);
    c.drawCircle(Offset(x, y), 1.6, fill(const Color(0xAAC8DCF0)));
  }
}

void _wardrobe(Canvas c) {
  const wood = Color(0xFF5A3820);
  contactShadow(c, const Rect.fromLTRB(-204, 0, -116, 118), opacity: 0.55);
  shadedRect(c, const Rect.fromLTRB(-200, -232, -120, 112), wood);
  // Cornice.
  shadedRect(c, const Rect.fromLTRB(-206, -246, -114, -232), lighten(wood, 0.1));
  carvedEdge(c, -206, -114, -231, wood);
  // Two doors with arched panels and brass escutcheons.
  for (final x in [-196.0, -159.0]) {
    final d = Rect.fromLTWH(x, -224, 35, 216);
    shadedRect(c, d, darken(wood, 0.08));
    final panel = Path()
      ..moveTo(x + 6, -20)
      ..lineTo(x + 6, -190)
      ..quadraticBezierTo(x + 17.5, -206, x + 29, -190)
      ..lineTo(x + 29, -20)
      ..close();
    c.drawPath(panel, fill(darken(wood, 0.3)));
    c.drawPath(panel, stroke(lighten(wood, 0.15), 1));
  }
  brass(c, const Offset(-166, -110), 3);
  brass(c, const Offset(-154, -110), 3);
  // Drawers and bracket feet.
  for (final y in [4.0, 40.0, 76.0]) {
    final d = Rect.fromLTWH(-196, y, 72, 30);
    shadedRect(c, d, darken(wood, 0.1), light: Alignment.bottomRight);
    brass(c, Offset(d.left + 18, d.center.dy), 2.4);
    brass(c, Offset(d.right - 18, d.center.dy), 2.4);
  }
  c.drawRect(const Rect.fromLTRB(-202, 110, -192, 118), fill(darken(wood, 0.3)));
  c.drawRect(const Rect.fromLTRB(-128, 110, -118, 118), fill(darken(wood, 0.3)));
}

void _bed(Canvas c) {
  const wood = Color(0xFF4A2C18);
  contactShadow(c, const Rect.fromLTRB(-190, 230, 62, 262), opacity: 0.6);
  leg(c, -180, 244, 262, wood, w: 8);
  leg(c, 52, 244, 262, wood, w: 8);
  // Carved headboard at his head, a lower footboard.
  shadedRect(c, const Rect.fromLTRB(-200, -10, -182, 250), wood);
  carvedEdge(c, -200, -182, -6, wood);
  brass(c, const Offset(-191, -14), 4.5);
  shadedRect(c, const Rect.fromLTRB(54, 24, 68, 256), wood);
  brass(c, const Offset(61, 20), 4);
  // The mattress top in perspective, under a white sheet.
  final top = Path()
    ..moveTo(-180, 50)
    ..lineTo(50, 50)
    ..lineTo(56, 178)
    ..lineTo(-184, 178)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 50), const Offset(0, 178), const [Color(0xFFB8B0A2), Color(0xFFE2DCD0)]));
  // The sheet hangs over the front in folds.
  const drape = Rect.fromLTRB(-184, 176, 56, 236);
  c.drawRect(drape, Paint()..shader = Gradient.linear(drape.topCenter, drape.bottomCenter, const [Color(0xFFD8D2C6), Color(0xFFA8A090)]));
  for (var k = 0; k < 9; k++) {
    final x = -172 + k * 26.0;
    c.drawRect(Rect.fromLTWH(x, 180, 8, 56), fill(const Color(0x14000000)));
    c.drawLine(Offset(x + 10, 180), Offset(x + 10, 236), stroke(const Color(0x22FFFFFF), 1.5));
  }
  c.drawLine(const Offset(-184, 177), const Offset(56, 177), stroke(const Color(0x55FFFFFF), 1.5));
  // Pillow, with long black hairs that are far too straight.
  const pillow = Rect.fromLTWH(-175, 55, 70, 40);
  c.drawRRect(RRect.fromRectAndRadius(pillow.shift(const Offset(2, 4)), const Radius.circular(12)), fill(const Color(0x33000000)));
  c.drawRRect(RRect.fromRectAndRadius(pillow, const Radius.circular(12)), Paint()..shader = Gradient.radial(pillow.center.translate(-8, -6), 44, const [Color(0xFFF6F3EC), Color(0xFFC8C0B2)]));
  final hair = stroke(const Color(0xE0101010), 0.9);
  for (var k = 0; k < 6; k++) {
    c.drawLine(Offset(-172, 60 + k * 2.4), Offset(-140, 64 + k * 2.4), hair);
  }
  // His grey head on the pillow, the neck with its marks.
  c.drawCircle(const Offset(-128, 80), 14, Paint()..shader = Gradient.radial(const Offset(-132, 74), 18, const [Color(0xFFC8C4BC), Color(0xFF6E6A64)]));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-142, 92, 28, 14), const Radius.circular(6)), fill(const Color(0xFFAE9882)));
  final scratch = stroke(const Color(0xFF8A2A22), 1.1);
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(-138 + k * 7.0, 94), Offset(-133 + k * 7.0, 104), scratch);
  }
  // The still shape under the sheet: soft light on top, shadow beneath.
  const body = Rect.fromLTWH(-150, 92, 150, 76);
  c.drawOval(body.shift(const Offset(6, 14)), Paint()..shader = Gradient.radial(body.center.translate(6, 14), 80, const [Color(0x40000000), Color(0x00000000)]));
  final mound = Path()
    ..moveTo(-146, 110)
    ..quadraticBezierTo(-122, 94, -84, 104)
    ..quadraticBezierTo(-36, 114, 8, 118)
    ..quadraticBezierTo(38, 120, 50, 134)
    ..lineTo(52, 160)
    ..quadraticBezierTo(-44, 168, -146, 152)
    ..close();
  c.drawPath(mound.shift(const Offset(0, 6)), fill(const Color(0x22000000)));
  c.drawPath(mound, Paint()..shader = Gradient.linear(const Offset(0, 96), const Offset(0, 166), const [Color(0xFFF4F0E8), Color(0xFFDDD6CA), Color(0xFFC2BAAC)], const [0, 0.45, 1]));
  final fold = stroke(const Color(0x30605040), 1.3);
  c.drawPath(Path()
    ..moveTo(-130, 122)
    ..quadraticBezierTo(-80, 114, -20, 128), fold);
  c.drawPath(Path()
    ..moveTo(-110, 146)
    ..quadraticBezierTo(-60, 140, 0, 150), fold);
  c.drawPath(Path()
    ..moveTo(8, 120)
    ..quadraticBezierTo(30, 134, 48, 140), fold);
  // Side rail.
  shadedRect(c, const Rect.fromLTRB(-186, 234, 60, 248), wood);
  carvedEdge(c, -186, 60, 246, wood);
}

void _bedside(Canvas c) {
  const wood = Color(0xFF4A2C18);
  contactShadow(c, const Rect.fromLTRB(80, 120, 150, 150), opacity: 0.5);
  leg(c, 85, 132, 150, wood, w: 6);
  leg(c, 145, 132, 150, wood, w: 6);
  shadedRect(c, const Rect.fromLTRB(80, 62, 150, 134), wood);
  shadedRect(c, const Rect.fromLTRB(86, 72, 144, 98), darken(wood, 0.12), light: Alignment.bottomRight);
  brass(c, const Offset(115, 85), 2.6);
  shadedRect(c, const Rect.fromLTRB(76, 56, 154, 64), lighten(wood, 0.12));
  // His cup of herbal drink on its saucer.
  c.drawOval(const Rect.fromLTRB(86, 55, 116, 62), fill(const Color(0xFFE2DCD0)));
  final cup = Path()
    ..moveTo(91, 40)
    ..lineTo(111, 40)
    ..quadraticBezierTo(110, 58, 101, 58)
    ..quadraticBezierTo(92, 58, 91, 40)
    ..close();
  c.drawPath(cup, Paint()..shader = Gradient.linear(const Offset(91, 0), const Offset(111, 0), const [Color(0xFFCFC8BA), Color(0xFFF6F3EC), Color(0xFFB8B0A2)], const [0, 0.5, 1]));
  c.drawLine(const Offset(92, 46), const Offset(110, 46), stroke(const Color(0xFF3A5A8A), 1.6));
  c.drawArc(const Rect.fromLTRB(106, 43, 117, 53), -pi / 2, pi, false, stroke(const Color(0xFFD8D0C2), 2));
  c.drawOval(const Rect.fromLTRB(92, 38, 110, 43), fill(const Color(0xFF5A6A2A)));
  // The bedside clock, knocked over, glass cracked, stopped at 11:52.
  c.save();
  c.translate(132, 46);
  c.rotate(-0.35);
  c.drawCircle(const Offset(-6, -11), 3.5, fill(kBrass));
  c.drawCircle(const Offset(6, -11), 3.5, fill(kBrass));
  brass(c, Offset.zero, 12);
  c.drawCircle(Offset.zero, 9.5, fill(const Color(0xFFF0EAD8)));
  final hour = (11 + 52 / 60) / 12 * 2 * pi;
  const minute = 52 / 60 * 2 * pi;
  c.drawLine(Offset.zero, Offset(sin(hour), -cos(hour)) * 5, stroke(const Color(0xFF1A140E), 1.8));
  c.drawLine(Offset.zero, Offset(sin(minute), -cos(minute)) * 8, stroke(const Color(0xFF1A140E), 1.2));
  final crack = stroke(const Color(0xCC5A5A5A), 0.8);
  c.drawLine(const Offset(-7, -6), const Offset(1, 1), crack);
  c.drawLine(const Offset(1, 1), const Offset(7, -2), crack);
  c.drawLine(const Offset(1, 1), const Offset(3, 8), crack);
  c.restore();
}

void _petals(Canvas c) {
  c.drawOval(const Rect.fromLTRB(84, 284, 206, 322), fill(const Color(0x22A0B8D0)));
  frangipaniFlower(c, const Offset(110, 296), 8, 0.3);
  frangipaniFlower(c, const Offset(150, 306), 9, 1.2);
  frangipaniFlower(c, const Offset(182, 292), 7, 2.0);
  for (var i = 0; i < 6; i++) {
    final at = Offset(98 + i * 18.0, 286 + hash(i + 900) * 30);
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(hash(i + 950) * pi);
    c.drawOval(const Rect.fromLTRB(-5, -2.5, 5, 2.5), fill(const Color(0xFFF2EADA)));
    c.drawOval(const Rect.fromLTRB(-5, -1, -1, 1), fill(const Color(0xFFF2C14E)));
    c.restore();
  }
}

void _slippers(Canvas c) {
  for (final x in [-56.0, -28.0]) {
    final s = Rect.fromLTWH(x, 254, 22, 24);
    c.drawOval(s.shift(const Offset(1, 3)), fill(const Color(0x66000000)));
    c.drawOval(s, Paint()..shader = Gradient.linear(s.topCenter, s.bottomCenter, const [Color(0xFF8A2A30), Color(0xFF4A1218)]));
    c.drawOval(Rect.fromLTWH(x + 4, 256, 14, 10), fill(const Color(0xFF2A0A0E)));
    c.drawArc(Rect.fromLTWH(x + 2, 262, 18, 12), 0, pi, false, stroke(const Color(0xFFC9A15B), 1.2));
  }
}
