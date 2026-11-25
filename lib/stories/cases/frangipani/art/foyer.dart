import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Foyer: a double door to the garden under a fanlight, the tall
/// clock, the estate photo, the umbrella stand, and the stairs up to the
/// study and the master bedroom.

const Rect _fanlight = Rect.fromLTRB(-60, -100, 60, -48);

void paintFoyer(Canvas c, Rect v, double t) {
  shell(c, v, 'foyer', wall: const Color(0xFF6A5442));
  roomLight(c, v, const Offset(0, -40), 520, tint: kMoon, strength: 0.5);
  _stairs(c, v);
  _rug(c);
  door(c, const Rect.fromLTWH(-205, -90, 36, 200), knobLeft: false);
  _gardenDoor(c, t);
  _clock(c, t);
  giltFrame(c, const Rect.fromLTWH(-20, -200, 70, 54), _estatePhoto, border: 6);
  _umbrellaStand(c);
  finish(c, v);
}

void glowFoyer(Canvas c, Rect v, double t) {
  final f = flash(t);
  final glass = Color.lerp(const Color(0xFF3C5474), const Color(0xFFD8E6F4), f)!.withValues(alpha: 0.3 + 0.5 * f);
  lampGlow(c, const Offset(0, -60), 120, Color.lerp(const Color(0xFF1C2A40), const Color(0xFF8090A8), f)!);
  c.save();
  c.clipPath(Path()..addArc(Rect.fromLTRB(_fanlight.left, _fanlight.top, _fanlight.right, _fanlight.bottom + 52), pi, pi));
  c.drawRect(_fanlight, fill(glass));
  c.restore();
  for (final x in [-52.0, 6.0]) {
    c.drawRect(Rect.fromLTWH(x, -32, 46, 50), fill(glass));
  }
  final shaft = Path()
    ..moveTo(-56, 124)
    ..lineTo(56, 124)
    ..lineTo(110, 330)
    ..lineTo(-110, 330)
    ..close();
  windowLight(c, shaft, Color.lerp(const Color(0xFF3A4E6E), const Color(0xFFB8CCE4), f)!);
  lightningWash(c, v, t, strength: 0.16);
}

void _stairs(Canvas c, Rect v) {
  // The gallery landing along the upper wall, and its doors.
  shadedRect(c, Rect.fromLTRB(40, -270, v.right, -200), darken(const Color(0xFF6A5442), 0.35));
  _openDoorway(c, const Rect.fromLTWH(64, -262, 62, 62));
  // Upper flight to the bedroom.
  for (var i = 0; i < 4; i++) {
    final y = -200 - (i + 1) * 16.5;
    final x = 134 + i * 12.0;
    shadedRect(c, Rect.fromLTRB(x, y, v.right + 2, y + 16.5), kTeakDark, light: Alignment.topCenter);
    c.drawRect(Rect.fromLTRB(x, y, v.right + 2, y + 3), fill(lighten(kTeak, 0.1)));
  }
  _openDoorway(c, const Rect.fromLTWH(154, -328, 52, 62));
  // Gallery floor and its balustrade.
  shadedRect(c, Rect.fromLTRB(36, -204, v.right + 2, -190), kTeak);
  final post = fill(kTeakDark);
  for (var x = 42.0; x < 134; x += 11) {
    c.drawRect(Rect.fromLTWH(x, -238, 3.5, 34), post);
  }
  shadedRect(c, const Rect.fromLTRB(36, -244, 136, -236), kTeak);
  // The main flight rising from the hall floor.
  const steps = 9;
  const rise = (118 + 196) / steps;
  for (var i = 0; i < steps; i++) {
    final y = 118 - (i + 1) * rise;
    final x = 40 + i * 11.0;
    final riser = Rect.fromLTRB(x, y, v.right + 2, y + rise);
    shadedRect(c, riser, Color.lerp(kTeakDark, kTeakDeep, 0.3)!, light: Alignment.topCenter);
    c.drawRect(Rect.fromLTRB(x - 3, y - 1, v.right + 2, y + 4), fill(lighten(kTeak, 0.08)));
    c.drawRect(Rect.fromLTRB(x - 3, y + 4, v.right + 2, y + 6), fill(const Color(0x55000000)));
  }
  // Stringer, balusters and handrail along the open side.
  final stringer = Path()
    ..moveTo(32, 118)
    ..lineTo(44, 118)
    ..lineTo(44 + steps * 11.0, -196)
    ..lineTo(32 + steps * 11.0, -196)
    ..close();
  c.drawPath(stringer, fill(kTeakDark));
  for (var i = 0; i < steps; i++) {
    final x = 44 + i * 11.0;
    final y = 118 - (i + 1) * rise;
    c.drawRect(Rect.fromLTWH(x - 1, y - 54, 3, 54), post);
  }
  c.drawLine(const Offset(38, 54), Offset(44 + steps * 11.0, -196 - 54), stroke(const Color(0xFF8A5E36), 6));
  c.drawLine(const Offset(38, 52), Offset(44 + steps * 11.0, -196 - 56), stroke(const Color(0x55FFE0B0), 1.5));
  shadedRect(c, const Rect.fromLTRB(28, 40, 46, 118), kTeak);
  shadedRect(c, const Rect.fromLTRB(25, 34, 49, 42), lighten(kTeak, 0.1));
  brass(c, const Offset(37, 29), 5);
}

