import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Danial's study: walnut shelves with the framed first ringgit, a glass
/// door onto the balcony, the desk under a task lamp with the empty
/// charging dock and his phone in an evidence bag, and the shredder.

const double _floorY = 100;
const Offset _lampHead = Offset(-62, 6);

void paintStudy(Canvas c, Rect v, double t) {
  wallpaper(c, Rect.fromLTRB(v.left, v.top, v.right, _floorY), const Color(0xFF2C3634), WallPattern.stripes, cacheKey: 'pf_study_wall');
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -330);
  if (ceil.height > 0) c.drawRect(ceil, Paint()..shader = Gradient.linear(ceil.topCenter, ceil.bottomCenter, const [Color(0xFF0C0E10), Color(0xFF1A1E20)]));
  boardFloor(c, v, _floorY, const Color(0xFF5A3E2C), 'pf_study_floor');
  skirting(c, v, _floorY, const Color(0xFF1E2222));
  roomLight(c, v, _lampHead.translate(0, 40), 460, tint: kWarm, strength: 0.55);
  _balconyDoor(c, t);
  _shelves(c);
  _art(c);
  _rug(c);
  floorReflection(c, const Rect.fromLTRB(-104, 60, 104, 132), 132, _desk, depth: 40, opacity: 0.12);
  _desk(c);
  _monitor(c);
  _dock(c);
  _evidenceBag(c);
  _lamp(c);
  _shredder(c);
  lampGlow(c, _lampHead.translate(0, 34), 110, kWarm);
  finish(c, v, strength: 0.5);
}

void _balconyDoor(Canvas c, double t) {
  const glass = Rect.fromLTRB(154, -156, 206, 96);
  skyline(c, glass, t, base: 60, scale: 0.55, shift: -36);
  glassSheen(c, glass, strength: 1.2);
  // The city's glow falling in across the floor.
  final shaft = Path()
    ..moveTo(156, 100)
    ..lineTo(206, 100)
    ..lineTo(150, 300)
    ..lineTo(40, 300)
    ..close();
  windowLight(c, shaft, kCity);
  for (final r in [const Rect.fromLTWH(148, -162, 6, 264), const Rect.fromLTWH(206, -162, 6, 264), const Rect.fromLTWH(148, -162, 64, 6), const Rect.fromLTWH(148, 96, 64, 6)]) {
    mullion(c, r);
  }
  shadedRect(c, const Rect.fromLTWH(158, -40, 4, 36), const Color(0xFFB8C2D0), radius: 2);
}

