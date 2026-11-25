import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Study: the father's portrait and the wedding photo, the tall old
/// mirror, the ledger shelves, the door under its carved motto, and the
/// desk with the diary, a candle and the iron safe.

const Offset _candleBase = Offset(56, 92);

void paintStudy(Canvas c, Rect v, double t) {
  shell(c, v, 'study', wall: const Color(0xFF3E4C38), pattern: WallPattern.damask);
  roomLight(c, v, _candleBase.translate(0, -40), 420, strength: 0.6);
  giltFrame(c, const Rect.fromLTWH(-180, -280, 90, 96), _portrait);
  _plate(c);
  giltFrame(c, const Rect.fromLTWH(-50, -260, 80, 64), _wedding, border: 5);
  _mirror(c, v);
  _bookshelf(c);
  door(c, const Rect.fromLTWH(-20, -90, 100, 208));
  _motto(c);
  _desk(c, t);
  _safe(c);
  finish(c, v);
}

void glowStudy(Canvas c, Rect v, double t) {
  final flame = Offset(_candleBase.dx + sin(t * 7 + 1) * 0.8, _candleBase.dy - 5 - 30 - 6);
  candleGlow(c, flame, t, 1, radius: 110);
  // The candle caught faintly in the old mirror glass.
  c.drawCircle(const Offset(136, -150), 5, fill(const Color(0x44FFC46B)));
}

void _portrait(Canvas c, Rect r) {
  c.drawRect(r, Paint()..shader = Gradient.radial(r.center.translate(0, -10), r.height, const [Color(0xFF4A3A28), Color(0xFF1A140E)]));
  final cx = r.center.dx;
  // Dark baju and shoulders.
  final body = Path()
    ..moveTo(r.left + 8, r.bottom)
    ..quadraticBezierTo(r.left + 14, r.top + 62, cx, r.top + 58)
    ..quadraticBezierTo(r.right - 14, r.top + 62, r.right - 8, r.bottom)
    ..close();
  c.drawPath(body, fill(const Color(0xFF14181C)));
  c.drawPath(Path()
    ..moveTo(cx - 6, r.top + 60)
    ..lineTo(cx, r.top + 76)
    ..lineTo(cx + 6, r.top + 60), stroke(const Color(0xFFD8D0C0), 2));
  // A stern face under a black songkok.
  final face = Rect.fromCenter(center: Offset(cx, r.top + 40), width: 28, height: 34);
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-5, -6), 24, const [Color(0xFFB08560), Color(0xFF6A4A30)]));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, r.top + 22), width: 30, height: 14), const Radius.circular(3)), fill(const Color(0xFF0E0E10)));
  c.drawLine(Offset(cx - 7, r.top + 38), Offset(cx - 3, r.top + 38), stroke(const Color(0xFF1A120A), 1.6));
  c.drawLine(Offset(cx + 3, r.top + 38), Offset(cx + 7, r.top + 38), stroke(const Color(0xFF1A120A), 1.6));
  c.drawLine(Offset(cx - 6, r.top + 48), Offset(cx + 6, r.top + 48), stroke(const Color(0xFF1A120A), 2));
}

void _plate(Canvas c) {
  const p = Rect.fromLTRB(-155, -178, -115, -170);
  shadedRect(c, p, kBrass, radius: 1);
  c.drawLine(p.centerLeft.translate(5, 0), p.centerRight.translate(-5, 0), stroke(const Color(0xFF5A3F18), 1));
}

void _wedding(Canvas c, Rect r) {
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFD8C8A8), Color(0xFF9A8460)]));
  // Groom in a dark suit, bride in white with a veil.
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 14, r.top + 30, 24, 34), const Radius.circular(8)), fill(const Color(0xFF2A241E)));
  c.drawCircle(Offset(r.left + 26, r.top + 22), 8, fill(const Color(0xFF8A6A4A)));
  c.drawRect(Rect.fromLTWH(r.left + 19, r.top + 12, 14, 6), fill(const Color(0xFF14100C)));
  final veil = Path()
    ..moveTo(r.left + 52, r.top + 12)
    ..quadraticBezierTo(r.left + 70, r.top + 30, r.left + 66, r.bottom)
    ..lineTo(r.left + 38, r.bottom)
    ..quadraticBezierTo(r.left + 36, r.top + 30, r.left + 52, r.top + 12);
  c.drawPath(veil, fill(const Color(0xFFF2ECDE)));
  c.drawCircle(Offset(r.left + 52, r.top + 24), 7.5, fill(const Color(0xFF9A7A58)));
  c.drawRect(r, fill(const Color(0x18704A20)));
}

