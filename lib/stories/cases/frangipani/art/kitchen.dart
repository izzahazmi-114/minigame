import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Kitchen: a shelf of four jars, a small louvred window, the cold
/// cast-iron stove, Mak Som's tray on its table, and the fuse cupboard door.

const Rect _win = Rect.fromLTWH(-150, -112, 92, 84);

void paintKitchen(Canvas c, Rect v, double t) {
  shell(c, v, 'kitchen', floorY: 140, wall: const Color(0xFF6E6A56), wainscot: false, floor: const Color(0xFF6A3E2A));
  _tiles(c, v);
  roomLight(c, v, const Offset(-100, -60), 460, tint: kMoon, strength: 0.55);
  window(c, _win, t, cols: 2, rows: 2);
  _utensils(c);
  door(c, const Rect.fromLTWH(154, -110, 58, 248), knobLeft: true);
  _shelf(c);
  _stove(c);
  _tray(c);
  finish(c, v);
}

void glowKitchen(Canvas c, Rect v, double t) {
  windowGlow(c, _win, t, floorY: 140, rows: 2, shaftLean: 60);
  lightningWash(c, v, t);
}

void _tiles(Canvas c, Rect v) {
  final r = Rect.fromLTRB(v.left, 0, v.right, 124);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFCFD6C8), Color(0xFF9AA294)]));
  final grout = stroke(const Color(0x55404838), 1);
  for (var y = r.top; y <= r.bottom; y += 18) {
    c.drawLine(Offset(r.left, y), Offset(r.right, y), grout);
  }
  for (var x = (v.left / 18).floorToDouble() * 18; x < r.right; x += 18) {
    c.drawLine(Offset(x, r.top), Offset(x, r.bottom), grout);
  }
  c.drawRect(Rect.fromLTRB(v.left, -6, v.right, 0), fill(const Color(0xFF3E6A4A)));
}

void _utensils(Canvas c) {
  c.drawLine(const Offset(20, -96), const Offset(130, -96), stroke(const Color(0xFF8A8A8A), 3));
  for (var i = 0; i < 4; i++) {
    final x = 34 + i * 28.0;
    c.drawLine(Offset(x, -96), Offset(x, -56 + i % 2 * 8), stroke(const Color(0xFF9A9A9A), 2.5));
    if (i.isEven) {
      c.drawOval(Rect.fromCenter(center: Offset(x, -50 + i % 2 * 8), width: 14, height: 10), fill(const Color(0xFFA8A8A8)));
    } else {
      c.drawRect(Rect.fromCenter(center: Offset(x, -50 + i % 2 * 8), width: 10, height: 14), fill(const Color(0xFF7A5A3A)));
    }
  }
}

void _shelf(Canvas c) {
  c.drawRect(const Rect.fromLTRB(-200, -146, 146, -138), fill(const Color(0x55000000)));
  shadedRect(c, const Rect.fromLTRB(-202, -152, 146, -142), kTeak);
  for (final x in [-180.0, -10.0, 128.0]) {
    final b = Path()
      ..moveTo(x, -142)
      ..lineTo(x + 6, -142)
      ..lineTo(x + 6, -118)
      ..close();
    c.drawPath(b, fill(kTeakDark));
  }
  const contents = [Color(0xFF4E8A3A), Color(0xFFE2C478), Color(0xFFD99A2B), Color(0xFFF4F2EC)];
  for (var i = 0; i < 4; i++) {
    _jar(c, Rect.fromLTWH(-170 + i * 95.0, -215, 56, 64), contents[i], i);
  }
}

