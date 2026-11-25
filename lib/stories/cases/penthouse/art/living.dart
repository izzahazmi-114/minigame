import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The penthouse living room after the party: a wall of glass over the
/// city, a velvet sofa with the guests, the party table and cake, the bar
/// under its pendant lamps, Ryan on his phone, and Faiz's tablet by the
/// study door.

const double _floorY = -40;
const Offset _pendantA = Offset(122, -8), _pendantB = Offset(184, -8);
const Offset _arcShade = Offset(-112, 22);

void paintLiving(Canvas c, Rect v, double t) {
  c.drawRect(v, fill(const Color(0xFF14161F)));
  _glassWall(c, v, t);
  stoneFloor(c, v, _floorY, const Color(0xFF3A3842));
  _cityOnFloor(c, v);
  _ceiling(c, v);
  _partition(c, v);
  roomLight(c, v, const Offset(0, 80), 560, strength: 0.5);
  _rug(c);
  floorReflection(c, const Rect.fromLTRB(88, 20, 212, 150), 150, _bar);
  _bar(c);
  _pendants(c);
  _arcLamp(c);
  _guestBehind(c);
  floorReflection(c, const Rect.fromLTRB(-196, 96, -4, 190), 190, _sofa);
  _sofa(c);
  _guests(c);
  floorReflection(c, const Rect.fromLTRB(-62, 150, 62, 250), 250, _table, depth: 50);
  _table(c);
  floorReflection(c, const Rect.fromLTRB(28, 130, 84, 270), 270, _ryan, depth: 60);
  _ryan(c);
  _console(c);
  // Warm pools over the cool city light.
  lampGlow(c, _pendantA.translate(0, 40), 120, kWarm);
  lampGlow(c, _pendantB.translate(0, 40), 120, kWarm);
  lampGlow(c, _arcShade.translate(0, 60), 150, kWarm);
  lampGlow(c, const Offset(0, 196), 70, const Color(0xFFFFB36B));
  finish(c, v, strength: 0.45);
}

void _glassWall(Canvas c, Rect v, double t) {
  final glass = Rect.fromLTRB(v.left, -356, v.right, _floorY);
  skyline(c, glass, t, base: -20, scale: 0.65);
  glassSheen(c, glass);
  // The room's lamps, caught faintly in the glass.
  for (final p in [const Offset(-118, -150), const Offset(-60, -170), const Offset(-10, -165)]) {
    c.drawCircle(p, 26, Paint()..shader = Gradient.radial(p, 26, const [Color(0x33FFC27A), Color(0x00FFC27A)]));
    c.drawCircle(p, 3, fill(const Color(0x66FFE2B0)));
  }
  for (var x = -300.0; x <= 300; x += 100) {
    if (x < v.left - 10 || x > v.right + 10 || x == 200) continue;
    mullion(c, Rect.fromLTWH(x - 3, glass.top, 6, glass.height));
  }
  // The sliding door to the balcony.
  const door = Rect.fromLTRB(148, -200, 212, _floorY);
  c.drawRect(door, fill(const Color(0x22D0E4FF)));
  for (final x in [148.0, 206.0]) {
    mullion(c, Rect.fromLTWH(x, door.top, 6, door.height));
  }
  mullion(c, const Rect.fromLTWH(148, -206, 64, 6));
  shadedRect(c, const Rect.fromLTWH(157, -132, 4, 40), const Color(0xFFB8C2D0), radius: 2);
  // The sill where the glass meets the floor.
  shadedRect(c, Rect.fromLTRB(v.left, _floorY - 5, v.right, _floorY + 2), const Color(0xFF2A2E3A));
}

void _cityOnFloor(Canvas c, Rect v) {
  // The glass wall's glow, smeared down the polished floor.
  for (var x = -250.0; x < 260; x += 100) {
    final r = Rect.fromLTWH(x + 8, _floorY + 2, 84, 150);
    c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0x2A6F8FD0), Color(0x006F8FD0)]));
    for (var i = 0; i < 4; i++) {
      final sx = r.left + 10 + hash(x.toInt() + i) * 64;
      c.drawLine(Offset(sx, r.top + 4), Offset(sx, r.top + 30 + hash(i + 50) * 50), stroke(const Color(0x22FFD58A), 2));
    }
  }
}

