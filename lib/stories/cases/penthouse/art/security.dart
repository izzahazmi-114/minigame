import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The building's security office: a wall of camera monitors (one dead),
/// cold fluorescent tubes, and the long desk with the printed log, Faiz's
/// badge on its lanyard and the desk phone.

const double _floorY = 40;

void paintSecurity(Canvas c, Rect v, double t) {
  wallpaper(c, Rect.fromLTRB(v.left, v.top, v.right, _floorY), const Color(0xFF4A5450), WallPattern.plaster, cacheKey: 'pf_security_wall');
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -330);
  if (ceil.height > 0) c.drawRect(ceil, Paint()..shader = Gradient.linear(ceil.topCenter, ceil.bottomCenter, const [Color(0xFF1E2224), Color(0xFF6A7072)]));
  c.drawRect(Rect.fromLTRB(v.left, -334, v.right, -328), fill(const Color(0xFF6A7070)));
  stoneFloor(c, v, _floorY, const Color(0xFF50565A), tile: 70, depth: 300);
  skirting(c, v, _floorY, const Color(0xFF2A2E30));
  roomLight(c, v, const Offset(0, -200), 560, tint: kFluoro, strength: 0.45);
  _monitors(c, t);
  _clock(c);
  _desk(c);
  _chair(c);
  _printout(c);
  _badge(c);
  _phone(c, t);
  _radio(c);
  _door(c);
  for (final x in [-110.0, 110.0]) {
    fluorescent(c, Rect.fromCenter(center: Offset(x, -316), width: 120, height: 7), flicker: x > 0 && (t % 5.3) < 0.12 ? 0.3 : 1);
  }
  // Cold light over everything.
  c.drawRect(v, fill(const Color(0x0C9ADCFF)));
  finish(c, v, strength: 0.5);
}

void _monitors(Canvas c, double t) {
  shadedRect(c, const Rect.fromLTRB(-198, -288, 198, -68), const Color(0xFF1A1C1E), radius: 2);
  for (var i = 0; i < 6; i++) {
    final r = Rect.fromLTWH(-190 + (i % 3) * 130.0, -280 + (i ~/ 3) * 110.0, 120, 96);
    c.drawRect(r, fill(const Color(0xFF0A0A0A)));
    final s = r.deflate(4);
    if (i == 2) {
      // The dead feed: no signal.
      c.drawRect(s, fill(const Color(0xFF050608)));
      c.drawRect(Rect.fromCenter(center: s.center, width: 56, height: 14), fill(const Color(0xFF1A2230)));
      c.drawLine(s.center.translate(-20, 0), s.center.translate(20, 0), stroke(const Color(0xFF8A96A8), 2)..strokeCap = StrokeCap.butt);
      continue;
    }
    lampGlow(c, s.center, 90, const Color(0xFF4A8A70));
    c.drawRect(s, Paint()..shader = Gradient.linear(s.topCenter, s.bottomCenter, const [Color(0xFF2E4A3E), Color(0xFF1A2E26)]));
    c.save();
    c.clipRect(s);
    _feed(c, s, i);
    for (var y = s.top + 1; y < s.bottom; y += 3) {
      c.drawLine(Offset(s.left, y), Offset(s.right, y), stroke(const Color(0x16000000), 1));
    }
    // A rolling bar of interference.
    final roll = s.top + ((t * 30 + i * 37) % s.height);
    c.drawRect(Rect.fromLTWH(s.left, roll, s.width, 6), fill(const Color(0x10FFFFFF)));
    c.restore();
    c.drawRect(Rect.fromLTWH(s.left + 3, s.top + 3, 30, 4), fill(const Color(0xCCE8F0E8)));
    c.drawRect(Rect.fromLTWH(s.right - 22, s.top + 3, 19, 4), fill(const Color(0x99E8F0E8)));
    c.drawLine(Offset(s.left + 2, s.top + 1), Offset(s.right - 2, s.top + 1), stroke(const Color(0x22FFFFFF), 1));
  }
}