void _mirror(Canvas c, Rect v) {
  const r = Rect.fromLTWH(118, -282, 64, 184);
  wallShadow(c, r.inflate(8));
  shadedRect(c, r.inflate(8), const Color(0xFFA27A3A), radius: 3);
  // A carved crest on top.
  final crest = Path()
    ..moveTo(122, -290)
    ..quadraticBezierTo(150, -308, 178, -290)
    ..close();
  c.drawPath(crest, fill(const Color(0xFF8A6430)));
  brass(c, const Offset(150, -296), 3);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFF9AA8B0), Color(0xFF5A6670), Color(0xFF7A8890), Color(0xFF3E4850)], const [0, 0.4, 0.6, 1]));
  // The room behind you, and something that should not be there.
  c.drawRect(Rect.fromLTWH(r.left, r.bottom - 50, r.width, 50), fill(const Color(0x334A3020)));
  final figure = Path()
    ..moveTo(150, -168)
    ..quadraticBezierTo(140, -180, 150, -192)
    ..quadraticBezierTo(160, -180, 150, -168)
    ..moveTo(136, -100)
    ..quadraticBezierTo(138, -158, 150, -166)
    ..quadraticBezierTo(162, -158, 164, -100)
    ..close();
  c.drawPath(figure, fill(const Color(0x1E000000)));
  c.drawLine(r.topLeft.translate(14, 8), r.bottomLeft.translate(30, -60), stroke(const Color(0x40FFFFFF), 5));
  for (var i = 0; i < 14; i++) {
    final edge = i.isEven ? r.left + 3 + hash(i + 700) * 8 : r.right - 3 - hash(i + 700) * 8;
    c.drawCircle(Offset(edge, r.top + hash(i + 750) * r.height), 1 + hash(i + 780) * 2, fill(const Color(0x33201A10)));
  }
}

void _bookshelf(Canvas c) {
  const wood = Color(0xFF3E2616);
  contactShadow(c, const Rect.fromLTRB(-208, 60, -142, 118), opacity: 0.5);
  shadedRect(c, const Rect.fromLTRB(-208, -106, -142, 118), wood);
  shadedRect(c, const Rect.fromLTRB(-212, -112, -138, -104), lighten(wood, 0.1));
  const spines = [Color(0xFF6A1E1E), Color(0xFF2B3A4A), Color(0xFF3A4A2A), Color(0xFF5A3A1E), Color(0xFF4A2A3A), Color(0xFF7A5A2A)];
  for (var s = 0; s < 4; s++) {
    final top = -98 + s * 50.0;
    c.drawRect(Rect.fromLTRB(-202, top, -148, top + 42), fill(const Color(0xFF140C08)));
    var x = -201.0;
    var i = s * 7;
    while (x < -150) {
      final w = 5 + hash(i) * 4;
      final h = 30 + hash(i + 30) * 10;
      final b = Rect.fromLTWH(x, top + 42 - h, min(w, -149 - x), h);
      shadedRect(c, b, spines[i % spines.length], light: Alignment.centerLeft);
      c.drawLine(Offset(b.left + 1, b.top + 6), Offset(b.right - 1, b.top + 6), stroke(const Color(0xAAC9A15B), 1));
      x += w + 0.6;
      i++;
    }
    shadedRect(c, Rect.fromLTRB(-204, top + 42, -146, top + 48), wood);
  }
}

void _motto(Canvas c) {
  const r = Rect.fromLTWH(-30, -130, 120, 26);
  wallShadow(c, r, dx: 2, dy: 4);
  shadedRect(c, r, const Color(0xFF6A4426), radius: 6);
  c.drawRRect(RRect.fromRectAndRadius(r.deflate(3), const Radius.circular(4)), stroke(const Color(0xFF3A2414), 1));
  // Three carved words.
  final carve = stroke(const Color(0xFFD8B070), 1.4);
  for (var w = 0; w < 3; w++) {
    final x0 = r.left + 12 + w * 36.0;
    for (var k = 0; k < 5; k++) {
      final x = x0 + k * 4.5;
      c.drawLine(Offset(x, r.top + 9 + (k.isEven ? 0 : 2)), Offset(x + (k % 3 == 0 ? 2 : 0), r.bottom - 9), carve);
    }
    if (w < 2) c.drawCircle(Offset(x0 + 29, r.center.dy), 1.4, fill(const Color(0xFFD8B070)));
  }
}

