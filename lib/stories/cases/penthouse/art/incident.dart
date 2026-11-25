import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The police incident room: a cork evidence board under a fluorescent
/// tube, and the briefing table with a laptop, the PayLah launch poster and
/// the printed email from Lion Gate's agent.

const double _floorY = 60;

void paintIncident(Canvas c, Rect v, double t) {
  wallpaper(c, Rect.fromLTRB(v.left, v.top, v.right, _floorY), const Color(0xFF4A5048), WallPattern.plaster, cacheKey: 'pf_incident_wall');
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -340);
  if (ceil.height > 0) c.drawRect(ceil, Paint()..shader = Gradient.linear(ceil.topCenter, ceil.bottomCenter, const [Color(0xFF1E2220), Color(0xFF626862)]));
  stoneFloor(c, v, _floorY, const Color(0xFF4A4E56), tile: 80, depth: 300);
  skirting(c, v, _floorY, const Color(0xFF262A2C));
  roomLight(c, v, const Offset(0, -180), 560, tint: kFluoro, strength: 0.5);
  _blinds(c, v);
  _board(c);
  fluorescent(c, const Rect.fromLTWH(-90, -324, 180, 7));
  _table(c);
  _laptop(c);
  _poster(c);
  _email(c);
  _clutter(c);
  _chairs(c);
  c.drawRect(v, fill(const Color(0x0A9ADCFF)));
  finish(c, v, strength: 0.5);
}

void _blinds(Canvas c, Rect v) {
  // Night through venetian blinds on either side of the board.
  for (final x in [-330.0, 230.0]) {
    if (x + 100 < v.left || x > v.right) continue;
    final w = Rect.fromLTWH(x, -260, 100, 200);
    shadedRect(c, w.inflate(6), const Color(0xFFB8BCB8));
    c.drawRect(w, fill(const Color(0xFF14203A)));
    for (var k = 0; k < 8; k++) {
      c.drawCircle(Offset(w.left + 10 + hash(k + x.toInt()) * 80, w.top + 40 + hash(k + 33) * 140), 1.5, fill(const Color(0xAAFFD58A)));
    }
    for (var y = w.top + 2; y < w.bottom; y += 8) {
      c.drawRect(Rect.fromLTWH(w.left, y, w.width, 5), fill(const Color(0xCCC8CCC8)));
    }
  }
}

