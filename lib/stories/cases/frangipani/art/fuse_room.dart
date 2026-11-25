import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Fuse Cupboard: bare stained plaster, the steel fuse board with its
/// one battery LED, a dusty shelf, and a mop in a bucket.

const Offset _led = Offset(56, -150);

void paintFuseRoom(Canvas c, Rect v, double t) {
  shell(c, v, 'fuse_room', floorY: 160, wall: const Color(0xFF55544E), wainscot: false, floor: const Color(0xFF55402E));
  _stains(c);
  _pipes(c, v);
  roomLight(c, v, const Offset(0, -90), 420, tint: const Color(0xFFFF6A50), strength: 0.6);
  _fuseBoard(c, t);
  _shelf(c);
  _bucket(c);
  // The way back: light from the kitchen spilling across the threshold.
  final spill = Path()
    ..moveTo(150, 200)
    ..lineTo(v.right, 190)
    ..lineTo(v.right, 330)
    ..lineTo(130, 320)
    ..close();
  c.drawPath(spill, fill(const Color(0x14C8D4E0)));
  c.drawLine(const Offset(150, 200), const Offset(130, 320), stroke(const Color(0x55000000), 3));
  finish(c, v);
}

void glowFuseRoom(Canvas c, Rect v, double t) {
  final pulse = 0.65 + 0.35 * (0.5 + 0.5 * sin(t * 2.4));
  lampGlow(c, _led, 34 * pulse + 10, const Color(0xFFFF3020));
  c.drawCircle(_led, 3.2, fill(Color.fromRGBO(255, 70, 50, 0.6 + 0.4 * pulse)));
  c.drawCircle(_led.translate(-1, -1), 1.2, fill(const Color(0xFFFFE0D0)));
}

void _stains(Canvas c) {
  for (final s in const [Rect.fromLTWH(-150, -300, 40, 300), Rect.fromLTWH(96, -260, 24, 200), Rect.fromLTWH(-30, 30, 70, 110)]) {
    c.drawRect(s, Paint()..shader = Gradient.linear(s.topCenter, s.bottomCenter, const [Color(0x00000000), Color(0x30201A10), Color(0x00000000)], const [0, 0.5, 1]));
  }
  final crack = Path()
    ..moveTo(-200, -120)
    ..lineTo(-186, -96)
    ..lineTo(-190, -70)
    ..lineTo(-176, -40);
  c.drawPath(crack, stroke(const Color(0x66000000), 1.2));
  // Cobweb in the corner.
  final web = stroke(const Color(0x40D0D0D0), 0.7);
  for (var k = 0; k < 5; k++) {
    final a = k * pi / 10;
    c.drawLine(const Offset(-210, -330), Offset(-210 + cos(a) * 60, -330 + sin(a) * 60), web);
  }
  for (var r = 15.0; r <= 55; r += 13) {
    c.drawArc(Rect.fromCircle(center: const Offset(-210, -330), radius: r), 0, pi / 2.4, false, web);
  }
}

void _pipes(Canvas c, Rect v) {
  void pipe(Offset a, Offset b, double w) {
    c.drawLine(a.translate(2, 3), b.translate(2, 3), stroke(const Color(0x55000000), w));
    c.drawLine(a, b, stroke(const Color(0xFF6A6E70), w));
    c.drawLine(a.translate(-w / 4, 0), b.translate(-w / 4, 0), stroke(const Color(0x66FFFFFF), 1));
  }

  pipe(Offset(v.left, -290), Offset(v.right, -290), 10);
  for (var x = -150.0; x < v.right; x += 120) {
    c.drawRect(Rect.fromLTWH(x, -297, 8, 14), fill(const Color(0xFF4A4C4E)));
  }
  for (final x in [-50.0, -20.0, 30.0]) {
    pipe(Offset(x, v.top), Offset(x, -200), 7);
  }
}

