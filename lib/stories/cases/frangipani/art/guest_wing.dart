import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Guest Wing: Dr. Lim's room. The door and its dead light switch, the
/// writing desk with his pad and the land papers, a bed made with hospital
/// corners, his black bag and polished shoes, and a window on the storm.

const Rect _win = Rect.fromLTWH(60, -280, 110, 150);

void paintGuestWing(Canvas c, Rect v, double t) {
  shell(c, v, 'guest_wing', wall: const Color(0xFF4A4C5E), pattern: WallPattern.stripes);
  roomLight(c, v, const Offset(115, -180), 480, tint: kMoon, strength: 0.55);
  window(c, _win, t);
  door(c, const Rect.fromLTWH(-206, -90, 40, 208), knobLeft: false);
  _switch(c, v);
  _desk(c);
  _bed(c);
  _bag(c);
  _shoes(c);
  finish(c, v);
}

void glowGuestWing(Canvas c, Rect v, double t) {
  windowGlow(c, _win, t, shaftLean: 10);
  lightningWash(c, v, t);
}

void _switch(Canvas c, Rect v) {
  c.drawLine(Offset(-147, v.top), const Offset(-147, -56), stroke(const Color(0xFF2A2A2A), 2));
  const plate = Rect.fromLTWH(-157, -56, 20, 30);
  wallShadow(c, plate, dx: 1.5, dy: 2.5);
  shadedRect(c, plate, const Color(0xFF6A4A30), radius: 3);
  c.drawCircle(const Offset(-147, -52), 1.2, fill(const Color(0xFF2A1A10)));
  c.drawCircle(const Offset(-147, -30), 1.2, fill(const Color(0xFF2A1A10)));
  shadedRect(c, const Rect.fromLTWH(-150, -46, 6, 12), const Color(0xFFE8DCC0), radius: 2);
}

void _desk(Canvas c) {
  const wood = Color(0xFF5A3620);
  contactShadow(c, const Rect.fromLTRB(-124, 80, 34, 118), opacity: 0.55);
  leg(c, -116, 26, 116, wood, w: 6);
  leg(c, 28, 26, 116, wood, w: 6);
  shadedRect(c, const Rect.fromLTRB(-122, -30, 34, 28), wood);
  for (final x in [-116.0, -60.0]) {
    final d = Rect.fromLTWH(x, -24, 50, 20);
    shadedRect(c, d, darken(wood, 0.1), light: Alignment.bottomRight);
    brass(c, d.center, 2.2);
  }
  final top = Path()
    ..moveTo(-122, -42)
    ..lineTo(32, -42)
    ..lineTo(38, -30)
    ..lineTo(-128, -30)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, -42), const Offset(0, -30), [lighten(wood, 0.2), wood]));
  carvedEdge(c, -128, 38, -30, wood);
  // Dr. Lim's prescription pad and pen.
  final pad = Path()
    ..moveTo(-94, -52)
    ..lineTo(-60, -52)
    ..lineTo(-56, -38)
    ..lineTo(-98, -38)
    ..close();
  c.drawPath(pad.shift(const Offset(1, 2)), fill(const Color(0x55000000)));
  c.drawPath(pad, fill(const Color(0xFFF4F0E6)));
  c.drawLine(const Offset(-93, -49), const Offset(-61, -49), stroke(const Color(0xFF2A4A8A), 2));
  for (var k = 0; k < 2; k++) {
    c.drawLine(Offset(-90, -45 + k * 3.0), Offset(-64, -45 + k * 3.0), stroke(const Color(0xFF3A3A3A), 0.7));
  }
  c.drawLine(const Offset(-96, -58), const Offset(-70, -54), stroke(const Color(0xFF1A1A1A), 2.2));
  // The folder of land papers, a page hanging over the edge.
  final folder = Path()
    ..moveTo(-34, -46)
    ..lineTo(18, -46)
    ..lineTo(24, -32)
    ..lineTo(-40, -32)
    ..close();
  c.drawPath(folder, fill(const Color(0xFFB89A60)));
  c.drawPath(Path()
    ..moveTo(-30, -44)
    ..lineTo(16, -44)
    ..lineTo(20, -34)
    ..lineTo(-34, -34)
    ..close(), fill(const Color(0xFFF0EADA)));
  final page = Path()
    ..moveTo(-24, -31)
    ..lineTo(12, -31)
    ..quadraticBezierTo(14, -8, 10, 16)
    ..lineTo(-22, 16)
    ..quadraticBezierTo(-26, -8, -24, -31)
    ..close();
  c.drawPath(page.shift(const Offset(2, 2)), fill(const Color(0x44000000)));
  c.drawPath(page, Paint()..shader = Gradient.linear(const Offset(0, -31), const Offset(0, 16), const [Color(0xFFE8E2D2), Color(0xFFC8C0AE)]));
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(-18, -24 + k * 6.0), Offset(6, -24 + k * 6.0), stroke(const Color(0x885A5A5A), 0.7));
  }
  c.drawPath(Path()
    ..moveTo(-16, 10)
    ..quadraticBezierTo(-10, 2, -6, 9)
    ..quadraticBezierTo(-2, 14, 4, 6), stroke(const Color(0xFF1A2A5A), 1.1));
}