void _board(Canvas c) {
  const r = Rect.fromLTRB(-190, -300, 190, -80);
  c.drawRect(r.shift(const Offset(4, 6)), fill(const Color(0x55000000)));
  shadedRect(c, r.inflate(6), const Color(0xFFB8BEC4), radius: 2);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFB08A58), Color(0xFF8A6A40)]));
  for (var i = 0; i < 160; i++) {
    c.drawCircle(Offset(r.left + hash(i + 1000) * r.width, r.top + hash(i + 1200) * r.height), 0.8 + hash(i + 1400), fill(const Color(0x226A4A20)));
  }
  // Suspects' photos across the top.
  const people = [
    (Color(0xFFD8D2C6), Color(0xFFD2A888), true),
    (Color(0xFF26303E), Color(0xFFA87A58), false),
    (Color(0xFF8A2433), Color(0xFFDDB494), true),
    (Color(0xFF2F3A55), Color(0xFFD9B898), false),
    (Color(0xFF2E5A4A), Color(0xFF9A6A4A), false),
  ];
  for (var i = 0; i < people.length; i++) {
    final (top, skin, longHair) = people[i];
    final p = Rect.fromLTWH(-176 + i * 72.0, -288, 50, 60);
    c.save();
    c.translate(p.center.dx, p.center.dy);
    c.rotate((hash(i + 60) - 0.5) * 0.12);
    final local = Rect.fromCenter(center: Offset.zero, width: p.width, height: p.height);
    c.drawRect(local.shift(const Offset(2, 3)), fill(const Color(0x55000000)));
    c.drawRect(local, fill(const Color(0xFFF6F4EE)));
    final photo = Rect.fromLTRB(local.left + 4, local.top + 4, local.right - 4, local.bottom - 14);
    c.drawRect(photo, fill(const Color(0xFF6A7480)));
    c.save();
    c.clipRect(photo);
    seated(c, Offset(0, photo.top + 16), 1.0, top: top, skin: skin, longHair: longHair);
    c.restore();
    c.drawLine(Offset(local.left + 8, local.bottom - 7), Offset(local.right - 14, local.bottom - 7), stroke(const Color(0xFF2A2A30), 1.4));
    c.restore();
    _pin(c, Offset(p.center.dx, p.top + 2), const Color(0xFFD7263D));
  }
  // Index cards, a map of KL, the building, and the empty card for Lion Gate.
  for (var i = 0; i < 4; i++) {
    final card = Rect.fromLTWH(-176 + i * 92.0, -206, 70, 44);
    c.drawRect(card.shift(const Offset(2, 3)), fill(const Color(0x44000000)));
    c.drawRect(card, fill(i == 3 ? const Color(0xFFF2E27A) : const Color(0xFFF4F0E4)));
    c.drawLine(Offset(card.left, card.top + 9), Offset(card.right, card.top + 9), stroke(const Color(0x88D7263D), 1));
    typeLines(c, Rect.fromLTWH(card.left + 5, card.top + 15, card.width - 12, 24), seed: i * 7, step: 5, weight: 1.2);
    _pin(c, Offset(card.center.dx, card.top + 3), const Color(0xFF2A6AD0));
  }
  const map = Rect.fromLTWH(-176, -150, 110, 62);
  c.drawRect(map, fill(const Color(0xFFE8E4D4)));
  for (var k = 0; k < 6; k++) {
    c.drawLine(Offset(map.left, map.top + 6 + k * 10.0), Offset(map.right, map.top + 2 + k * 11.0), stroke(const Color(0xFFC8B890), 1.5));
    c.drawLine(Offset(map.left + 12 + k * 18.0, map.top), Offset(map.left + 4 + k * 19.0, map.bottom), stroke(const Color(0xFFC8B890), 1.5));
  }
  c.drawPath(Path()
    ..moveTo(map.left, map.bottom - 18)
    ..quadraticBezierTo(map.center.dx, map.bottom - 38, map.right, map.bottom - 24), stroke(const Color(0xFF7AA0C8), 3));
  c.drawCircle(map.center.translate(10, 0), 4, stroke(const Color(0xFFD7263D), 2));
  _pin(c, Offset(map.left + 6, map.top + 4), const Color(0xFF2E9A4A));
  const tower = Rect.fromLTWH(-50, -152, 44, 62);
  c.drawRect(tower, fill(const Color(0xFF1A2040)));
  c.drawRect(const Rect.fromLTWH(-36, -140, 16, 50), fill(const Color(0xFF6A7AA8)));
  for (var y = -136.0; y < -92; y += 5) {
    c.drawLine(Offset(-34, y), Offset(-22, y), stroke(const Color(0xAAFFD58A), 1));
  }
  _pin(c, Offset(tower.center.dx, tower.top + 3), const Color(0xFFD7263D));
  const query = Rect.fromLTWH(108, -148, 64, 50);
  c.drawRect(query.shift(const Offset(2, 3)), fill(const Color(0x44000000)));
  c.drawRect(query, fill(const Color(0xFFF4F0E4)));
  c.drawArc(Rect.fromCenter(center: query.center.translate(0, -8), width: 18, height: 16), 3.4, 4.2, false, stroke(const Color(0xFFD7263D), 3));
  c.drawLine(query.center.translate(0, 0), query.center.translate(0, 8), stroke(const Color(0xFFD7263D), 3));
  c.drawCircle(query.center.translate(0, 15), 2, fill(const Color(0xFFD7263D)));
  _pin(c, Offset(query.center.dx, query.top + 3), const Color(0xFFD7263D));
  // A first few lengths of red string.
  final string = stroke(const Color(0xCCC8202A), 1.2);
  c.drawLine(const Offset(-151, -286), const Offset(-121, -203), string);
  c.drawLine(const Offset(-7, -286), const Offset(-28, -149), string);
}

void _pin(Canvas c, Offset at, Color color) {
  c.drawCircle(at.translate(1, 2), 3, fill(const Color(0x55000000)));
  c.drawCircle(at, 3, fill(color));
  c.drawCircle(at.translate(-1, -1), 1, fill(const Color(0xAAFFFFFF)));
}

void _table(Canvas c) {
  const top = Color(0xFF7A6A58);
  contactShadow(c, const Rect.fromLTRB(-170, 214, 170, 232), opacity: 0.6);
  for (final x in [-150.0, 146.0]) {
    shadedRect(c, Rect.fromLTWH(x, 160, 6, 66), const Color(0xFF3A3C42), light: Alignment.centerLeft);
  }
  final surface = Path()
    ..moveTo(-150, 104)
    ..lineTo(150, 104)
    ..lineTo(166, 158)
    ..lineTo(-166, 158)
    ..close();
  c.drawPath(surface, Paint()..shader = Gradient.linear(const Offset(0, 104), const Offset(0, 158), [darken(top, 0.2), lighten(top, 0.05)]));
  shadedRect(c, const Rect.fromLTRB(-166, 158, 166, 166), darken(top, 0.25));
  c.drawRect(const Rect.fromLTRB(-150, 104, 150, 130), Paint()..shader = Gradient.linear(const Offset(0, 104), const Offset(0, 130), const [Color(0x22DDF0FF), Color(0x00DDF0FF)]));
}

void _laptop(Canvas c) {
  // An open laptop between the papers, screen towards the board.
  final base = Path()
    ..moveTo(-34, 132)
    ..lineTo(18, 132)
    ..lineTo(22, 144)
    ..lineTo(-38, 144)
    ..close();
  c.drawPath(base, fill(const Color(0xFF8A9098)));
  c.drawPath(
    Path()
      ..moveTo(-30, 132)
      ..lineTo(14, 132)
      ..lineTo(18, 94)
      ..lineTo(-34, 94)
      ..close(),
    fill(const Color(0xFF2A2C30)),
  );
  lampGlow(c, const Offset(-8, 120), 60, const Color(0xFF6AA0E0));
  c.drawLine(const Offset(-28, 131), const Offset(12, 131), stroke(const Color(0xFF1A1C20), 2));
}