void _fuseBoard(Canvas c, double t) {
  const box = Rect.fromLTWH(-80, -200, 160, 220);
  wallShadow(c, box, dx: 6, dy: 8);
  shadedRect(c, box, const Color(0xFF68707A), radius: 4);
  for (final p in [box.topLeft + const Offset(6, 6), box.topRight + const Offset(-6, 6), box.bottomLeft + const Offset(6, -6), box.bottomRight + const Offset(-6, -6)]) {
    c.drawCircle(p, 2.2, fill(const Color(0xFF3A3E44)));
  }
  const inner = Rect.fromLTWH(-70, -190, 140, 200);
  shadedRect(c, inner, const Color(0xFF2E3338), light: Alignment.bottomRight);
  // The main switch, lever down.
  const mainSw = Rect.fromLTWH(-58, -180, 44, 64);
  shadedRect(c, mainSw, const Color(0xFF1E2226), radius: 3);
  c.drawRect(const Rect.fromLTWH(-40, -170, 8, 44), fill(const Color(0xFF0C0E10)));
  shadedRect(c, const Rect.fromLTWH(-48, -138, 24, 14), const Color(0xFF9A1A14), radius: 3);
  // Warning sign and the LED housing.
  final warn = Path()
    ..moveTo(16, -158)
    ..lineTo(40, -158)
    ..lineTo(28, -180)
    ..close();
  c.drawPath(warn, fill(const Color(0xFFE8B820)));
  c.drawPath(warn, stroke(const Color(0xFF1A1A1A), 1.5));
  c.drawLine(const Offset(28, -174), const Offset(28, -166), stroke(const Color(0xFF1A1A1A), 2));
  c.drawCircle(const Offset(28, -162), 1.2, fill(const Color(0xFF1A1A1A)));
  c.drawCircle(_led, 5, fill(const Color(0xFF1A1C1E)));
  c.drawCircle(_led, 3, fill(const Color(0xFF7A1A14)));
  // Ceramic fuse carriers.
  for (var i = 0; i < 5; i++) {
    final r = Rect.fromLTWH(-60 + i * 25.0, -106, 20, 30);
    shadedRect(c, r, const Color(0xFFE2DCD0), radius: 3);
    c.drawRect(Rect.fromLTWH(r.left + 7, r.top + 4, 6, 22), fill(const Color(0xFF9A948A)));
    brass(c, r.center.translate(0, -9), 1.8);
  }
  // Five breakers, every one of them down.
  for (var i = 0; i < 5; i++) {
    final r = Rect.fromLTWH(-58 + i * 26.0, -60, 14, 40);
    shadedRect(c, r, const Color(0xFF1C1E22), radius: 2);
    c.drawRect(Rect.fromLTWH(r.left + 4, r.top + 4, 6, 32), fill(const Color(0xFF08090A)));
    shadedRect(c, Rect.fromLTWH(r.left + 1, r.top + 22, 12, 14), const Color(0xFFB0221A), radius: 2);
    c.drawRect(Rect.fromLTWH(r.left, r.bottom + 4, 14, 6), fill(const Color(0xFFD8D0C0)));
  }
  c.drawRect(const Rect.fromLTWH(-64, -6, 128, 10), fill(const Color(0xFF3A3F45)));
}

void _shelf(Canvas c) {
  // Brackets and a dusty plank.
  for (final x in [120.0, 186.0]) {
    final b = Path()
      ..moveTo(x, -104)
      ..lineTo(x + 4, -104)
      ..lineTo(x + 4, -84)
      ..close();
    c.drawPath(b, fill(const Color(0xFF3A3A3A)));
  }
  c.drawRect(const Rect.fromLTRB(110, -104, 200, -96).shift(const Offset(0, 5)), fill(const Color(0x55000000)));
  shadedRect(c, const Rect.fromLTRB(108, -112, 202, -102), kTeak);
  c.drawRect(const Rect.fromLTRB(110, -112, 200, -109), fill(const Color(0x88B8B0A0)));
  // The clean round mark where something stood.
  c.drawOval(Rect.fromCenter(center: Offset(150, -110.5), width: 22, height: 4), fill(kTeak));
  c.drawOval(Rect.fromCenter(center: Offset(150, -110.5), width: 22, height: 4), stroke(const Color(0x66403020), 0.8));
  // An old tin and a box of spare fuses.
  const tin = Rect.fromLTRB(118, -134, 134, -112);
  c.drawRect(tin, Paint()..shader = Gradient.linear(tin.centerLeft, tin.centerRight, const [Color(0xFF5A5040), Color(0xFFA09070), Color(0xFF4A4030)], const [0, 0.5, 1]));
  c.drawOval(const Rect.fromLTRB(118, -136, 134, -132), fill(const Color(0xFF8A7A5A)));
  shadedRect(c, const Rect.fromLTRB(168, -128, 196, -112), const Color(0xFF9A7A4A));
  c.drawRect(const Rect.fromLTRB(172, -124, 192, -118), fill(const Color(0xFFD8CCB0)));
}

void _bucket(Canvas c) {
  // The mop leans out of the bucket, its handle up against the wall.
  c.drawLine(const Offset(-162, 214), const Offset(-148, 62), stroke(const Color(0xFF8A6A44), 5));
  c.drawLine(const Offset(-163, 214), const Offset(-149.5, 62), stroke(const Color(0x55FFFFFF), 1));
  const b = Rect.fromLTRB(-188, 222, -142, 270);
  contactShadow(c, b, opacity: 0.6);
  final body = Path()
    ..moveTo(-188, 224)
    ..lineTo(-142, 224)
    ..lineTo(-147, 268)
    ..lineTo(-183, 268)
    ..close();
  c.drawPath(body, Paint()..shader = Gradient.linear(const Offset(-188, 0), const Offset(-142, 0), const [Color(0xFF5E666E), Color(0xFFC8D0D6), Color(0xFF8A929A), Color(0xFF4A5056)], const [0, 0.3, 0.6, 1]));
  for (final y in [236.0, 256.0]) {
    c.drawLine(Offset(-187 + (y - 224) * 0.11, y), Offset(-143 - (y - 224) * 0.11, y), stroke(const Color(0x66303438), 1.5));
  }
  c.drawOval(const Rect.fromLTRB(-189, 219, -141, 229), fill(const Color(0xFFB0B8C0)));
  c.drawOval(const Rect.fromLTRB(-186, 221, -144, 228), fill(const Color(0xFF2A2E30)));
  // Grey mop strands over the rim.
  for (var k = 0; k < 7; k++) {
    final x = -178 + k * 5.0;
    c.drawLine(Offset(-163, 216), Offset(x, 232 + (k % 3) * 3.0), stroke(const Color(0xFFA8A49A), 2));
  }
  c.drawArc(const Rect.fromLTRB(-186, 202, -144, 240), pi, pi, false, stroke(const Color(0xFF6A7076), 1.6));
}
