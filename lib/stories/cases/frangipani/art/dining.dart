import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Dining Room: two rain-lashed windows, the long table left half
/// eaten under four candles, the sideboard and Tan Sri's tall chair.

const Rect _winL = Rect.fromLTWH(-150, -280, 110, 150);
const Rect _winR = Rect.fromLTWH(40, -280, 110, 150);
const List<double> _candleX = [-105, -35, 35, 105];
const double _candleBase = 166;

void paintDining(Canvas c, Rect v, double t) {
  shell(c, v, 'dining', wall: const Color(0xFF6A3030), pattern: WallPattern.damask);
  roomLight(c, v, const Offset(0, 150), 460, strength: 0.55);
  window(c, _winL, t);
  window(c, _winR, t);
  drapes(c, _winL, const Color(0xFF5A1E22), t);
  drapes(c, _winR, const Color(0xFF5A1E22), t);
  _chandelier(c, v);
  door(c, const Rect.fromLTWH(164, -100, 60, 218), knobLeft: true);
  _sideboard(c);
  _table(c, t);
  _harunChair(c);
  finish(c, v);
}

void glowDining(Canvas c, Rect v, double t) {
  windowGlow(c, _winL, t, shaftLean: 40);
  windowGlow(c, _winR, t, shaftLean: 60);
  for (var i = 0; i < 4; i++) {
    final flame = Offset(_candleX[i] + sin(t * 7 + i) * 0.8, _candleBase - 5 - 24 - 6);
    candleGlow(c, flame, t, i, radius: 70, color: const Color(0xFF9A6026));
  }
  lightningWash(c, v, t);
}

void _chandelier(Canvas c, Rect v) {
  c.drawLine(Offset(0, v.top), const Offset(0, -300), stroke(const Color(0xFF6E5228), 2));
  c.drawOval(const Rect.fromLTRB(-10, -306, 10, -290), fill(const Color(0xFF8A6A33)));
  for (var k = -2; k <= 2; k++) {
    final end = Offset(k * 13.0, -288 + (k.abs() == 2 ? -4 : 0));
    final p = Path()
      ..moveTo(0, -294)
      ..quadraticBezierTo(k * 6.0, -280, end.dx, end.dy);
    c.drawPath(p, stroke(kBrass, 1.8));
    c.drawRect(Rect.fromCenter(center: end.translate(0, -5), width: 4, height: 8), fill(const Color(0xFFD8D0C0)));
    c.drawCircle(end.translate(0, 6), 1.8, fill(const Color(0x99D0E0F0)));
  }
}

void _sideboard(Canvas c) {
  const wood = Color(0xFF5E3A22);
  contactShadow(c, const Rect.fromLTRB(-190, 10, -70, 118), opacity: 0.5);
  leg(c, -183, 66, 116, darken(wood, 0.15));
  leg(c, -77, 66, 116, darken(wood, 0.15));
  const body = Rect.fromLTRB(-190, 10, -70, 70);
  shadedRect(c, body, wood);
  for (final x in [-186.0, -129.0]) {
    final d = Rect.fromLTWH(x, 16, 55, 48);
    shadedRect(c, d, darken(wood, 0.15), light: Alignment.bottomRight);
    c.drawRect(d.deflate(5), stroke(darken(wood, 0.4), 1));
  }
  brass(c, const Offset(-136, 40), 2.6);
  brass(c, const Offset(-124, 40), 2.6);
  shadedRect(c, const Rect.fromLTRB(-194, 3, -66, 11), lighten(wood, 0.1));
  carvedEdge(c, -190, -70, 13, wood);
  // A crystal decanter of brandy.
  const d = Offset(-160, -5);
  c.drawOval(Rect.fromCenter(center: d.translate(0, 9), width: 22, height: 4), fill(const Color(0x55000000)));
  c.drawPath(
    Path()..addOval(Rect.fromCenter(center: d, width: 22, height: 18)),
    Paint()..shader = Gradient.linear(d.translate(0, -9), d.translate(0, 9), const [Color(0x66D8E4EC), Color(0x66D8E4EC), Color(0xCC8A4A1A), Color(0xEE5A2A0A)], const [0, 0.4, 0.42, 1]),
  );
  c.drawRect(Rect.fromCenter(center: d.translate(0, -12), width: 6, height: 8), fill(const Color(0x88D8E4EC)));
  c.drawCircle(d.translate(0, -18), 3.6, fill(const Color(0xAAE8F0F4)));
  c.drawLine(d.translate(-6, -4), d.translate(-4, 3), stroke(const Color(0xCCFFFFFF), 1.4));
  // Dr. Lim's reading glasses, folded neatly beside it.
  final rim = stroke(const Color(0xFF1A1A1A), 1.6);
  c.drawOval(const Rect.fromLTWH(-128, -2, 12, 7), rim);
  c.drawOval(const Rect.fromLTWH(-113, -2, 12, 7), rim);
  c.drawLine(const Offset(-116, 1), const Offset(-113, 1), rim);
  c.drawLine(const Offset(-128, 2), const Offset(-100, 5), stroke(const Color(0xFF1A1A1A), 1.2));
  c.drawOval(const Rect.fromLTWH(-126, -1, 4, 2), fill(const Color(0x88FFFFFF)));
}

