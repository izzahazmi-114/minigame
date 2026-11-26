import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The guardhouse by the gate: a bank of CCTV screens, the old beige PC for
/// the stairwell cards, a long desk with the gate book and Uncle Teoh's
/// glasses, the guard's plastic stool with his kopi, a radio, and the
/// counter by the window with the parcel book.

const double _wallBottom = -96;

void paintGuardhouse(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'u9_guard_wall', base: const Color(0xFFD8D4B8));
  floorPlane(c, v, _wallBottom, 'u9_guard_floor', tiles(base: const Color(0xFF9A9480), size: 50), depth: 280);
  tube(c, Rect.fromCenter(center: Offset(0, v.top + 20), width: 120, height: 7));
  _screens(c, t);
  _pc(c, t);
  _desk(c);
  _stool(c);
  _counter(c, v);
  roomLight(c, v, Offset(0, v.top + 20), 640, tint: const Color(0xFFF0F4E0), strength: 0.38);
  finish(c, v, strength: 0.42);
}

void _screens(Canvas c, double t) {
  const bank = Rect.fromLTRB(-190, -280, -10, -182);
  shadedRect(c, bank.inflate(4), const Color(0xFF2A2C30), radius: 3);
  for (var k = 0; k < 6; k++) {
    final s = Rect.fromLTWH(bank.left + 4 + (k % 3) * 58.0, bank.top + 4 + (k ~/ 3) * 47.0, 54, 43);
    c.drawRect(s, fill(const Color(0xFF1E2A26)));
    // A grey-green camera picture: a lift, the lobby, the gate.
    c.drawRect(Rect.fromLTWH(s.left, s.bottom - 14, s.width, 14), fill(const Color(0xFF4A5A54)));
    c.drawLine(Offset(s.left + 8, s.bottom - 14), Offset(s.left + 20, s.top + 8), stroke(const Color(0xFF6A7A72), 2));
    c.drawLine(Offset(s.right - 8, s.bottom - 14), Offset(s.right - 20, s.top + 8), stroke(const Color(0xFF6A7A72), 2));
    if (k == 4) c.drawRect(Rect.fromLTWH(s.center.dx - 2, s.bottom - 26, 5, 14), fill(const Color(0xFF8A9A92)));
    c.drawRect(s, Paint()..shader = Gradient.linear(s.topCenter, s.bottomCenter, const [Color(0x22FFFFFF), Color(0x00FFFFFF)]));
    // The time stamp ticking in the corner.
    c.drawRect(Rect.fromLTWH(s.left + 3, s.top + 3, 18, 3), fill(const Color(0xAAE8E8E8)));
    if ((t * 2 + k) % 2 < 1) c.drawCircle(Offset(s.right - 5, s.top + 5), 1.6, fill(const Color(0xFFFF4A3A)));
  }
}

void _pc(Canvas c, double t) {
  // The old beige PC on its shelf: a CRT monitor, a tower, a sticky note.
  shelf(c, const Rect.fromLTRB(56, -194, 186, -186), color: const Color(0xFF9A948A));
  shadedRect(c, const Rect.fromLTRB(148, -264, 182, -194), const Color(0xFFD8CCA8), light: Alignment.centerLeft);
  c.drawRect(const Rect.fromLTRB(154, -252, 176, -246), fill(const Color(0xFF3A3A3A)));
  led(c, const Offset(158, -206), const Color(0xFF4AE87A), t, rate: 0.6, radius: 0);
  const mon = Rect.fromLTRB(64, -274, 140, -200);
  shadedRect(c, mon, const Color(0xFFD8CCA8), radius: 6);
  final scr = mon.deflate(9).translate(0, -3);
  c.drawRRect(RRect.fromRectAndRadius(scr, const Radius.circular(6)), fill(const Color(0xFF14241A)));
  typeLines(c, scr.deflate(6), color: const Color(0xFF4AE87A), step: 6, weight: 1.6, seed: 3);
  c.drawRect(const Rect.fromLTRB(92, -200, 112, -194), fill(const Color(0xFFC8BC98)));
  c.save();
  c.translate(130, -214);
  c.rotate(0.1);
  c.drawRect(const Rect.fromLTWH(-10, -8, 20, 16), fill(const Color(0xFFF8E05A)));
  c.restore();
}