void _openDoorway(Canvas c, Rect r) {
  shadedRect(c, r.inflate(5), kTeakDeep);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF07080B), Color(0xFF15120F)]));
  c.drawRect(Rect.fromLTWH(r.left, r.top, 10, r.height), fill(const Color(0x335A4A3A)));
}

void _rug(Canvas c) {
  onFloor(c, const [Offset(-62, 150), Offset(62, 150), Offset(108, 470), Offset(-108, 470)], 100, 200, (c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 100, 200), fill(const Color(0xFF6E1E1E)));
    c.drawRect(const Rect.fromLTWH(4, 4, 92, 192), stroke(const Color(0xFF1E2A44), 7));
    c.drawRect(const Rect.fromLTWH(10, 10, 80, 180), stroke(const Color(0xFFC9A877), 1.5));
    for (var y = 22.0; y < 190; y += 22) {
      c.drawCircle(Offset(50, y), 6, stroke(const Color(0xFFC9A877), 1.2));
      c.drawCircle(Offset(26, y + 11), 3, fill(const Color(0xFF1E2A44)));
      c.drawCircle(Offset(74, y + 11), 3, fill(const Color(0xFF1E2A44)));
    }
    final diamond = Path()
      ..moveTo(50, 60)
      ..lineTo(80, 100)
      ..lineTo(50, 140)
      ..lineTo(20, 100)
      ..close();
    c.drawPath(diamond, fill(const Color(0xFF8C3A2A)));
    c.drawPath(diamond, stroke(const Color(0xFFC9A877), 1.5));
  });
}