void _shelves(Canvas c) {
  // Built-in walnut shelving lit by a strip under each shelf.
  const wood = Color(0xFF4A3020);
  contactShadow(c, const Rect.fromLTRB(-212, 92, -130, 104), opacity: 0.5);
  shadedRect(c, const Rect.fromLTRB(-210, -206, -132, 104), darken(wood, 0.2));
  const spines = [Color(0xFF6A1E1E), Color(0xFF2B3A4A), Color(0xFFD8CFC0), Color(0xFF3A4A2A), Color(0xFF1E1E22), Color(0xFF8A6A2A), Color(0xFF4A2A3A)];
  for (var s = 0; s < 5; s++) {
    final top = -198 + s * 60.0;
    final bay = Rect.fromLTRB(-204, top, -138, top + 52);
    c.drawRect(bay, Paint()..shader = Gradient.linear(bay.topCenter, bay.bottomCenter, const [Color(0xFF3A2A1E), Color(0xFF1A120C)]));
    c.drawRect(Rect.fromLTRB(bay.left, bay.top, bay.right, bay.top + 10), Paint()..shader = Gradient.linear(bay.topCenter, Offset(0, bay.top + 10), const [Color(0x66FFC27A), Color(0x00FFC27A)]));
    if (s == 1) {
      // The framed ringgit note: PayLah's first ringgit, 2019.
      const f = Rect.fromLTRB(-196, -128, -158, -100);
      shadedRect(c, f, const Color(0xFF1A1A1A), radius: 1);
      c.drawRect(f.deflate(3), fill(const Color(0xFFF2EEE4)));
      const note = Rect.fromLTRB(-190, -120, -164, -108);
      c.drawRect(note, Paint()..shader = Gradient.linear(note.centerLeft, note.centerRight, const [Color(0xFF3A6AB0), Color(0xFF5A8AD0)]));
      c.drawCircle(const Offset(-170, -114), 3, fill(const Color(0xFF2A4A80)));
      c.drawLine(const Offset(-188, -116), const Offset(-178, -116), stroke(const Color(0xAAFFFFFF), 1));
      c.drawRect(const Rect.fromLTRB(-150, -116, -142, -100), fill(const Color(0xFF2E7A44)));
      continue;
    }
    var x = bay.left + 2;
    var i = s * 9;
    while (x < bay.right - 6) {
      if (s == 3 && i % 9 == 4) {
        // A short stack lying flat.
        for (var k = 0; k < 3; k++) {
          shadedRect(c, Rect.fromLTWH(x, bay.bottom - 6 - k * 6.0, 24, 5.5), spines[(i + k) % spines.length]);
        }
        x += 26;
        i++;
        continue;
      }
      final w = 4.5 + hash(i) * 4;
      final h = 34 + hash(i + 30) * 14;
      final b = Rect.fromLTWH(x, bay.bottom - h, w, h);
      shadedRect(c, b, spines[i % spines.length], light: Alignment.centerLeft);
      c.drawLine(Offset(b.left + 1, b.top + 6), Offset(b.right - 1, b.top + 6), stroke(const Color(0x88C9A15B), 1));
      x += w + 0.6;
      i++;
    }
    shadedRect(c, Rect.fromLTRB(-206, top + 52, -136, top + 58), wood);
  }
}

void _art(Canvas c) {
  // A large abstract print over the desk.
  const r = Rect.fromLTRB(-80, -250, 60, -120);
  c.drawRect(r.shift(const Offset(5, 7)), fill(const Color(0x55000000)));
  shadedRect(c, r.inflate(4), const Color(0xFF1A1A1C));
  c.drawRect(r, fill(const Color(0xFFE8E2D6)));
  c.drawCircle(const Offset(-30, -196), 34, fill(const Color(0xFF2E7A6A)));
  c.drawRect(const Rect.fromLTRB(-10, -170, 46, -134), fill(const Color(0xFFC8643A)));
  c.drawLine(const Offset(-70, -140), const Offset(50, -232), stroke(const Color(0xFF1A1A1C), 3));
}

void _rug(Canvas c) {
  final rug = Path()
    ..moveTo(-120, 112)
    ..lineTo(120, 112)
    ..lineTo(150, 230)
    ..lineTo(-150, 230)
    ..close();
  c.drawPath(rug, Paint()..shader = Gradient.linear(const Offset(0, 112), const Offset(0, 230), const [Color(0xFF3A3A42), Color(0xFF4A4A54)]));
  for (var k = 1; k < 6; k++) {
    final y = 112 + k * 20.0;
    c.drawLine(Offset(-120 - k * 5.0, y), Offset(120 + k * 5.0, y), stroke(const Color(0x14FFFFFF), 1));
  }
  // The runner out to the living room.
  shadedRect(c, const Rect.fromLTWH(-50, 306, 100, 70), const Color(0xFF3A2E2A), light: Alignment.topCenter);
}