void _ceiling(Canvas c, Rect v) {
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -356);
  if (ceil.height > 0) {
    c.drawRect(ceil, Paint()..shader = Gradient.linear(ceil.topCenter, ceil.bottomCenter, const [Color(0xFF0C0D12), Color(0xFF22242E)]));
  }
  // A cove of warm LED along the edge, and the curtain track.
  c.drawRect(Rect.fromLTRB(v.left, -362, v.right, -356), fill(const Color(0xFF0E0F14)));
  c.drawRect(Rect.fromLTRB(v.left, -358, v.right, -356), fill(const Color(0xAAFFD9A0)));
  c.drawRect(Rect.fromLTRB(v.left, -356, v.right, -330), Paint()..shader = Gradient.linear(const Offset(0, -356), const Offset(0, -330), const [Color(0x33FFC27A), Color(0x00FFC27A)]));
}

void _partition(Canvas c, Rect v) {
  // A short wall nearer to us, with the study door in it.
  final wall = Rect.fromLTRB(v.left, v.top, -150, 84);
  wallpaper(c, wall, const Color(0xFF4A4650), WallPattern.plaster, cacheKey: 'pf_living_wall');
  c.drawRect(Rect.fromLTRB(-150, v.top, -144, 84), Paint()..shader = Gradient.linear(const Offset(-150, 0), const Offset(-144, 0), const [Color(0xFF2A2830), Color(0xFF16151A)]));
  shadedRect(c, Rect.fromLTRB(v.left, 76, -144, 86), const Color(0xFF1E1C22));
  const door = Rect.fromLTRB(-206, -160, -160, 76);
  shadedRect(c, door.inflate(4), const Color(0xFF2A2420));
  shadedRect(c, door, const Color(0xFF4A3426), light: Alignment.centerRight);
  for (var x = door.left + 6; x < door.right - 2; x += 6) {
    c.drawLine(Offset(x, door.top + 2), Offset(x, door.bottom - 2), stroke(const Color(0x22000000), 1));
  }
  shadedRect(c, const Rect.fromLTWH(-168, -48, 4, 34), const Color(0xFFB8BEC8), radius: 2);
  c.drawRect(const Rect.fromLTRB(-204, 74, -162, 76), fill(const Color(0xAAFFC27A)));
  // A wall sconce washing light up the plaster.
  lampGlow(c, const Offset(-178, -196), 46, kWarm);
  shadedRect(c, const Rect.fromLTWH(-186, -204, 16, 14), const Color(0xFF8A7A60), radius: 2);
}

void _rug(Canvas c) {
  final rug = Path()
    ..moveTo(-170, 176)
    ..lineTo(110, 176)
    ..lineTo(140, 292)
    ..lineTo(-206, 292)
    ..close();
  c.drawPath(rug, Paint()..shader = Gradient.linear(const Offset(0, 176), const Offset(0, 292), const [Color(0xFF5A5652), Color(0xFF6E6862)]));
  c.drawPath(rug, stroke(const Color(0x55201C18), 2));
  final inner = Path()
    ..moveTo(-156, 184)
    ..lineTo(98, 184)
    ..lineTo(124, 282)
    ..lineTo(-188, 282)
    ..close();
  c.drawPath(inner, stroke(const Color(0x30D8CEC0), 1.5));
  // The runner out to the lift lobby.
  final runner = Path()
    ..moveTo(-46, 304)
    ..lineTo(46, 304)
    ..lineTo(56, 380)
    ..lineTo(-56, 380)
    ..close();
  c.drawPath(runner, Paint()..shader = Gradient.linear(const Offset(0, 304), const Offset(0, 380), const [Color(0xFF3A2E2A), Color(0xFF4A3A32)]));
  c.drawPath(runner, stroke(const Color(0x40C8B8A0), 1.5));
}