void _gardenDoor(Canvas c, double t) {
  const r = Rect.fromLTWH(-60, -40, 120, 160);
  shadedRect(c, const Rect.fromLTRB(-70, -110, 70, 120), kTeakDeep, radius: 2);
  // Fanlight: a half wheel of glass over the doors.
  c.save();
  c.clipPath(Path()..addArc(Rect.fromLTRB(_fanlight.left, _fanlight.top, _fanlight.right, _fanlight.bottom + 52), pi, pi));
  c.drawRect(_fanlight, fill(const Color(0xFF22303F)));
  rainOnGlass(c, _fanlight, t);
  for (var k = 1; k < 6; k++) {
    final a = pi + k * pi / 6;
    c.drawLine(const Offset(0, -48), Offset(cos(a) * 70, -48 + sin(a) * 70), stroke(kTeakDark, 3));
  }
  c.restore();
  c.drawRect(const Rect.fromLTRB(-62, -50, 62, -40), fill(kTeakDark));
  // Two leaves, each with a glazed upper half.
  for (final x in [-60.0, 0.0]) {
    final leaf = Rect.fromLTWH(x, r.top, 60, r.height);
    shadedRect(c, leaf, kTeak);
    final glass = Rect.fromLTWH(x + 8, -32, 44, 50);
    c.drawRect(glass.inflate(2), fill(kTeakDeep));
    c.drawRect(glass, Paint()..shader = Gradient.linear(glass.topCenter, glass.bottomCenter, const [Color(0xFF1E2A3A), Color(0xFF2E3C4E)]));
    rainOnGlass(c, glass, t + x);
    c.drawLine(glass.topCenter, glass.bottomCenter, stroke(kTeakDark, 3));
    final panel = Rect.fromLTWH(x + 9, 34, 42, 74);
    shadedRect(c, panel, darken(kTeak, 0.2), light: Alignment.bottomRight);
    c.drawRect(panel.deflate(4), stroke(darken(kTeak, 0.35), 1));
  }
  c.drawLine(const Offset(0, -40), const Offset(0, 120), stroke(const Color(0xFF1A110A), 2));
  brass(c, const Offset(-7, 30), 3.5);
  brass(c, const Offset(7, 30), 3.5);
  c.drawRect(const Rect.fromLTRB(-58, 117, 58, 120), fill(kMoon.withValues(alpha: 0.45)));
}

void _clock(Canvas c, double t) {
  const wood = Color(0xFF5A3620);
  // Base and trunk down to the floor.
  contactShadow(c, const Rect.fromLTRB(-178, -40, -128, 118), opacity: 0.55);
  shadedRect(c, const Rect.fromLTRB(-178, -46, -128, 112), wood);
  shadedRect(c, const Rect.fromLTRB(-170, -30, -136, 96), darken(wood, 0.2), light: Alignment.bottomRight);
  c.drawOval(const Rect.fromLTRB(-163, 20, -143, 50), stroke(darken(wood, 0.45), 1.5));
  shadedRect(c, const Rect.fromLTRB(-181, 108, -125, 118), darken(wood, 0.1));
  carvedEdge(c, -178, -128, -46, wood);
  shadedRect(c, const Rect.fromLTRB(-171, -150, -135, -46), wood);
  // Glass door with the swinging pendulum behind it.
  const glass = Rect.fromLTRB(-165, -140, -141, -56);
  c.drawRect(glass.inflate(2), fill(darken(wood, 0.4)));
  c.drawRect(glass, fill(const Color(0xFF140E0A)));
  final a = sin(t * 3) * 0.22;
  final bob = Offset(-153 + sin(a) * 62, -140 + cos(a) * 62);
  c.save();
  c.clipRect(glass);
  c.drawLine(const Offset(-153, -140), bob, stroke(const Color(0xFFB08A48), 1.6));
  brass(c, bob, 7);
  c.drawRect(glass, Paint()..shader = Gradient.linear(glass.topLeft, glass.bottomRight, const [Color(0x30FFFFFF), Color(0x00FFFFFF)]));
  c.restore();
  // Hood with a swan-neck pediment and the dial.
  shadedRect(c, const Rect.fromLTRB(-176, -200, -130, -150), wood);
  final ped = Path()
    ..moveTo(-176, -200)
    ..quadraticBezierTo(-166, -214, -156, -204)
    ..lineTo(-150, -204)
    ..quadraticBezierTo(-140, -214, -130, -200)
    ..close();
  c.drawPath(ped, fill(darken(wood, 0.1)));
  brass(c, const Offset(-153, -205), 3.5);
  carvedEdge(c, -176, -130, -150, wood);
  const dial = Offset(-153, -176);
  brass(c, dial, 17);
  c.drawCircle(dial, 14, Paint()..shader = Gradient.radial(dial.translate(-4, -5), 18, const [Color(0xFFF4ECD8), Color(0xFFCBBE9F)]));
  for (var k = 0; k < 12; k++) {
    final ang = k * pi / 6;
    final o = Offset(sin(ang), -cos(ang));
    c.drawLine(dial + o * 10.5, dial + o * 13, stroke(const Color(0xFF2A2018), k % 3 == 0 ? 2 : 1));
  }
  // Stopped at twenty to midnight.
  final hour = (11 + 40 / 60) / 12 * 2 * pi;
  const minute = 40 / 60 * 2 * pi;
  c.drawLine(dial, dial + Offset(sin(hour), -cos(hour)) * 7, stroke(const Color(0xFF1A140E), 2.2));
  c.drawLine(dial, dial + Offset(sin(minute), -cos(minute)) * 11, stroke(const Color(0xFF1A140E), 1.5));
  c.drawCircle(dial, 1.6, fill(kBrass));
}