void _jar(Canvas c, Rect r, Color stuff, int kind) {
  final body = Rect.fromLTRB(r.left + 4, r.top + 12, r.right - 4, r.bottom - 1);
  c.drawOval(Rect.fromLTRB(body.left, body.bottom - 3, body.right, body.bottom + 3), fill(const Color(0x55000000)));
  final glass = RRect.fromRectAndRadius(body, const Radius.circular(9));
  c.drawRRect(glass, fill(const Color(0x40C8D8D0)));
  final level = Rect.fromLTRB(body.left + 2, body.top + body.height * 0.3, body.right - 2, body.bottom - 2);
  c.save();
  c.clipRRect(glass);
  c.drawRect(level, Paint()..shader = Gradient.linear(level.centerLeft, level.centerRight, [darken(stuff, 0.2), stuff, darken(stuff, 0.3)], const [0, 0.5, 1]));
  switch (kind) {
    case 0: // Pandan leaves.
      for (var k = 0; k < 5; k++) {
        c.drawLine(Offset(level.left + 6 + k * 8.0, level.bottom), Offset(level.left + 2 + k * 9.0, level.top - 8), stroke(const Color(0xFF2E6A24), 3));
      }
    case 1: // Ginger fibres.
      for (var k = 0; k < 6; k++) {
        final y = level.top + 4 + k * 5.0;
        c.drawPath(Path()
          ..moveTo(level.left, y)
          ..quadraticBezierTo(level.center.dx, y + 4, level.right, y - 1), stroke(const Color(0xFFB89A50), 1));
      }
    case 2: // Honey, with a golden shine.
      c.drawRect(Rect.fromLTWH(level.left + 6, level.top + 4, 5, level.height - 8), fill(const Color(0x66FFE8A0)));
    default: // Sugar grains.
      for (var k = 0; k < 24; k++) {
        c.drawCircle(Offset(level.left + hash(k + 500) * level.width, level.top + hash(k + 600) * level.height), 0.9, fill(const Color(0xFFB8B4AC)));
      }
  }
  c.restore();
  c.drawRRect(glass, stroke(const Color(0x88E8F0EC), 1.2));
  c.drawLine(Offset(body.left + 5, body.top + 6), Offset(body.left + 5, body.bottom - 8), stroke(const Color(0x88FFFFFF), 2));
  // Label and lid.
  final label = Rect.fromCenter(center: body.center.translate(0, 6), width: body.width * 0.62, height: 14);
  c.drawRect(label, fill(const Color(0xFFF0E6CC)));
  c.drawLine(label.centerLeft.translate(5, 0), label.centerRight.translate(-5, 0), stroke(const Color(0xFF3A2A1A), 1.6));
  shadedRect(c, Rect.fromLTRB(r.left + 7, r.top + 2, r.right - 7, r.top + 13), const Color(0xFF8A6A44), radius: 2);
}

void _stove(Canvas c) {
  const r = Rect.fromLTWH(-190, 150, 170, 120);
  contactShadow(c, r, opacity: 0.6);
  shadedRect(c, const Rect.fromLTRB(-188, 164, -22, 262), const Color(0xFF4E6A58));
  // Oven door with a chrome handle, knobs above it.
  const oven = Rect.fromLTRB(-176, 190, -96, 250);
  shadedRect(c, oven, const Color(0xFF5E7A68), light: Alignment.bottomRight);
  c.drawRect(const Rect.fromLTRB(-164, 204, -108, 232), fill(const Color(0xFF1E1C18)));
  c.drawRect(const Rect.fromLTRB(-164, 204, -150, 232), fill(const Color(0x33FFFFFF)));
  c.drawLine(const Offset(-170, 196), const Offset(-102, 196), stroke(const Color(0xFFE8ECEE), 3));
  shadedRect(c, const Rect.fromLTRB(-88, 190, -30, 250), const Color(0xFF5E7A68), light: Alignment.bottomRight);
  c.drawLine(const Offset(-80, 196), const Offset(-38, 196), stroke(const Color(0xFFD8DCDE), 3));
  for (var k = 0; k < 4; k++) {
    c.drawCircle(Offset(-168 + k * 20.0, 177), 4.5, fill(const Color(0xFF2A2A2A)));
    c.drawCircle(Offset(-169 + k * 20.0, 176), 1.5, fill(const Color(0x88FFFFFF)));
  }
  shadedRect(c, const Rect.fromLTRB(-190, 262, -20, 270), const Color(0xFF2A2A2A));
  // Iron hob and its burners, one with a kettle.
  shadedRect(c, const Rect.fromLTRB(-192, 150, -18, 164), const Color(0xFF2E2E2E));
  c.drawOval(Rect.fromCenter(center: Offset(-150, 156), width: 46, height: 10), stroke(const Color(0xFF111111), 3));
  c.drawOval(Rect.fromCenter(center: Offset(-150, 156), width: 26, height: 5), stroke(const Color(0xFF4A4A4A), 1.5));
  // A blackened kuali on the cold burner.
  c.drawArc(const Rect.fromLTRB(-174, 140, -126, 164), 0, pi, true, fill(const Color(0xFF1E1E1E)));
  c.drawOval(const Rect.fromLTRB(-176, 147, -124, 155), fill(const Color(0xFF2E2E2E)));
  c.drawLine(const Offset(-176, 150), const Offset(-184, 146), stroke(const Color(0xFF3A2A1A), 3));
  c.drawLine(const Offset(-124, 150), const Offset(-116, 146), stroke(const Color(0xFF3A2A1A), 3));
  const k = Offset(-66, 150);
  c.drawOval(Rect.fromCenter(center: k.translate(0, 6), width: 40, height: 8), fill(const Color(0x66000000)));
  final kettle = Path()
    ..moveTo(k.dx - 18, k.dy + 4)
    ..quadraticBezierTo(k.dx - 20, k.dy - 22, k.dx, k.dy - 22)
    ..quadraticBezierTo(k.dx + 20, k.dy - 22, k.dx + 18, k.dy + 4)
    ..close();
  c.drawPath(kettle, Paint()..shader = Gradient.linear(Offset(k.dx - 18, 0), Offset(k.dx + 18, 0), const [Color(0xFF5A5E62), Color(0xFFD0D4D8), Color(0xFF4A4E52)], const [0, 0.5, 1]));
  c.drawLine(k.translate(16, -8), k.translate(28, -16), stroke(const Color(0xFF8A8E92), 4));
  c.drawArc(Rect.fromCenter(center: k.translate(0, -22), width: 26, height: 16), pi, pi, false, stroke(const Color(0xFF2A2A2A), 2));
}