/// A little camera picture in [s]: corridor, lifts, car park, lobby, stairs.
void _feed(Canvas c, Rect s, int i) {
  final line = stroke(const Color(0xFF7AA890), 1);
  final dim = fill(const Color(0xFF3A5A4A));
  final cx = s.center.dx, cy = s.center.dy;
  switch (i) {
    case 0: // the 30th-floor corridor
      c.drawLine(Offset(s.left, s.bottom), Offset(cx - 10, cy - 6), line);
      c.drawLine(Offset(s.right, s.bottom), Offset(cx + 10, cy - 6), line);
      c.drawLine(Offset(s.left, s.top + 10), Offset(cx - 10, cy - 20), line);
      c.drawLine(Offset(s.right, s.top + 10), Offset(cx + 10, cy - 20), line);
      c.drawRect(Rect.fromLTRB(cx - 10, cy - 20, cx + 10, cy - 6), dim);
      c.drawRect(Rect.fromLTRB(s.left + 18, cy - 12, s.left + 30, cy + 22), fill(const Color(0xFF4A6E5A)));
    case 1: // the lift lobby
      for (final dx in [-30.0, 6.0]) {
        c.drawRect(Rect.fromLTWH(cx + dx, cy - 22, 24, 44), fill(const Color(0xFF5A806A)));
        c.drawLine(Offset(cx + dx + 12, cy - 22), Offset(cx + dx + 12, cy + 22), stroke(const Color(0xFF2A4036), 1));
      }
      c.drawLine(Offset(s.left, cy + 24), Offset(s.right, cy + 24), line);
    case 3: // the basement car park
      for (var k = 0; k < 3; k++) {
        c.drawRect(Rect.fromLTWH(s.left + 10 + k * 36.0, s.top + 10, 8, s.height - 20), dim);
      }
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 24, cy + 6, 48, 18), const Radius.circular(6)), fill(const Color(0xFF0E1612)));
      c.drawCircle(Offset(cx + 22, cy + 14), 3, fill(const Color(0xFFDDF0E0)));
    case 4: // the ground-floor lobby
      c.drawRect(Rect.fromLTWH(cx - 30, cy + 2, 60, 16), fill(const Color(0xFF5A806A)));
      c.drawCircle(Offset(cx, cy - 6), 5, fill(const Color(0xFF8AB09A)));
      c.drawLine(Offset(s.left, cy + 18), Offset(s.right, cy + 18), line);
    default: // the stairwell
      for (var k = 0; k < 6; k++) {
        c.drawLine(Offset(s.left + 14 + k * 12.0, s.bottom - 12 - k * 10.0), Offset(s.left + 26 + k * 12.0, s.bottom - 12 - k * 10.0), line);
        c.drawLine(Offset(s.left + 26 + k * 12.0, s.bottom - 12 - k * 10.0), Offset(s.left + 26 + k * 12.0, s.bottom - 22 - k * 10.0), line);
      }
  }
}

void _clock(Canvas c) {
  const r = Rect.fromLTRB(120, -60, 190, -38);
  shadedRect(c, r.inflate(2), const Color(0xFF2A2A2E), radius: 2);
  c.drawRect(r, fill(const Color(0xFF0A0606)));
  lampGlow(c, r.center, 28, const Color(0xFFFF3B30));
  segments(c, '0047', r.deflate(5), const Color(0xFFFF4D3D), gap: 0.35);
}

void _desk(Canvas c) {
  const top = Color(0xFF8A8478);
  contactShadow(c, const Rect.fromLTRB(-200, 140, 200, 156), opacity: 0.6);
  // A deep laminate desk seen from above: work surface, edge, modesty panel.
  final surface = Path()
    ..moveTo(-182, 6)
    ..lineTo(182, 6)
    ..lineTo(198, 100)
    ..lineTo(-198, 100)
    ..close();
  c.drawPath(surface, Paint()..shader = Gradient.linear(const Offset(0, 6), const Offset(0, 100), [darken(top, 0.25), top]));
  c.drawLine(const Offset(-182, 6), const Offset(182, 6), stroke(const Color(0x55000000), 2));
  shadedRect(c, const Rect.fromLTRB(-200, 100, 200, 108), lighten(top, 0.1));
  shadedRect(c, const Rect.fromLTRB(-196, 108, 196, 148), const Color(0xFF3A3C40), light: Alignment.topCenter);
  for (final x in [-130.0, 0.0, 130.0]) {
    c.drawLine(Offset(x, 112), Offset(x, 144), stroke(const Color(0x30000000), 1.5));
  }
  // The monitors' light on the work surface.
  c.drawRect(const Rect.fromLTRB(-182, 6, 182, 40), Paint()..shader = Gradient.linear(const Offset(0, 6), const Offset(0, 40), const [Color(0x305ACA9A), Color(0x005ACA9A)]));
}

void _chair(Canvas c) {
  // An empty mesh office chair, pushed back.
  shadedRect(c, const Rect.fromLTWH(-114, 150, 6, 28), const Color(0xFF2A2A2E));
  for (final dx in [-24.0, 0.0, 24.0]) {
    c.drawLine(const Offset(-111, 178), Offset(-111 + dx, 186), stroke(const Color(0xFF1A1A1E), 3));
  }
  final back = RRect.fromRectAndRadius(const Rect.fromLTRB(-140, 64, -82, 132), const Radius.circular(12));
  c.drawRRect(back, fill(const Color(0xFF16181C)));
  c.save();
  c.clipRRect(back);
  for (var x = -140.0; x < -82; x += 3) {
    c.drawLine(Offset(x, 64), Offset(x, 132), stroke(const Color(0x22B8C2D0), 1));
  }
  c.restore();
  c.drawRRect(back, stroke(const Color(0xFF3A3C42), 2));
  shadedRect(c, const Rect.fromLTRB(-146, 132, -76, 150), const Color(0xFF24262A), radius: 6);
}

