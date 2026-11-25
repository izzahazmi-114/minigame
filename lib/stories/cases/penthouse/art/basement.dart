import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Basement B2: a low concrete car park under cold tubes. Kamal's black
/// car idles with its lights on, the staff lockers stand against the back
/// wall, and Dr. Wong works off the bonnet of a patrol car.

const double _floorY = 40;

void paintBasement(Canvas c, Rect v, double t) {
  wallpaper(c, Rect.fromLTRB(v.left, -220, v.right, _floorY), const Color(0xFF55585C), WallPattern.plaster, cacheKey: 'pf_basement_wall');
  _ceiling(c, v, t);
  stoneFloor(c, v, _floorY, const Color(0xFF45484C), tile: 170, depth: 260);
  _markings(c, v);
  roomLight(c, v, const Offset(0, -120), 520, tint: kFluoro, strength: 0.55);
  _wall(c);
  _pillar(c, -20);
  _lockers(c);
  _kamal(c, t);
  _patrolCar(c, t);
  // Cold light over everything.
  c.drawRect(v, fill(const Color(0x109ADCFF)));
  finish(c, v, strength: 0.55);
}

void _ceiling(Canvas c, Rect v, double t) {
  final slab = Rect.fromLTRB(v.left, v.top, v.right, -220);
  c.drawRect(slab, Paint()..shader = Gradient.linear(Offset(0, slab.top), const Offset(0, -220), const [Color(0xFF2A2C30), Color(0xFF4A4C50)]));
  // A concrete beam and a run of pipes.
  shadedRect(c, Rect.fromLTRB(v.left, -236, v.right, -214), const Color(0xFF5A5C60), light: Alignment.topCenter);
  for (final (y, col) in [(-262.0, const Color(0xFFB83A2A)), (-276.0, const Color(0xFF8A9098))]) {
    shadedRect(c, Rect.fromLTRB(v.left, y, v.right, y + 8), col, light: Alignment.topCenter, radius: 4);
  }
  for (final x in [-130.0, 130.0]) {
    final flick = x < 0 && (t % 3.7) < 0.18 ? 0.25 : 1.0;
    fluorescent(c, Rect.fromCenter(center: Offset(x, -244), width: 110, height: 7), flicker: flick);
    final cone = Path()
      ..moveTo(x - 50, -240)
      ..lineTo(x + 50, -240)
      ..lineTo(x + 110, 120)
      ..lineTo(x - 110, 120)
      ..close();
    windowLight(c, cone, kFluoro.withValues(alpha: 0.6 * flick));
  }
}

void _markings(Canvas c, Rect v) {
  // Painted bay lines and the arrow to the lifts.
  final white = fill(const Color(0xAAE8E8E0));
  for (final (x0, x1) in [(-208.0, -300.0), (40.0, 52.0), (196.0, 300.0)]) {
    c.drawPath(
      Path()
        ..moveTo(x0, _floorY + 4)
        ..lineTo(x0 + 6, _floorY + 4)
        ..lineTo(x1 + 12, v.bottom)
        ..lineTo(x1, v.bottom)
        ..close(),
      white,
    );
  }
  c.drawPath(
    Path()
      ..moveTo(-14, 330)
      ..lineTo(14, 330)
      ..lineTo(14, 300)
      ..lineTo(28, 300)
      ..lineTo(0, 272)
      ..lineTo(-28, 300)
      ..lineTo(-14, 300)
      ..close(),
    fill(const Color(0x88E8E8E0)),
  );
  // Oil stains and the fluorescent tubes caught in the epoxy.
  c.drawOval(const Rect.fromLTWH(-150, 214, 80, 18), fill(const Color(0x30000000)));
  for (final x in [-130.0, 130.0]) {
    c.drawRect(Rect.fromCenter(center: Offset(x, 92), width: 70, height: 3), fill(const Color(0x40DDF0FF)));
    c.drawRect(Rect.fromCenter(center: Offset(x, 92), width: 120, height: 16), Paint()..shader = Gradient.radial(Offset(x, 92), 60, const [Color(0x22DDF0FF), Color(0x00DDF0FF)]));
  }
}

void _wall(Canvas c) {
  // A green band and the level painted large: B2.
  c.drawRect(const Rect.fromLTRB(-400, -60, 400, -40), fill(const Color(0xFF2E6A4A)));
  final ink = stroke(const Color(0xCCE8E8E0), 6)..strokeCap = StrokeCap.butt;
  c.drawPath(
    Path()
      ..moveTo(-147, -150)
      ..lineTo(-147, -100)
      ..moveTo(-150, -147)
      ..lineTo(-138, -147)
      ..arcToPoint(const Offset(-138, -126), radius: const Radius.circular(10.5))
      ..lineTo(-147, -126)
      ..moveTo(-138, -126)
      ..arcToPoint(const Offset(-138, -103), radius: const Radius.circular(11.5))
      ..lineTo(-150, -103),
    ink,
  );
  segments(c, '2', const Rect.fromLTRB(-118, -150, -96, -100), const Color(0xCCE8E8E0));
  c.drawRect(const Rect.fromLTRB(-400, 30, 400, 40), fill(const Color(0xFF2A2C30)));
}