void _bar(Canvas c) {
  contactShadow(c, const Rect.fromLTRB(88, 130, 212, 152), opacity: 0.6);
  // Fluted walnut front, a warm LED under the top, a marble slab.
  const front = Rect.fromLTRB(92, 72, 210, 150);
  shadedRect(c, front, const Color(0xFF4A3020), light: Alignment.topCenter);
  for (var x = front.left + 5; x < front.right - 2; x += 7) {
    c.drawLine(Offset(x, front.top + 6), Offset(x, front.bottom - 3), stroke(const Color(0x40000000), 2));
    c.drawLine(Offset(x + 2, front.top + 6), Offset(x + 2, front.bottom - 3), stroke(const Color(0x1AFFE0B0), 1));
  }
  c.drawRect(Rect.fromLTRB(front.left, front.top, front.right, front.top + 14), Paint()..shader = Gradient.linear(Offset(0, front.top), Offset(0, front.top + 14), const [Color(0x88FFC27A), Color(0x00FFC27A)]));
  shadedRect(c, const Rect.fromLTRB(88, 62, 214, 72), const Color(0xFFE4E0DA), radius: 1);
  c.drawLine(const Offset(100, 65), const Offset(130, 68), stroke(const Color(0x33707070), 1));
  c.drawLine(const Offset(160, 64), const Offset(200, 69), stroke(const Color(0x33707070), 1));
  // Five bottles, green through to rose.
  for (var i = 0; i < 5; i++) {
    final col = Color.lerp(const Color(0xFF2E6A48), const Color(0xFF9A3A62), i / 4)!;
    final x = 98 + i * 13.0;
    final h = 28 + (i.isEven ? 4 : 0) + i * 1.0;
    final body = Rect.fromLTWH(x, 62 - h, 10, h * 0.66);
    shadedRect(c, body, col, light: Alignment.centerLeft, radius: 2);
    c.drawRect(Rect.fromLTWH(x + 3, body.top - h * 0.34, 4, h * 0.34), fill(darken(col, 0.2)));
    c.drawRect(Rect.fromLTWH(x + 2.5, body.top - h * 0.34 - 3, 5, 3), fill(const Color(0xFFC8B070)));
    c.drawRect(Rect.fromLTWH(x + 1, body.top + h * 0.2, 8, 7), fill(const Color(0xFFEDE6D0)));
    c.drawLine(Offset(x + 2, body.top + 2), Offset(x + 2, body.bottom - 2), stroke(const Color(0x66FFFFFF), 1));
  }
  // The ice bucket, sweating, with melted ice.
  const bucket = Rect.fromLTWH(164, 40, 24, 22);
  shadedRect(c, bucket, const Color(0xFFA8B0BA), light: Alignment.centerLeft, radius: 3);
  c.drawOval(Rect.fromLTWH(bucket.left, bucket.top - 3, bucket.width, 6), fill(const Color(0xFF5A6A7A)));
  c.drawOval(Rect.fromLTWH(bucket.left + 3, bucket.top - 2, bucket.width - 6, 4), fill(const Color(0xFF8FB4D0)));
  for (var i = 0; i < 5; i++) {
    c.drawCircle(Offset(bucket.left + 3 + i * 4.5, bucket.top + 6 + hash(i + 60) * 12), 0.9, fill(const Color(0xAAFFFFFF)));
  }
  // A row of clean glasses.
  for (var i = 0; i < 3; i++) {
    final x = 194 + i * 7.0;
    c.drawRect(Rect.fromLTWH(x, 50, 5, 12), fill(const Color(0x55D8E8FF)));
    c.drawLine(Offset(x + 1, 51), Offset(x + 1, 60), stroke(const Color(0xAAFFFFFF), 1));
  }
}

void _pendants(Canvas c) {
  for (final p in [_pendantA, _pendantB]) {
    c.drawLine(Offset(p.dx, -400), Offset(p.dx, p.dy - 10), stroke(const Color(0xFF0E0E10), 1));
    final shade = Path()
      ..moveTo(p.dx - 4, p.dy - 12)
      ..lineTo(p.dx + 4, p.dy - 12)
      ..quadraticBezierTo(p.dx + 16, p.dy - 6, p.dx + 16, p.dy + 2)
      ..lineTo(p.dx - 16, p.dy + 2)
      ..quadraticBezierTo(p.dx - 16, p.dy - 6, p.dx - 4, p.dy - 12)
      ..close();
    c.drawPath(shade, Paint()..shader = Gradient.linear(Offset(p.dx - 16, 0), Offset(p.dx + 16, 0), const [Color(0xFFE8C987), Color(0xFFA07A38), Color(0xFF5A4218)], const [0, 0.5, 1]));
    c.drawOval(Rect.fromCenter(center: p.translate(0, 2), width: 30, height: 5), fill(const Color(0xFFFFF0C8)));
  }
}

void _arcLamp(Canvas c) {
  // An arc floor lamp leaning over the sofa from behind.
  const base = Offset(-196, 118);
  c.drawOval(Rect.fromCenter(center: base, width: 22, height: 6), fill(const Color(0xFF2A2A2E)));
  c.drawPath(
    Path()
      ..moveTo(base.dx, base.dy - 2)
      ..quadraticBezierTo(base.dx - 6, -60, _arcShade.dx, _arcShade.dy - 14),
    stroke(const Color(0xFFB8BEC8), 2.5),
  );
  final dome = Rect.fromCenter(center: _arcShade, width: 34, height: 26);
  c.drawArc(dome, pi, pi, true, Paint()..shader = Gradient.linear(dome.centerLeft, dome.centerRight, const [Color(0xFFD8DCE2), Color(0xFF6E7480)]));
  c.drawOval(Rect.fromCenter(center: _arcShade, width: 30, height: 5), fill(const Color(0xFFFFF0C8)));
}