void _desk(Canvas c) {
  // The long desk across the room.
  const top = Rect.fromLTRB(-214, -40, 214, -26);
  final front = Rect.fromLTRB(-214, -26, 214, 50);
  c.drawRect(front, fill(const Color(0xFF7A6248)));
  for (var x = -200.0; x < 200; x += 100) {
    shadedRect(c, Rect.fromLTWH(x + 6, front.top + 8, 88, front.height - 16), const Color(0xFF8A7056));
  }
  shadedRect(c, top, const Color(0xFFB8A27E), light: Alignment.topCenter);
  // The gate book, open.
  for (final (l, turn) in const [(-186.0, -0.03), (-116.0, 0.03)]) {
    paper(c, Rect.fromLTWH(l, -60, 68, 30), turn: turn, color: const Color(0xFFF2ECD8), seed: l.toInt().abs(), ink: const Color(0xFF2A3A6A));
  }
  c.drawRect(const Rect.fromLTRB(-120, -62, -116, -30), fill(const Color(0x55000000)));
  // Uncle Teoh's glasses with the magnifier, on the hospital letter.
  paper(c, const Rect.fromLTRB(54, -62, 112, -30), turn: 0.06, color: const Color(0xFFF8F8F4), seed: 9);
  c.drawRect(const Rect.fromLTRB(56, -62, 112, -56), fill(const Color(0xFF3A7AC8)));
  for (final x in [126.0, 152.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, -46), width: 22, height: 16), stroke(const Color(0xFF3A2A1A), 2.4));
    c.drawOval(Rect.fromCenter(center: Offset(x, -46), width: 20, height: 14), fill(const Color(0x338AC8E8)));
  }
  c.drawLine(const Offset(137, -48), const Offset(141, -48), stroke(const Color(0xFF3A2A1A), 2));
  c.drawCircle(const Offset(126, -46), 7, stroke(const Color(0xFFB8BCC0), 2));
  c.drawLine(const Offset(163, -48), const Offset(170, -54), stroke(const Color(0xFF3A2A1A), 2));
  // The radio.
  shadedRect(c, const Rect.fromLTRB(-30, -66, 20, -40), const Color(0xFF3A3A40), radius: 4);
  c.drawCircle(const Offset(-14, -53), 8, fill(const Color(0xFF1E1E22)));
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(0, -60 + k * 5.0), Offset(14, -60 + k * 5.0), stroke(const Color(0xFF8A8E96), 1.5));
  }
}

void _stool(Canvas c) {
  // A red plastic stool, the guard's kopi hanging from it in its bag.
  const seat = Rect.fromLTRB(-44, 98, 44, 110);
  contactShadow(c, const Rect.fromLTRB(-44, 140, 44, 152), opacity: 0.4);
  for (final s in [-1.0, 1.0]) {
    c.drawPath(Path()
      ..moveTo(s * 36, 110)
      ..lineTo(s * 44, 148)
      ..lineTo(s * 32, 148)
      ..lineTo(s * 26, 110)
      ..close(), fill(const Color(0xFFB8302A)));
  }
  shadedRect(c, seat, const Color(0xFFD8402E), light: Alignment.topCenter, radius: 4);
  // The kopi in its tied plastic bag, straw chewed flat.
  final bag = Path()
    ..moveTo(10, 116)
    ..quadraticBezierTo(4, 140, 18, 144)
    ..quadraticBezierTo(36, 146, 32, 118)
    ..close();
  c.drawLine(const Offset(14, 104), const Offset(18, 118), stroke(const Color(0xCCFFFFFF), 1.4));
  c.drawLine(const Offset(30, 104), const Offset(26, 118), stroke(const Color(0xCCFFFFFF), 1.4));
  c.drawPath(bag, fill(const Color(0xCC8A5A2A)));
  c.drawPath(bag, stroke(const Color(0x66FFFFFF), 1));
  c.drawLine(const Offset(22, 118), const Offset(28, 92), stroke(const Color(0xFFE84A4A), 2.4));
}

void _counter(Canvas c, Rect v) {
  // The counter under the gate window, close to you, with the parcel book.
  const top = Rect.fromLTRB(-214, 206, 214, 220);
  c.drawRect(Rect.fromLTRB(-214, 220, 214, v.bottom), fill(const Color(0xFF6A5640)));
  shadedRect(c, top, const Color(0xFFB8A27E), light: Alignment.topCenter);
  for (final (l, turn) in const [(26.0, -0.04), (80.0, 0.04)]) {
    paper(c, Rect.fromLTWH(l, 196, 56, 30), turn: turn, color: const Color(0xFFEFE8D2), seed: l.toInt(), ink: const Color(0xFF3A3A3A));
  }
  c.drawRect(const Rect.fromLTRB(78, 194, 82, 226), fill(const Color(0x55000000)));
  c.drawLine(const Offset(100, 230), const Offset(132, 224), stroke(const Color(0xFF2A4A8A), 2.4));
  // A chained pen and a bell.
  c.drawCircle(const Offset(-120, 204), 9, fill(const Color(0xFFC8CCD0)));
  c.drawCircle(const Offset(-120, 196), 3, fill(const Color(0xFF8A8E92)));
}