void _pillar(Canvas c, double x) {
  final r = Rect.fromLTRB(x - 18, -214, x + 18, _floorY + 4);
  shadedRect(c, r, const Color(0xFF7A7C80), light: Alignment.centerLeft);
  // Hazard stripes at the foot.
  c.save();
  c.clipRect(Rect.fromLTRB(r.left, _floorY - 40, r.right, r.bottom));
  c.drawRect(r, fill(const Color(0xFFF2C94C)));
  for (var y = _floorY - 60; y < r.bottom; y += 14) {
    c.drawPath(
      Path()
        ..moveTo(r.left, y)
        ..lineTo(r.right, y - 12)
        ..lineTo(r.right, y - 5)
        ..lineTo(r.left, y + 7)
        ..close(),
      fill(const Color(0xFF1A1A1A)),
    );
  }
  c.restore();
}

void _lockers(Canvas c) {
  contactShadow(c, const Rect.fromLTRB(56, 30, 208, 42), opacity: 0.5);
  shadedRect(c, const Rect.fromLTRB(56, 20, 208, 40), const Color(0xFF2A2C30));
  for (var i = 0; i < 4; i++) {
    final r = Rect.fromLTWH(60 + i * 36.0, -160, 34, 180);
    shadedRect(c, r, const Color(0xFF4A5868), light: Alignment.topLeft, radius: 1);
    for (var k = 0; k < 4; k++) {
      c.drawLine(Offset(r.left + 8, r.top + 10 + k * 4.0), Offset(r.right - 8, r.top + 10 + k * 4.0), stroke(const Color(0xFF1E262E), 1.5)..strokeCap = StrokeCap.butt);
    }
    c.drawRect(Rect.fromLTWH(r.left + 6, r.top + 32, 22, 9), fill(const Color(0xFFE8E6DE)));
    typeLines(c, Rect.fromLTWH(r.left + 8, r.top + 35, 18, 4), color: const Color(0xFF3A3A42), step: 4, seed: i * 3, weight: 1.4);
    shadedRect(c, Rect.fromLTWH(r.right - 8, r.top + 78, 4, 22), const Color(0xFFB0B8C0), radius: 1);
  }
  // Locker 4: "F. ISMAIL", with a four-wheel combination lock.
  final lock = RRect.fromRectAndRadius(const Rect.fromLTWH(64, -86, 18, 24), const Radius.circular(3));
  c.drawArc(const Rect.fromLTWH(66, -96, 14, 18), pi, pi, false, stroke(const Color(0xFFC8CED6), 2.5));
  c.drawRRect(lock, Paint()..shader = Gradient.linear(const Offset(64, -86), const Offset(82, -62), const [Color(0xFFD8B860), Color(0xFF8A6A28)]));
  for (var k = 0; k < 4; k++) {
    c.drawRect(Rect.fromLTWH(66 + k * 3.6, -78, 3, 9), fill(const Color(0xFF1A1A1E)));
    c.drawLine(Offset(67.5 + k * 3.6, -75), Offset(67.5 + k * 3.6, -72), stroke(const Color(0xFFE8E8E0), 0.8));
  }
}