void _estatePhoto(Canvas c, Rect r) {
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFD9C7A0), Color(0xFFA48E66)]));
  // Rows of rubber trees running to the hills.
  for (var row = 0; row < 4; row++) {
    final y = r.top + 22 + row * 8.0;
    final s = 0.5 + row * 0.25;
    for (var x = r.left + 2 + row * 2; x < r.right; x += 6 + row * 2) {
      c.drawLine(Offset(x, y), Offset(x, y - 6 * s), stroke(const Color(0xFF5E4A30), 1));
      c.drawCircle(Offset(x, y - 7 * s), 2.4 * s, fill(const Color(0xFF6E5A3C)));
    }
  }
  // The banyan by the house, already huge.
  c.drawOval(Rect.fromLTWH(r.right - 30, r.top + 4, 28, 20), fill(const Color(0xFF4A3A26)));
  c.drawRect(Rect.fromLTWH(r.right - 19, r.top + 18, 6, 14), fill(const Color(0xFF3E2E1C)));
  c.drawRect(Rect.fromLTWH(r.left + 6, r.top + 14, 16, 10), fill(const Color(0xFFEAE0C8)));
  c.drawRect(r, fill(const Color(0x22704A20)));
}

void _umbrellaStand(Canvas c) {
  const body = Rect.fromLTRB(-123, 168, -91, 210);
  contactShadow(c, body, opacity: 0.55);
  // Furled umbrellas and their crook handles.
  final cloth = [const Color(0xFF1E1E26), const Color(0xFF3A2A1E), const Color(0xFF26303A), const Color(0xFF2A1E22), const Color(0xFF1E2A22)];
  for (var i = 0; i < 5; i++) {
    final x = -118 + i * 6.0;
    final top = i.isEven ? 158.0 : 162.0;
    c.drawLine(Offset(x, top), Offset(x + (i - 2) * 1.5, 170), stroke(cloth[i], 4.5));
    final hook = Path()
      ..moveTo(x, top)
      ..quadraticBezierTo(x, top - 7, x + 4, top - 7)
      ..quadraticBezierTo(x + 7, top - 7, x + 7, top - 3);
    c.drawPath(hook, stroke(i == 2 ? kBrass : const Color(0xFF5A3A22), 2));
  }
  // Blue-and-white porcelain stand.
  c.drawRect(
    body,
    Paint()
      ..shader = Gradient.linear(body.centerLeft, body.centerRight, const [Color(0xFF8E98A6), Color(0xFFE8ECF0), Color(0xFFB8C0CC), Color(0xFF6A7482)], const [0, 0.3, 0.65, 1]),
  );
  for (final y in [174.0, 202.0]) {
    c.drawLine(Offset(body.left, y), Offset(body.right, y), stroke(const Color(0xFF2A4A8A), 2.5));
  }
  for (var k = 0; k < 3; k++) {
    c.drawCircle(Offset(body.left + 7 + k * 9.0, 188), 3, stroke(const Color(0xFF2A4A8A), 1.3));
  }
  c.drawOval(const Rect.fromLTRB(-123, 164, -91, 172), fill(const Color(0xFFD0D6DE)));
  c.drawOval(const Rect.fromLTRB(-120, 166, -94, 171), fill(const Color(0xFF20242A)));
}