void _desk(Canvas c, double t) {
  const wood = Color(0xFF5A3620);
  contactShadow(c, const Rect.fromLTRB(-154, 150, 94, 178), opacity: 0.6);
  shadedRect(c, const Rect.fromLTRB(-150, 102, 90, 172), wood);
  // Two pedestals of drawers and a dark kneehole.
  c.drawRect(const Rect.fromLTRB(-76, 112, 16, 172), fill(const Color(0xFF1A100A)));
  for (final x in [-144.0, 22.0]) {
    for (var k = 0; k < 3; k++) {
      final d = Rect.fromLTWH(x, 108 + k * 21.0, 62, 18);
      shadedRect(c, d, darken(wood, 0.1), light: Alignment.bottomRight);
      brass(c, d.center, 2.4);
    }
  }
  final top = Path()
    ..moveTo(-148, 90)
    ..lineTo(88, 90)
    ..lineTo(96, 104)
    ..lineTo(-156, 104)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 90), const Offset(0, 104), [lighten(wood, 0.2), wood]));
  carvedEdge(c, -156, 96, 104, wood);
  // Red leather blotter, the diary and a fountain pen.
  final blotter = Path()
    ..moveTo(-128, 88)
    ..lineTo(-84, 88)
    ..lineTo(-80, 96)
    ..lineTo(-132, 96)
    ..close();
  c.drawPath(blotter, fill(const Color(0xFF7A1C1C)));
  c.drawLine(const Offset(-128, 88), const Offset(-132, 96), stroke(const Color(0xFF3A0A0A), 3));
  c.drawLine(const Offset(-84, 88), const Offset(-80, 96), stroke(const Color(0xFF3A0A0A), 3));
  final book = Rect.fromLTWH(-122, 70, 30, 20);
  shadedRect(c, book, const Color(0xFF6A2418), radius: 2);
  c.drawRect(Rect.fromLTWH(book.left + 2, book.bottom - 4, book.width - 3, 3), fill(const Color(0xFFE8D8A8)));
  c.drawLine(Offset(book.left + 4, book.top + 3), Offset(book.left + 4, book.bottom - 4), stroke(kBrass, 1));
  c.drawLine(const Offset(-90, 92), const Offset(-82, 76), stroke(const Color(0xFF1A1A1A), 2));
  c.drawLine(const Offset(-89, 90), const Offset(-87, 86), stroke(kBrass, 2));
  // Inkwell and the candle.
  c.drawRect(const Rect.fromLTRB(-6, 82, 8, 94), fill(const Color(0xFF1A2430)));
  c.drawRect(const Rect.fromLTRB(-4, 78, 6, 82), fill(kBrass));
  candle(c, _candleBase, t, 1, height: 30);
}

void _safe(Canvas c) {
  const r = Rect.fromLTWH(110, 140, 80, 90);
  contactShadow(c, r, opacity: 0.65);
  shadedRect(c, r, const Color(0xFF3E474C), radius: 3);
  const d = Rect.fromLTRB(118, 148, 182, 222);
  shadedRect(c, d, const Color(0xFF30373C), light: Alignment.bottomRight);
  c.drawRect(const Rect.fromLTRB(126, 152, 174, 158), fill(const Color(0xFFB08A48)));
  // Four brass wheels.
  for (var k = 0; k < 4; k++) {
    final w = Offset(127 + k * 15.5, 174);
    brass(c, w, 6.5);
    c.drawCircle(w, 3.5, stroke(const Color(0xFF5A3F18), 1));
    c.drawLine(w.translate(0, -6.5), w.translate(0, -3.5), stroke(const Color(0xFF2A1A0A), 1));
  }
  // Handle and the taped note.
  c.drawLine(const Offset(132, 200), const Offset(148, 200), stroke(const Color(0xFF8A9298), 4));
  brass(c, const Offset(132, 200), 4);
  c.save();
  c.translate(166, 204);
  c.rotate(0.12);
  c.drawRect(const Rect.fromLTWH(-12, -10, 24, 20), fill(const Color(0xFFF2ECD8)));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(-9, -5 + k * 5.0), Offset(8, -5 + k * 5.0), stroke(const Color(0xFF3A3A5A), 0.8));
  }
  c.drawRect(const Rect.fromLTWH(-6, -13, 12, 5), fill(const Color(0xAAE8E0B0)));
  c.restore();
  c.drawRect(const Rect.fromLTRB(112, 230, 122, 234), fill(const Color(0xFF1A1E20)));
  c.drawRect(const Rect.fromLTRB(178, 230, 188, 234), fill(const Color(0xFF1A1E20)));
}