void _kamal(Canvas c, double t) {
  // Kamal's black sedan, side on, engine running, his face lit by his phone.
  const body = Color(0xFF101318);
  // Drawn facing right, then turned to face left, away from the patrol car.
  c.save();
  c.translate(-160, 0);
  c.scale(-1, 1);
  contactShadow(c, const Rect.fromLTRB(-196, 194, 36, 212), opacity: 0.8);
  // Headlights throwing light across the floor.
  final beam = Path()
    ..moveTo(26, 170)
    ..lineTo(32, 160)
    ..lineTo(220, 150)
    ..lineTo(220, 220)
    ..close();
  windowLight(c, beam, const Color(0xFFFFF4D8));
  final shell = Path()
    ..moveTo(-188, 192)
    ..lineTo(-190, 158)
    ..quadraticBezierTo(-186, 144, -160, 140)
    ..lineTo(-134, 138)
    ..quadraticBezierTo(-112, 100, -84, 98)
    ..lineTo(-36, 98)
    ..quadraticBezierTo(-14, 102, 0, 136)
    ..lineTo(18, 142)
    ..quadraticBezierTo(30, 148, 30, 166)
    ..lineTo(28, 192)
    ..close();
  final b = shell.getBounds();
  c.drawPath(shell, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xFF3A4048), body, Color(0xFF05070A)], const [0, 0.4, 1]));
  // Tinted windows with the fluorescent tubes sliding across them.
  final glass = Path()
    ..moveTo(-126, 138)
    ..quadraticBezierTo(-108, 106, -84, 104)
    ..lineTo(-38, 104)
    ..quadraticBezierTo(-20, 108, -8, 136)
    ..close();
  c.drawPath(glass, fill(const Color(0xFF1A222C)));
  c.save();
  c.clipPath(glass);
  // Kamal at the wheel, his face blue in the phone's light.
  c.drawCircle(const Offset(-50, 120), 9, fill(const Color(0xFF0A0C10)));
  c.drawOval(const Rect.fromLTWH(-48, 113, 10, 14), fill(const Color(0xFF7A9AC8)));
  c.drawRect(const Rect.fromLTWH(-62, 126, 26, 14), fill(const Color(0xFF0A0C10)));
  glowScreen(c, const Rect.fromLTWH(-38, 122, 5, 8), const Color(0xFFBFD8FF), radius: 1, spill: 2.5);
  c.drawLine(const Offset(-110, 104), const Offset(-120, 138), stroke(const Color(0x30DDF0FF), 6));
  c.drawLine(const Offset(-30, 104), const Offset(-40, 138), stroke(const Color(0x22DDF0FF), 4));
  c.restore();
  c.drawLine(const Offset(-72, 104), const Offset(-72, 138), stroke(body, 3));
  // Body line, door seams, handles, mirror.
  c.drawLine(const Offset(-186, 160), const Offset(28, 160), stroke(const Color(0x55B8C2D0), 1));
  c.drawLine(const Offset(-72, 140), const Offset(-70, 190), stroke(const Color(0x88000000), 1));
  c.drawLine(const Offset(-2, 140), const Offset(-2, 186), stroke(const Color(0x88000000), 1));
  for (final x in [-100.0, -30.0]) {
    shadedRect(c, Rect.fromLTWH(x, 150, 14, 3), const Color(0xFF8A9098), radius: 1);
  }
  c.drawPath(
    Path()
      ..moveTo(-8, 132)
      ..lineTo(4, 128)
      ..lineTo(6, 136)
      ..lineTo(-6, 138)
      ..close(),
    fill(const Color(0xFF1A1E24)),
  );
  // Wheels.
  for (final x in [-148.0, -6.0]) {
    c.drawCircle(Offset(x, 190), 21, fill(const Color(0xFF060708)));
    c.drawCircle(Offset(x, 190), 19, fill(const Color(0xFF14161A)));
    c.drawCircle(Offset(x, 190), 12, Paint()..shader = Gradient.radial(Offset(x - 3, 187), 13, const [Color(0xFFC8CED6), Color(0xFF5A6068)]));
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * pi / 5;
      c.drawLine(Offset(x, 190), Offset(x + cos(a) * 11, 190 + sin(a) * 11), stroke(const Color(0xFF2A2E34), 2));
    }
    c.drawCircle(Offset(x, 190), 3, fill(const Color(0xFF8A9098)));
  }
  // Headlight, tail light, and exhaust curling from the back.
  c.drawPath(
    Path()
      ..moveTo(18, 150)
      ..lineTo(30, 154)
      ..lineTo(30, 164)
      ..lineTo(20, 162)
      ..close(),
    fill(const Color(0xFFFFF6E0)),
  );
  lampGlow(c, const Offset(28, 158), 30, const Color(0xFFFFF4D8));
  c.drawRect(const Rect.fromLTWH(-191, 150, 6, 12), fill(const Color(0xFFE02A2A)));
  lampGlow(c, const Offset(-190, 156), 22, const Color(0xFFFF2A2A));
  for (var k = 0; k < 3; k++) {
    final p = ((t * 0.6) + k / 3) % 1;
    c.drawCircle(Offset(-196 - p * 26, 186 - p * 22), 5 + p * 10, fill(Color.fromRGBO(200, 205, 215, 0.18 * (1 - p))));
  }
  c.restore();
}