void _printout(Canvas c) {
  // The printed log: a stack of fan-fold sheets, a highlighted line, a pen.
  for (var k = 2; k >= 0; k--) {
    final p = Path()
      ..moveTo(-158 + k * 1.5, 18 - k * 1.5)
      ..lineTo(-74 + k * 1.5, 18 - k * 1.5)
      ..lineTo(-70 + k * 1.5, 44 - k * 1.5)
      ..lineTo(-162 + k * 1.5, 44 - k * 1.5)
      ..close();
    c.drawPath(p.shift(const Offset(2, 2)), fill(const Color(0x33000000)));
    c.drawPath(p, fill(k == 0 ? const Color(0xFFF4F2EC) : const Color(0xFFD8D6D0)));
  }
  for (var k = 0; k < 6; k++) {
    final y = 22 + k * 3.8;
    final inset = (y - 18) / 26 * 4;
    c.drawLine(Offset(-152 - inset, y), Offset(-152 - inset + 40 + hash(k + 80) * 30, y), stroke(const Color(0xFF6A6E78), 1.2)..strokeCap = StrokeCap.butt);
  }
  c.drawRect(const Rect.fromLTRB(-154, 32.5, -98, 36.5), fill(const Color(0x88F2E24C)));
  for (var y = 20.0; y < 44; y += 4) {
    c.drawCircle(Offset(-157 - (y - 18) / 26 * 4, y), 0.8, fill(const Color(0xFF9A9A9A)));
  }
  c.drawLine(const Offset(-96, 40), const Offset(-72, 24), stroke(const Color(0xFF1A3A8A), 2.5));
  c.drawLine(const Offset(-74, 25.5), const Offset(-70, 23), stroke(const Color(0xFFD8DADC), 2.5));
}

void _badge(Canvas c) {
  // Faiz's badge on a blue lanyard coiled across the desk.
  final lanyard = Path()
    ..moveTo(98, 18)
    ..cubicTo(70, 4, 34, 14, 40, 30)
    ..cubicTo(46, 46, 80, 44, 72, 30)
    ..cubicTo(64, 18, 50, 24, 56, 36);
  c.drawPath(lanyard.shift(const Offset(1, 2)), stroke(const Color(0x44000000), 4));
  c.drawPath(lanyard, stroke(const Color(0xFF1E4A9A), 4));
  c.drawPath(lanyard, stroke(const Color(0x44FFFFFF), 1));
  shadedRect(c, const Rect.fromLTWH(96, 14, 6, 8), const Color(0xFFB8BEC8), radius: 1);
  c.save();
  c.translate(122, 28);
  c.rotate(-0.08);
  const card = Rect.fromLTWH(-22, -15, 44, 30);
  c.drawRRect(RRect.fromRectAndRadius(card.shift(const Offset(2, 2)), const Radius.circular(3)), fill(const Color(0x44000000)));
  c.drawRRect(RRect.fromRectAndRadius(card, const Radius.circular(3)), fill(const Color(0xFFF4F4F0)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -15, 44, 8), const Radius.circular(3)), fill(const Color(0xFF1E4A9A)));
  c.drawRect(const Rect.fromLTWH(-19, -5, 12, 15), fill(const Color(0xFF8AA0B8)));
  c.drawCircle(const Offset(-13, 0), 3.4, fill(const Color(0xFF8E6448)));
  c.drawRect(const Rect.fromLTWH(-18, 5, 10, 5), fill(const Color(0xFF2A3A5A)));
  c.drawLine(const Offset(-4, -3), const Offset(16, -3), stroke(const Color(0xFF2A2A30), 1.5));
  c.drawLine(const Offset(-4, 1), const Offset(10, 1), stroke(const Color(0xFF8A8A90), 1));
  for (var k = 0; k < 9; k++) {
    c.drawLine(Offset(-4 + k * 2.2, 6), Offset(-4 + k * 2.2, 11), stroke(const Color(0xFF1A1A1E), k.isEven ? 1.2 : 0.6));
  }
  c.restore();
}