void _tray(Canvas c) {
  const wood = Color(0xFF6A4628);
  // A little kopitiam table under the tray.
  contactShadow(c, const Rect.fromLTRB(34, 230, 186, 292), opacity: 0.55);
  leg(c, 44, 204, 290, wood);
  leg(c, 176, 204, 290, wood);
  shadedRect(c, const Rect.fromLTRB(30, 196, 190, 206), wood);
  // Brass tray.
  const tray = Rect.fromLTRB(42, 180, 178, 212);
  c.drawOval(tray.shift(const Offset(0, 3)), fill(const Color(0x66000000)));
  c.drawOval(tray, Paint()..shader = Gradient.linear(tray.topLeft, tray.bottomRight, const [Color(0xFFF0D490), Color(0xFFB08A48), Color(0xFF7A5A28)], const [0, 0.5, 1]));
  c.drawOval(tray.deflate(5), stroke(const Color(0x88FFF0C0), 1));
  // The pot.
  const pot = Offset(76, 174);
  final body = Path()..addOval(Rect.fromCenter(center: pot, width: 38, height: 30));
  c.drawPath(body, Paint()..shader = Gradient.radial(pot.translate(-8, -8), 30, const [Color(0xFFF2EEE4), Color(0xFFB8B0A0)]));
  c.drawLine(pot.translate(-6, -15), pot.translate(6, -15), stroke(const Color(0xFFCFC8BA), 5));
  c.drawCircle(pot.translate(0, -20), 3, fill(const Color(0xFFCFC8BA)));
  c.drawPath(Path()
    ..moveTo(pot.dx + 16, pot.dy)
    ..quadraticBezierTo(pot.dx + 26, pot.dy - 2, pot.dx + 30, pot.dy - 12), stroke(const Color(0xFFCFC8BA), 4));
  c.drawArc(Rect.fromCenter(center: pot.translate(-20, 0), width: 14, height: 18), pi / 2, pi, false, stroke(const Color(0xFFCFC8BA), 2.5));
  c.drawLine(pot.translate(-17, 4), pot.translate(17, 4), stroke(const Color(0xFF3A6A8A), 1.5));
  // Strainer and the recipe card.
  c.drawCircle(const Offset(124, 192), 9, fill(const Color(0xFF9A9A92)));
  for (var k = -2; k <= 2; k++) {
    c.drawLine(Offset(117, 192 + k * 3.0), Offset(131, 192 + k * 3.0), stroke(const Color(0xFF5A5A52), 0.6));
  }
  c.drawLine(const Offset(132, 190), const Offset(146, 184), stroke(const Color(0xFF8A8A82), 2));
  c.save();
  c.translate(158, 196);
  c.rotate(-0.15);
  c.drawRect(const Rect.fromLTWH(-12, -9, 24, 16), fill(const Color(0xFFF6F0DE)));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(-9, -5 + k * 4.0), Offset(7, -5 + k * 4.0), stroke(const Color(0xFF5A4A3A), 0.8));
  }
  c.restore();
}