void _patrolCar(Canvas c, double t) {
  // The front of a patrol car, Dr. Wong's kit laid out on its bonnet.
  contactShadow(c, const Rect.fromLTRB(16, 236, 214, 252), opacity: 0.7);
  // Roof light bar beyond the windscreen, red and blue in turn.
  final red = (t * 2) % 1 < 0.5;
  shadedRect(c, const Rect.fromLTRB(80, 120, 190, 130), const Color(0xFF2A2C30), radius: 3);
  c.drawRect(const Rect.fromLTRB(84, 121, 134, 129), fill(red ? const Color(0xFFFF3B3B) : const Color(0xFF5A1A1A)));
  c.drawRect(const Rect.fromLTRB(136, 121, 186, 129), fill(red ? const Color(0xFF1A2A5A) : const Color(0xFF3B7BFF)));
  lampGlow(c, Offset(red ? 109 : 161, 125), 70, red ? const Color(0xFFFF3B3B) : const Color(0xFF3B7BFF));
  final screen = Path()
    ..moveTo(70, 160)
    ..lineTo(90, 130)
    ..lineTo(186, 130)
    ..lineTo(212, 160)
    ..close();
  c.drawPath(screen, Paint()..shader = Gradient.linear(const Offset(0, 130), const Offset(0, 160), const [Color(0xFF3A4A5A), Color(0xFF1A2430)]));
  c.drawLine(const Offset(100, 134), const Offset(86, 156), stroke(const Color(0x33FFFFFF), 4));
  final bonnet = Path()
    ..moveTo(26, 168)
    ..lineTo(60, 158)
    ..lineTo(214, 158)
    ..lineTo(214, 212)
    ..lineTo(20, 214)
    ..close();
  for (final x in [44.0, 190.0]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 242), width: 30, height: 16), const Radius.circular(4)), fill(const Color(0xFF0A0A0C)));
  }
  c.drawPath(bonnet, Paint()..shader = Gradient.linear(const Offset(0, 158), const Offset(0, 214), const [Color(0xFFF4F6F8), Color(0xFFC8CED6)]));
  c.drawLine(const Offset(70, 160), const Offset(60, 212), stroke(const Color(0x22000000), 1.5));
  c.drawLine(const Offset(180, 160), const Offset(190, 212), stroke(const Color(0x22000000), 1.5));
  // Front: blue livery band, grille, headlight.
  c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(18, 212, 214, 242), bottomLeft: const Radius.circular(10), bottomRight: const Radius.circular(10)), Paint()..shader = Gradient.linear(const Offset(0, 212), const Offset(0, 242), const [Color(0xFFE8ECF0), Color(0xFFA8AEB6)]));
  c.drawRect(const Rect.fromLTRB(18, 214, 214, 222), fill(const Color(0xFF1A3A8A)));
  c.drawRect(const Rect.fromLTRB(18, 222, 214, 225), fill(const Color(0xFFD7263D)));
  shadedRect(c, const Rect.fromLTRB(70, 226, 150, 238), const Color(0xFF1A1C20), radius: 3);
  for (var x = 76.0; x < 148; x += 8) {
    c.drawLine(Offset(x, 228), Offset(x, 236), stroke(const Color(0xFF3A3C42), 1.5));
  }
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(26, 224, 58, 236), const Radius.circular(4)), fill(const Color(0xFFDDE6F0)));
  lampGlow(c, const Offset(42, 230), 26, const Color(0xFFEAF2FF));
  // The open forensic case: foam lid, print cards, powder and brush.
  shadedRect(c, const Rect.fromLTRB(32, 172, 92, 206), const Color(0xFF1A1A1E), radius: 2);
  c.drawRect(const Rect.fromLTRB(36, 176, 88, 202), fill(const Color(0xFF3A3A42)));
  for (var k = 0; k < 3; k++) {
    c.drawCircle(Offset(46 + k * 16.0, 186), 5, fill(const Color(0xFF14141A)));
  }
  c.drawLine(const Offset(42, 198), const Offset(80, 196), stroke(const Color(0xFFC8A060), 2.5));
  for (var k = 0; k < 3; k++) {
    final card = Rect.fromLTWH(100 + k * 18.0, 170 + (k == 1 ? -2 : 0), 16, 20);
    c.drawRect(card.shift(const Offset(1, 2)), fill(const Color(0x44000000)));
    c.drawRect(card, fill(const Color(0xFFFAFAF6)));
    for (var r = 2.0; r < 7; r += 1.6) {
      c.drawOval(Rect.fromCenter(center: card.center, width: r * 1.6, height: r * 2), stroke(const Color(0xFF2A2A30), 0.6));
    }
  }
  // A tablet with two prints side by side, and the UV torch's violet light.
  glowScreen(c, const Rect.fromLTRB(156, 178, 200, 204), const Color(0xFF1A2A4A), spill: 0.8);
  for (final x in [168.0, 188.0]) {
    for (var r = 2.0; r < 9; r += 2) {
      c.drawOval(Rect.fromCenter(center: Offset(x, 191), width: r * 1.4, height: r * 1.8), stroke(const Color(0xAADDE6F5), 0.7));
    }
  }
  shadedRect(c, const Rect.fromLTRB(120, 196, 150, 204), const Color(0xFF26282C), radius: 3);
  lampGlow(c, const Offset(118, 200), 34, const Color(0xFF9A5AFF));
  c.drawCircle(const Offset(120, 200), 3, fill(const Color(0xFFD8B8FF)));
}