void _desk(Canvas c) {
  const wood = Color(0xFF5A3A24);
  contactShadow(c, const Rect.fromLTRB(-104, 122, 104, 134), opacity: 0.55);
  // A floating walnut top on black steel legs, with a drawer unit.
  for (final x in [-96.0, 92.0]) {
    shadedRect(c, Rect.fromLTWH(x, 66, 4, 66), const Color(0xFF1A1A1E), light: Alignment.centerLeft);
  }
  shadedRect(c, const Rect.fromLTRB(40, 70, 86, 124), darken(wood, 0.1), light: Alignment.topLeft, radius: 2);
  for (var k = 0; k < 2; k++) {
    final d = Rect.fromLTWH(44, 74 + k * 25.0, 38, 22);
    shadedRect(c, d, darken(wood, 0.05), light: Alignment.bottomRight);
    c.drawLine(Offset(d.center.dx - 8, d.top + 5), Offset(d.center.dx + 8, d.top + 5), stroke(const Color(0xFFB8BEC8), 2));
  }
  final top = Path()
    ..moveTo(-100, 58)
    ..lineTo(100, 58)
    ..lineTo(106, 66)
    ..lineTo(-106, 66)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 58), const Offset(0, 66), [lighten(wood, 0.25), wood]));
  shadedRect(c, const Rect.fromLTRB(-106, 66, 106, 72), darken(wood, 0.15));
}

void _monitor(Canvas c) {
  // A wide monitor, still showing PayLah's numbers.
  shadedRect(c, const Rect.fromLTWH(-14, 34, 6, 26), const Color(0xFF2A2A2E));
  c.drawOval(const Rect.fromLTWH(-26, 56, 30, 5), fill(const Color(0xFF1A1A1E)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-40, -22, 18, 38), const Radius.circular(2)), fill(const Color(0xFF0C0C10)));
  const s = Rect.fromLTRB(-37, -19, 15, 34);
  glowScreen(c, s, const Color(0xFF16284A), spill: 1.2);
  final chart = Path()..moveTo(s.left + 4, s.bottom - 8);
  for (var i = 1; i <= 8; i++) {
    chart.lineTo(s.left + 4 + i * 5.5, s.bottom - 8 - i * 3 - hash(i + 40) * 6);
  }
  c.drawPath(chart, stroke(const Color(0xFF2ECC71), 1.5));
  c.drawRect(Rect.fromLTWH(s.left + 4, s.top + 4, 18, 3), fill(const Color(0xAADDE6F5)));
  c.drawRect(Rect.fromLTWH(s.left + 4, s.top + 10, 30, 2), fill(const Color(0x66DDE6F5)));
}

void _dock(Canvas c) {
  // The empty charging dock: an angled pad, its cable, a small blue light.
  contactShadow(c, const Rect.fromLTRB(-84, 56, -42, 64), opacity: 0.5);
  shadedRect(c, const Rect.fromLTRB(-82, 52, -44, 62), const Color(0xFF2A2C32), radius: 3);
  final pad = Path()
    ..moveTo(-76, 54)
    ..lineTo(-70, 40)
    ..lineTo(-54, 40)
    ..lineTo(-50, 54)
    ..close();
  c.drawPath(pad, Paint()..shader = Gradient.linear(const Offset(-70, 40), const Offset(-54, 54), const [Color(0xFF4A4E58), Color(0xFF1E2026)]));
  c.drawCircle(const Offset(-62, 47), 4, stroke(const Color(0x55B8C2D0), 1));
  lampGlow(c, const Offset(-48, 57), 8, const Color(0xFF4AA8FF));
  c.drawCircle(const Offset(-48, 57), 1.6, fill(const Color(0xFF8ACCFF)));
  c.drawPath(Path()
    ..moveTo(-82, 58)
    ..quadraticBezierTo(-92, 60, -96, 66), stroke(const Color(0xFF1A1A1E), 1.5));
}

void _evidenceBag(Canvas c) {
  // Danial's phone in a clear evidence bag, red strip and label.
  contactShadow(c, const Rect.fromLTRB(10, 58, 56, 66), opacity: 0.45);
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 38, 42, 26), const Radius.circular(2)), fill(const Color(0x40DDE8F5)));
  c.drawRect(const Rect.fromLTWH(12, 38, 42, 4), fill(const Color(0xFFD7263D)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 44, 26, 16), const Radius.circular(2)), fill(const Color(0xFF0E0E10)));
  glowScreen(c, const Rect.fromLTWH(20, 46, 22, 12), const Color(0xFF1A2A44), spill: 0.5);
  c.drawLine(const Offset(22, 47), const Offset(32, 55), stroke(const Color(0xCCFFFFFF), 0.8));
  c.drawLine(const Offset(32, 55), const Offset(40, 48), stroke(const Color(0xCCFFFFFF), 0.8));
  c.drawOval(const Rect.fromLTWH(26, 49, 9, 5), fill(const Color(0x44FFFFFF)));
  c.drawRect(const Rect.fromLTWH(45, 46, 7, 14), fill(const Color(0xFFF2EEE4)));
  c.drawLine(const Offset(46.5, 49), const Offset(50.5, 49), stroke(const Color(0xFF6A6E78), 1));
  c.drawLine(const Offset(46.5, 52), const Offset(50.5, 52), stroke(const Color(0xFF6A6E78), 1));
  c.drawLine(const Offset(14, 40), const Offset(52, 62), stroke(const Color(0x22FFFFFF), 2));
}