void _sofa(Canvas c) {
  const velvet = Color(0xFF3D4A6A);
  contactShadow(c, const Rect.fromLTRB(-194, 176, -6, 192), opacity: 0.6);
  shadedRect(c, const Rect.fromLTRB(-188, 112, -12, 156), velvet, light: Alignment.topCenter, radius: 10);
  for (final x in [-130.0, -70.0]) {
    c.drawLine(Offset(x, 118), Offset(x, 152), stroke(darken(velvet, 0.3), 2));
  }
  shadedRect(c, const Rect.fromLTRB(-188, 148, -12, 176), lighten(velvet, 0.06), light: Alignment.topCenter, radius: 6);
  for (final x in [-130.0, -70.0]) {
    c.drawLine(Offset(x, 150), Offset(x, 174), stroke(darken(velvet, 0.25), 1.5));
  }
  shadedRect(c, const Rect.fromLTRB(-194, 132, -176, 182), darken(velvet, 0.08), radius: 8);
  shadedRect(c, const Rect.fromLTRB(-24, 132, -6, 182), darken(velvet, 0.12), radius: 8);
  for (final x in [-186.0, -16.0]) {
    c.drawRect(Rect.fromLTWH(x, 182, 4, 8), fill(const Color(0xFFB08A48)));
  }
}

/// One of the five stands behind the sofa.
void _guestBehind(Canvas c) {
  standing(c, const Rect.fromLTRB(-112, 34, -84, 160), suit: const Color(0xFF6A2A3A), shirt: const Color(0xFF6A2A3A), hair: const Color(0xFF2A1A14));
}

void _guests(Canvas c) {
  // Three sit; one perches on the arm.
  seated(c, const Offset(-158, 120), 1.15, top: const Color(0xFFD8D2C6), skin: const Color(0xFFD2A888), longHair: true);
  seated(c, const Offset(-102, 118), 1.2, top: const Color(0xFF26303E), skin: const Color(0xFFA87A58));
  seated(c, const Offset(-50, 121), 1.1, top: const Color(0xFF8A2433), skin: const Color(0xFFDDB494), hair: const Color(0xFF3A2418), longHair: true);
  seated(c, const Offset(-16, 110), 0.95, top: const Color(0xFF2E5A4A), skin: const Color(0xFF9A6A4A));
  // Knees and laps on the seat.
  for (final (x, col) in [(-158.0, const Color(0xFF2A2A30)), (-102.0, const Color(0xFF1E2430)), (-50.0, const Color(0xFF8A2433))]) {
    shadedRect(c, Rect.fromCenter(center: Offset(x, 168), width: 34, height: 14), col, radius: 6);
  }
}

void _table(Canvas c) {
  contactShadow(c, const Rect.fromLTRB(-62, 236, 62, 252), opacity: 0.55);
  // A low glass table on a brushed-steel frame.
  for (final x in [-54.0, 50.0]) {
    shadedRect(c, Rect.fromLTWH(x, 210, 4, 40), const Color(0xFFA8B0BA), light: Alignment.centerLeft);
  }
  final top = Path()
    ..moveTo(-52, 198)
    ..lineTo(52, 198)
    ..lineTo(60, 212)
    ..lineTo(-60, 212)
    ..close();
  c.drawPath(top, fill(const Color(0x66A8C8E0)));
  c.drawLine(const Offset(-60, 212), const Offset(60, 212), stroke(const Color(0xFFCFE0F0), 2));
  c.drawLine(const Offset(-48, 200), const Offset(-12, 200), stroke(const Color(0x88FFFFFF), 1));
  // The cake: PayLah green, the white logo, one slice gone.
  const cake = Rect.fromLTWH(-40, 184, 40, 20);
  shadedRect(c, cake, const Color(0xFF2ECC71), light: Alignment.centerLeft, radius: 4);
  c.drawOval(const Rect.fromLTWH(-40, 180, 40, 9), fill(const Color(0xFF5BE08F)));
  c.drawPath(
    Path()
      ..moveTo(-20, 184.5)
      ..lineTo(-2, 182)
      ..lineTo(0, 186)
      ..close(),
    fill(const Color(0xFFF2E2C4)),
  );
  c.drawRect(const Rect.fromLTWH(-6, 186, 6, 18), fill(const Color(0xFFF2E2C4)));
  c.drawRect(const Rect.fromLTWH(-6, 193, 6, 2), fill(const Color(0xFF8A4A2A)));
  c.drawCircle(const Offset(-24, 194), 5, stroke(const Color(0xFFFFFFFF), 2));
  c.drawLine(const Offset(-29, 191), const Offset(-29, 201), stroke(const Color(0xFFFFFFFF), 2));
  // Champagne going flat, two flutes, the speech cards.
  shadedRect(c, const Rect.fromLTWH(12, 170, 9, 30), const Color(0xFF1E3A26), light: Alignment.centerLeft, radius: 3);
  c.drawRect(const Rect.fromLTWH(14, 160, 5, 12), fill(const Color(0xFFD8B860)));
  c.drawRect(const Rect.fromLTWH(12, 182, 9, 8), fill(const Color(0xFFEDE0B8)));
  for (final x in [27.0, 35.0]) {
    c.drawPath(
      Path()
        ..moveTo(x, 180)
        ..lineTo(x + 5, 180)
        ..lineTo(x + 4, 192)
        ..lineTo(x + 1, 192)
        ..close(),
      fill(const Color(0x88F2E2A8)),
    );
    c.drawLine(Offset(x + 2.5, 192), Offset(x + 2.5, 200), stroke(const Color(0xAADDE8F0), 1));
  }
  for (var i = 0; i < 3; i++) {
    c.save();
    c.translate(48, 202);
    c.rotate(-0.2 + i * 0.18);
    c.drawRect(const Rect.fromLTWH(-8, -5, 16, 10), fill(const Color(0xFFF4EFE4)));
    c.drawLine(const Offset(-5, -1), const Offset(5, -1), stroke(const Color(0xFF8A8A90), 1));
    c.restore();
  }
}