void _bed(Canvas c) {
  const wood = Color(0xFF4A2C18);
  contactShadow(c, const Rect.fromLTRB(40, 180, 200, 214), opacity: 0.6);
  leg(c, 46, 196, 214, wood, w: 6);
  leg(c, 194, 196, 214, wood, w: 6);
  // Headboard against the wall.
  final head = Path()
    ..moveTo(42, 70)
    ..lineTo(42, 30)
    ..quadraticBezierTo(120, 8, 198, 30)
    ..lineTo(198, 70)
    ..close();
  c.drawPath(head, Paint()..shader = Gradient.linear(const Offset(0, 14), const Offset(0, 70), [lighten(wood, 0.15), darken(wood, 0.2)]));
  carvedEdge(c, 50, 190, 34, wood);
  // Crisp sheet in perspective, a folded blanket, hospital corners.
  final top = Path()
    ..moveTo(52, 66)
    ..lineTo(188, 66)
    ..lineTo(194, 168)
    ..lineTo(46, 168)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 66), const Offset(0, 168), const [Color(0xFFC8C2B6), Color(0xFFF2EEE6)]));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(64, 72, 176, 94), const Radius.circular(8)), fill(const Color(0x33000000)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(62, 70, 178, 92), const Radius.circular(8)), Paint()..shader = Gradient.linear(const Offset(0, 70), const Offset(0, 92), const [Color(0xFFFFFFFF), Color(0xFFD8D2C6)]));
  final blanket = Path()
    ..moveTo(49, 128)
    ..lineTo(191, 128)
    ..lineTo(194, 168)
    ..lineTo(46, 168)
    ..close();
  c.drawPath(blanket, fill(const Color(0xFF56607A)));
  c.drawLine(const Offset(49, 130), const Offset(191, 130), stroke(const Color(0x66FFFFFF), 1.5));
  for (final x in [70.0, 170.0]) {
    c.drawLine(Offset(x, 132), Offset(x + (x < 100 ? -3 : 3), 166), stroke(const Color(0xFF8A94AA), 1.5));
  }
  const front = Rect.fromLTRB(46, 168, 194, 192);
  c.drawRect(front, Paint()..shader = Gradient.linear(front.topCenter, front.bottomCenter, const [Color(0xFF4A5268), Color(0xFF2E3444)]));
  final corner = stroke(const Color(0xAA9AA4BA), 1.4);
  c.drawLine(const Offset(46, 170), const Offset(62, 192), corner);
  c.drawLine(const Offset(194, 170), const Offset(178, 192), corner);
  shadedRect(c, const Rect.fromLTRB(40, 190, 200, 200), wood);
}

void _bag(Canvas c) {
  // A black Gladstone bag with three brass wheels.
  const r = Rect.fromLTWH(-150, 200, 90, 60);
  contactShadow(c, r, opacity: 0.65);
  c.drawArc(const Rect.fromLTRB(-122, 200, -88, 222), pi, pi, false, stroke(const Color(0xFF1A1414), 4));
  final body = Path()
    ..moveTo(-148, 214)
    ..lineTo(-62, 214)
    ..quadraticBezierTo(-58, 240, -66, 258)
    ..lineTo(-144, 258)
    ..quadraticBezierTo(-152, 240, -148, 214)
    ..close();
  c.drawPath(body, Paint()..shader = Gradient.linear(const Offset(-150, 214), const Offset(-60, 258), const [Color(0xFF3A3434), Color(0xFF141010), Color(0xFF0A0808)], const [0, 0.5, 1]));
  c.drawPath(Path()
    ..moveTo(-140, 222)
    ..quadraticBezierTo(-110, 218, -80, 224), stroke(const Color(0x44FFFFFF), 2));
  shadedRect(c, const Rect.fromLTRB(-150, 208, -60, 216), const Color(0xFF2A2222), radius: 2);
  shadedRect(c, const Rect.fromLTRB(-112, 207, -98, 219), kBrass, radius: 2);
  for (var k = 0; k < 3; k++) {
    brass(c, Offset(-128 + k * 9.0, 236), 3.4);
  }
  c.drawLine(const Offset(-144, 250), const Offset(-66, 250), stroke(const Color(0x33FFFFFF), 0.8));
}

void _shoes(Canvas c) {
  for (final x in [-32.0, 10.0]) {
    final y = x < 0 ? 250.0 : 252.0;
    c.drawOval(Rect.fromLTWH(x, y + 14, 38, 6), fill(const Color(0x66000000)));
    final shoe = Path()
      ..moveTo(x, y + 16)
      ..lineTo(x, y + 6)
      ..quadraticBezierTo(x + 2, y, x + 10, y + 2)
      ..quadraticBezierTo(x + 22, y + 4, x + 32, y + 9)
      ..quadraticBezierTo(x + 38, y + 12, x + 36, y + 16)
      ..close();
    c.drawPath(shoe, Paint()..shader = Gradient.linear(Offset(x, y), Offset(x, y + 16), const [Color(0xFF3A3434), Color(0xFF0A0808)]));
    c.drawLine(Offset(x + 1, y + 16), Offset(x + 36, y + 16), stroke(const Color(0xFF2A1A12), 2));
    c.drawPath(Path()
      ..moveTo(x + 18, y + 5)
      ..quadraticBezierTo(x + 26, y + 6, x + 32, y + 10), stroke(const Color(0xCCFFFFFF), 1.2));
    c.drawCircle(Offset(x + 4, y + 15), 1, fill(const Color(0xFFB0B0B0)));
  }
}