void _lamp(Canvas c) {
  // A black task lamp angled over the dock.
  c.drawOval(const Rect.fromLTWH(-102, 54, 18, 5), fill(const Color(0xFF1A1A1E)));
  c.drawLine(const Offset(-93, 56), const Offset(-86, 14), stroke(const Color(0xFF2A2A30), 2.5));
  c.drawLine(const Offset(-86, 14), _lampHead.translate(-6, -4), stroke(const Color(0xFF2A2A30), 2.5));
  c.drawCircle(const Offset(-86, 14), 2.5, fill(const Color(0xFF4A4A52)));
  final shade = Path()
    ..moveTo(_lampHead.dx - 10, _lampHead.dy - 8)
    ..lineTo(_lampHead.dx + 6, _lampHead.dy - 4)
    ..lineTo(_lampHead.dx + 10, _lampHead.dy + 8)
    ..lineTo(_lampHead.dx - 12, _lampHead.dy + 4)
    ..close();
  c.drawPath(shade, fill(const Color(0xFF1E1E24)));
  c.drawLine(_lampHead.translate(-11, 5), _lampHead.translate(9, 9), stroke(const Color(0xFFFFF0C8), 2));
}

void _shredder(Canvas c) {
  // The shredder: a dark bin with a window onto paper strips.
  const bin = Rect.fromLTRB(120, 138, 170, 200);
  contactShadow(c, const Rect.fromLTRB(116, 194, 174, 204), opacity: 0.6);
  shadedRect(c, bin, const Color(0xFF26282C), light: Alignment.centerLeft, radius: 3);
  const window = Rect.fromLTRB(128, 160, 162, 192);
  c.drawRect(window, fill(const Color(0xFF14161A)));
  c.save();
  c.clipRect(window);
  for (var i = 0; i < 14; i++) {
    final x = window.left + 1 + i * 2.6;
    c.drawLine(Offset(x, window.bottom), Offset(x + hash(i + 500) * 4 - 2, window.top + 12 + hash(i + 510) * 10), stroke(const Color(0xFFE8E4DA), 1.5));
  }
  c.restore();
  c.drawRect(window, fill(const Color(0x22B8D8FF)));
  shadedRect(c, const Rect.fromLTRB(118, 126, 172, 140), const Color(0xFF3A3C42), radius: 3);
  c.drawLine(const Offset(126, 129), const Offset(164, 129), stroke(const Color(0xFF0A0A0C), 2));
  lampGlow(c, const Offset(166, 134), 8, const Color(0xFF3DDC84));
  c.drawCircle(const Offset(166, 134), 1.6, fill(const Color(0xFF3DDC84)));
  // A few strips that missed the bin.
  for (var i = 0; i < 4; i++) {
    final x = 126 + i * 9.0;
    c.drawLine(Offset(x, 129), Offset(x + 2 + hash(i + 520) * 3, 120 + hash(i + 530) * 4), stroke(const Color(0xFFF2EEE4), 1.5));
  }
  c.drawLine(const Offset(110, 206), const Offset(124, 210), stroke(const Color(0xFFE8E4DA), 1.5));
  c.drawLine(const Offset(150, 212), const Offset(166, 209), stroke(const Color(0xFFE8E4DA), 1.5));
}