void _table(Canvas c, double t) {
  const wood = Color(0xFF4E2E1A);
  contactShadow(c, const Rect.fromLTRB(-176, 190, 176, 240), opacity: 0.55);
  for (final x in [-160.0, -60.0, 60.0, 160.0]) {
    leg(c, x, 196, 238, darken(wood, 0.1), w: 8);
  }
  // Polished top in perspective, with a lace runner.
  final top = Path()
    ..moveTo(-158, 132)
    ..lineTo(158, 132)
    ..lineTo(174, 184)
    ..lineTo(-174, 184)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 132), const Offset(0, 184), [lighten(wood, 0.15), darken(wood, 0.1)]));
  c.drawPath(top, stroke(const Color(0x33FFE0B0), 1));
  final runner = Path()
    ..moveTo(-150, 146)
    ..lineTo(150, 146)
    ..lineTo(156, 166)
    ..lineTo(-156, 166)
    ..close();
  c.drawPath(runner, fill(const Color(0xB0C8BCA4)));
  shadedRect(c, const Rect.fromLTRB(-176, 184, 176, 198), darken(wood, 0.15));
  carvedEdge(c, -176, 176, 196, wood);
  // Five places, half eaten: rendang, nasi minyak, five glasses.
  for (var i = 0; i < 5; i++) {
    final x = -140 + i * 70.0;
    final y = i.isEven ? 176.0 : 172.0;
    c.drawOval(Rect.fromCenter(center: Offset(x, y + 1.5), width: 36, height: 12), fill(const Color(0x44000000)));
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 34, height: 11), fill(const Color(0xFFF2EEE4)));
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 24, height: 7), stroke(const Color(0xFF3A6A8A), 1));
    c.drawOval(Rect.fromCenter(center: Offset(x - 4, y - 0.5), width: 10, height: 4), fill(const Color(0xFFE2C27A)));
    c.drawOval(Rect.fromCenter(center: Offset(x + 5, y), width: 8, height: 4), fill(const Color(0xFF6A2E14)));
    final g = Offset(x + 20, y - 8);
    c.drawRect(Rect.fromLTWH(g.dx - 3, g.dy - 10, 6, 10), fill(const Color(0x66D8E4EC)));
    c.drawRect(Rect.fromLTWH(g.dx - 3, g.dy - 5, 6, 5), fill(const Color(0x88A04040)));
    c.drawLine(Offset(g.dx - 2, g.dy - 9), Offset(g.dx - 2, g.dy - 1), stroke(const Color(0xAAFFFFFF), 0.8));
  }
  for (var i = 0; i < 4; i++) {
    candle(c, Offset(_candleX[i], _candleBase), t, i);
  }
  // Chairs along the near side; Adam's is shoved back at an angle.
  _chairBack(c, const Offset(-120, 198));
  _chairBack(c, const Offset(120, 198));
  c.save();
  c.translate(8, 214);
  c.rotate(0.22);
  _chairBack(c, Offset.zero);
  c.restore();
}

void _chairBack(Canvas c, Offset at) {
  const wood = Color(0xFF5A3620);
  final back = Rect.fromCenter(center: at.translate(0, 8), width: 34, height: 42);
  shadedRect(c, back, wood, radius: 4);
  c.drawRect(back.deflate(6), fill(darken(wood, 0.35)));
  for (var k = 0; k < 3; k++) {
    c.drawRect(Rect.fromLTWH(back.left + 9 + k * 6.0, back.top + 6, 3, back.height - 12), fill(lighten(wood, 0.1)));
  }
}

void _harunChair(Canvas c) {
  const wood = Color(0xFF4A2A16);
  contactShadow(c, const Rect.fromLTRB(146, 230, 194, 280), opacity: 0.55);
  leg(c, 153, 222, 278, wood, w: 6);
  leg(c, 187, 222, 278, wood, w: 6);
  // A tall carved back with a red velvet panel.
  final back = Path()
    ..moveTo(152, 214)
    ..lineTo(152, 132)
    ..quadraticBezierTo(170, 112, 188, 132)
    ..lineTo(188, 214)
    ..close();
  c.drawPath(back, Paint()..shader = Gradient.linear(const Offset(152, 0), const Offset(188, 0), [lighten(wood, 0.2), darken(wood, 0.25)]));
  final velvet = Path()
    ..moveTo(158, 206)
    ..lineTo(158, 138)
    ..quadraticBezierTo(170, 124, 182, 138)
    ..lineTo(182, 206)
    ..close();
  c.drawPath(velvet, Paint()..shader = Gradient.linear(const Offset(158, 130), const Offset(182, 206), const [Color(0xFF9A2A30), Color(0xFF4A1014)]));
  for (var y = 148.0; y < 200; y += 16) {
    c.drawCircle(Offset(170, y), 1.6, fill(kBrass));
  }
  brass(c, const Offset(170, 120), 3);
  // Seat, with the folded frangipani napkin.
  final seat = Path()
    ..moveTo(150, 212)
    ..lineTo(190, 212)
    ..lineTo(194, 226)
    ..lineTo(146, 226)
    ..close();
  c.drawPath(seat, fill(const Color(0xFF7A1E24)));
  shadedRect(c, const Rect.fromLTRB(146, 226, 194, 232), wood);
  final napkin = Path()
    ..moveTo(158, 220)
    ..lineTo(184, 220)
    ..lineTo(176, 208)
    ..close();
  c.drawPath(napkin, fill(const Color(0xFFF4EEE2)));
  c.drawPath(napkin, stroke(const Color(0x55806040), 0.8));
  c.drawCircle(const Offset(172, 216), 2, fill(const Color(0xFFE8A0B0)));
  c.drawCircle(const Offset(166, 218), 1.5, fill(const Color(0xFFF2C14E)));
}