void _phone(Canvas c, double t) {
  // The desk phone: a handset on its cradle, a lit display, a keypad.
  contactShadow(c, const Rect.fromLTRB(-58, 84, 18, 96), opacity: 0.6);
  final body = Path()
    ..moveTo(-50, 56)
    ..lineTo(10, 56)
    ..lineTo(16, 92)
    ..lineTo(-56, 92)
    ..close();
  c.drawPath(body, Paint()..shader = Gradient.linear(const Offset(0, 56), const Offset(0, 92), const [Color(0xFF3A3C42), Color(0xFF1E2024)]));
  c.drawPath(body, stroke(const Color(0x55000000), 1));
  final handset = RRect.fromRectAndRadius(const Rect.fromLTRB(-56, 48, -12, 60), const Radius.circular(6));
  c.drawRRect(handset.shift(const Offset(1, 3)), fill(const Color(0x55000000)));
  c.drawRRect(handset, Paint()..shader = Gradient.linear(const Offset(0, 48), const Offset(0, 60), const [Color(0xFF3A3C42), Color(0xFF16181B)]));
  c.drawLine(const Offset(-50, 50), const Offset(-18, 50), stroke(const Color(0x44FFFFFF), 1));
  c.drawPath(Path()
    ..moveTo(-56, 56)
    ..quadraticBezierTo(-66, 70, -58, 86), stroke(const Color(0xFF1A1A1E), 1.5));
  glowScreen(c, const Rect.fromLTWH(-6, 60, 18, 9), const Color(0xFF6A9A5A), spill: 0.8);
  c.drawLine(const Offset(-4, 63), const Offset(8, 63), stroke(const Color(0xFF1E2A1A), 1));
  c.drawLine(const Offset(-4, 66), const Offset(4, 66), stroke(const Color(0xFF1E2A1A), 1));
  for (var i = 0; i < 12; i++) {
    final row = i ~/ 3, col = i % 3;
    final y = 64.0 + row * 6.5;
    final x = -42 + col * 10.0 - row * 0.8;
    shadedRect(c, Rect.fromLTWH(x, y, 7.5, 4.5), const Color(0xFFB8BCC2), radius: 1);
  }
  // The missed-call light blinks.
  final on = (t * 1.5) % 1 < 0.5;
  if (on) lampGlow(c, const Offset(8, 82), 8, const Color(0xFFFF4D3D));
  c.drawCircle(const Offset(8, 82), 1.8, fill(on ? const Color(0xFFFF6A5A) : const Color(0xFF5A2A2A)));
}

void _radio(Canvas c) {
  // A walkie-talkie in its charger, green light on.
  shadedRect(c, const Rect.fromLTRB(150, 40, 180, 56), const Color(0xFF26282C), radius: 2);
  shadedRect(c, const Rect.fromLTRB(156, 4, 174, 44), const Color(0xFF1A1A1E), light: Alignment.centerLeft, radius: 2);
  c.drawLine(const Offset(170, 4), const Offset(170, -16), stroke(const Color(0xFF1A1A1E), 3));
  for (var y = 10.0; y < 26; y += 3) {
    c.drawLine(Offset(159, y), Offset(171, y), stroke(const Color(0xFF3A3C42), 1));
  }
  c.drawCircle(const Offset(176, 48), 1.6, fill(const Color(0xFF3DDC84)));
  // A mug of cold coffee.
  shadedRect(c, const Rect.fromLTRB(-30, 14, -14, 32), const Color(0xFFE8E4DA), light: Alignment.centerLeft, radius: 2);
  c.drawOval(const Rect.fromLTRB(-30, 12, -14, 17), fill(const Color(0xFF3A2414)));
  c.drawArc(const Rect.fromLTRB(-18, 17, -8, 27), -pi / 2, pi, false, stroke(const Color(0xFFE8E4DA), 2));
}

void _door(Canvas c) {
  // The door to the lift lobby, standing ajar, the lobby's warm light
  // spilling across the floor.
  final spill = Path()
    ..moveTo(150, 318)
    ..lineTo(212, 318)
    ..lineTo(240, 400)
    ..lineTo(60, 400)
    ..close();
  windowLight(c, spill, kWarm);
  final leaf = Path()
    ..moveTo(146, 168)
    ..lineTo(196, 150)
    ..lineTo(196, 334)
    ..lineTo(146, 318)
    ..close();
  c.drawRect(const Rect.fromLTRB(140, 160, 212, 320), fill(const Color(0xFFE8C890)));
  c.drawPath(leaf, Paint()..shader = Gradient.linear(const Offset(146, 0), const Offset(196, 0), const [Color(0xFF6A7078), Color(0xFF3A3E44)]));
  c.drawPath(leaf, stroke(const Color(0xFF2A2E32), 2));
  c.drawPath(
    Path()
      ..moveTo(156, 184)
      ..lineTo(170, 180)
      ..lineTo(170, 240)
      ..lineTo(156, 242)
      ..close(),
    fill(const Color(0x88DDE8F0)),
  );
  shadedRect(c, const Rect.fromLTWH(186, 236, 5, 22), const Color(0xFFB8BEC8), radius: 2);
  shadedRect(c, const Rect.fromLTRB(136, 154, 142, 322), const Color(0xFF2A2C30));
}