void _poster(Canvas c) {
  // The PayLah launch poster, unrolled flat: dark navy, the green logo,
  // the headline in white.
  final p = Path()
    ..moveTo(-124, 120)
    ..lineTo(-56, 120)
    ..lineTo(-52, 146)
    ..lineTo(-128, 146)
    ..close();
  c.drawPath(p.shift(const Offset(2, 2)), fill(const Color(0x44000000)));
  c.drawPath(p, Paint()..shader = Gradient.linear(const Offset(-124, 120), const Offset(-52, 146), const [Color(0xFF14204A), Color(0xFF0C1430)]));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-120, 124, 18, 18), const Radius.circular(4)), fill(const Color(0xFF2BB673)));
  c.drawCircle(const Offset(-110, 132), 4, stroke(const Color(0xFFFFFFFF), 1.6));
  c.drawLine(const Offset(-114, 129), const Offset(-114, 139), stroke(const Color(0xFFFFFFFF), 1.6));
  c.drawRect(const Rect.fromLTWH(-98, 125, 40, 4), fill(const Color(0xFFF2F4F8)));
  c.drawRect(const Rect.fromLTWH(-98, 132, 28, 3), fill(const Color(0xFF2BB673)));
  c.drawRect(const Rect.fromLTWH(-98, 138, 34, 2.5), fill(const Color(0xFF8A9099)));
  c.drawCircle(const Offset(-60, 142), 3, fill(const Color(0xFFF2C94C)));
  // A curl at the far corner where it wants to roll back up.
  c.drawPath(
    Path()
      ..moveTo(-56, 120)
      ..quadraticBezierTo(-50, 118, -50, 124)
      ..lineTo(-54, 126)
      ..close(),
    fill(const Color(0xFFE8E8EC)),
  );
}

void _email(Canvas c) {
  // The printed email: header, lines of shift code, a red stamp, a clip.
  final p = Path()
    ..moveTo(34, 118)
    ..lineTo(114, 118)
    ..lineTo(119, 148)
    ..lineTo(30, 148)
    ..close();
  c.drawPath(p.shift(const Offset(2, 2)), fill(const Color(0x44000000)));
  c.drawPath(p, fill(const Color(0xFFF6F4EE)));
  c.drawRect(const Rect.fromLTWH(38, 121, 22, 3), fill(const Color(0xFF2A2A30)));
  c.drawRect(const Rect.fromLTWH(38, 126, 48, 1.5), fill(const Color(0xFF8A8A90)));
  for (var k = 0; k < 4; k++) {
    final y = 131 + k * 3.6;
    final inset = (y - 118) / 30 * 4;
    for (var g = 0; g < 7; g++) {
      c.drawRect(Rect.fromLTWH(38 - inset + g * 9.0, y, 6, 1.6), fill(const Color(0xFF3A3A42)));
    }
  }
  c.save();
  c.translate(100, 140);
  c.rotate(-0.25);
  c.drawRect(const Rect.fromLTWH(-12, -5, 24, 10), stroke(const Color(0xCCD7263D), 1.5));
  c.drawLine(const Offset(-8, 0), const Offset(8, 0), stroke(const Color(0xCCD7263D), 1.5));
  c.restore();
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(104, 115, 5, 12), const Radius.circular(2.5)), stroke(const Color(0xFFB8BEC8), 1.2));
}

void _clutter(Canvas c) {
  // Mugs, a box file and a pen.
  for (final x in [-152.0, 128.0]) {
    shadedRect(c, Rect.fromLTWH(x, 128, 14, 16), const Color(0xFFE8E4DA), light: Alignment.centerLeft, radius: 2);
    c.drawOval(Rect.fromLTWH(x, 126, 14, 5), fill(const Color(0xFF8A5A3A)));
  }
  shadedRect(c, const Rect.fromLTRB(56, 92, 98, 116), const Color(0xFF2A4A8A), light: Alignment.topLeft);
  c.drawRect(const Rect.fromLTRB(62, 98, 84, 106), fill(const Color(0xFFF4F0E4)));
  c.drawLine(const Offset(-46, 150), const Offset(-24, 146), stroke(const Color(0xFF1A1A1E), 2));
}

void _chairs(Canvas c) {
  // Two plastic chair backs on our side of the table.
  for (final x in [-110.0, 80.0]) {
    final back = RRect.fromRectAndRadius(Rect.fromLTWH(x, 200, 70, 50), const Radius.circular(10));
    c.drawRRect(back, Paint()..shader = Gradient.linear(Offset(0, 200), Offset(0, 250), const [Color(0xFF3A4A5A), Color(0xFF1E2830)]));
    c.drawRRect(back.deflate(10), fill(const Color(0x22000000)));
    for (final dx in [8.0, 58.0]) {
      shadedRect(c, Rect.fromLTWH(x + dx, 250, 4, 60), const Color(0xFF8A9098));
    }
  }
}