void _ryan(Canvas c) {
  // Ryan Lee: navy suit, phone to his ear, his left cuff hanging open.
  const r = Rect.fromLTRB(36, 140, 74, 270);
  standing(c, r, suit: const Color(0xFF2F3A55), skin: const Color(0xFFD9B898));
  // His right arm raised, the phone at his ear.
  c.drawPath(
    Path()
      ..moveTo(40, 172)
      ..quadraticBezierTo(30, 190, 38, 204)
      ..lineTo(44, 200)
      ..quadraticBezierTo(42, 186, 48, 160)
      ..close(),
    fill(const Color(0xFF3A4766)),
  );
  c.drawCircle(const Offset(43, 160), 3.6, fill(const Color(0xFFD9B898)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(43, 146, 5, 12), const Radius.circular(1.5)), fill(const Color(0xFF111216)));
  c.drawRect(const Rect.fromLTWH(44, 148, 3, 7), fill(const Color(0xFF3B6BD6)));
  // His left arm hangs; the white cuff flaps open with no link.
  shadedRect(c, const Rect.fromLTWH(68, 170, 8, 46), const Color(0xFF2A3450), light: Alignment.centerLeft, radius: 3);
  c.drawPath(
    Path()
      ..moveTo(67, 214)
      ..lineTo(77, 214)
      ..lineTo(80, 224)
      ..lineTo(73, 221)
      ..lineTo(66, 224)
      ..close(),
    fill(const Color(0xFFF2EFE8)),
  );
  c.drawLine(const Offset(72, 215), const Offset(72, 222), stroke(const Color(0x55000000), 1));
  c.drawCircle(const Offset(72, 228), 3.4, fill(const Color(0xFFD9B898)));
}

void _console(Canvas c) {
  // A slim console by the study door, with Faiz's tablet propped on it.
  contactShadow(c, const Rect.fromLTRB(-208, 288, -128, 300), opacity: 0.5);
  for (final x in [-204.0, -134.0]) {
    shadedRect(c, Rect.fromLTWH(x, 270, 3, 28), const Color(0xFF1A1A1E));
  }
  shadedRect(c, const Rect.fromLTRB(-208, 264, -128, 272), const Color(0xFF2C2A30));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-196, 236, -144, 266), const Radius.circular(4)), fill(const Color(0xFF0E0F12)));
  const screen = Rect.fromLTRB(-192, 240, -148, 262);
  glowScreen(c, screen, const Color(0xFF1E3A78), spill: 1.4);
  c.drawRect(const Rect.fromLTRB(-192, 240, -148, 244), fill(const Color(0xFF3B6BD6)));
  for (var i = 0; i < 4; i++) {
    final y = 247.0 + i * 4;
    c.drawCircle(Offset(-188, y), 1.3, fill(i == 1 ? const Color(0xFFE5484D) : const Color(0xFF3DDC84)));
    c.drawLine(Offset(-184, y), Offset(-160 + hash(i + 70) * 8, y), stroke(const Color(0xAADDE6F5), 1));
  }
  c.drawLine(const Offset(-190, 241), const Offset(-178, 241), stroke(const Color(0x44FFFFFF), 1));
}
