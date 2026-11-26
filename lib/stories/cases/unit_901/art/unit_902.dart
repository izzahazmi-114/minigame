import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Unit 9-02, with the power off: bare grey walls, blinds down over the
/// car-park lights, the family photographs on a shelf with a dried jasmine
/// garland, the kettle and one mug, his desk with the file and the police
/// marker, the open cupboard with the red toolbox, and the old laptop still
/// glowing on a box.

const double _wallBottom = -40;

void paintUnit902(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'u9_902_wall', base: const Color(0xFF8E8A82));
  floorPlane(c, v, _wallBottom, 'u9_902_floor', tiles(base: const Color(0xFF7A766C), size: 60), depth: 300);
  _blinds(c);
  _shrine(c);
  _kitchenShelf(c);
  _desk(c);
  _cupboard(c);
  _laptop(c);
  roomLight(c, v, const Offset(10, -270), 600, tint: const Color(0xFFFFE0B0), strength: 0.45);
  finish(c, v, strength: 0.5);
}

/// Above the darkness: car-park light through the blinds, and the laptop.
void glowUnit902(Canvas c, Rect v, double t) {
  for (var k = 0; k < 6; k++) {
    final y = -302 + k * 12.0;
    c.drawRect(Rect.fromLTRB(-54, y, 74, y + 4), fill(const Color(0x30FFD8A0)));
  }
  lampGlow(c, const Offset(10, -270), 110, const Color(0xFFFFC890));
  // The slats' light falling across the floor.
  windowLight(c, Path()
    ..moveTo(-54, -232)
    ..lineTo(74, -232)
    ..lineTo(160, 120)
    ..lineTo(-20, 120)
    ..close(), const Color(0xFFFFD8A0));
  final pulse = 0.85 + 0.15 * sin(t * 1.3);
  lampGlow(c, const Offset(130, 48), 120 * pulse, const Color(0xFF8AB8FF));
}

void _blinds(Canvas c) {
  const r = Rect.fromLTRB(-56, -306, 76, -234);
  shadedRect(c, r.inflate(5), const Color(0xFFB8B4AC));
  c.drawRect(r, fill(const Color(0xFF2A2420)));
  for (var y = r.top; y < r.bottom; y += 6) {
    c.drawRect(Rect.fromLTRB(r.left, y, r.right, y + 4), Paint()..shader = Gradient.linear(Offset(0, y), Offset(0, y + 4), const [Color(0xFFD8D0C0), Color(0xFF9A9284)]));
  }
  c.drawLine(Offset(r.right - 8, r.top), Offset(r.right - 8, r.bottom + 20), stroke(const Color(0xFFE8E0D0), 1));
}

void _shrine(Canvas c) {
  // A shelf of photographs: Suraya, and Iman in his school uniform.
  shelf(c, const Rect.fromLTRB(-188, -184, -82, -176), color: const Color(0xFF6A4A30));
  for (final (r, kid) in const [(Rect.fromLTRB(-182, -244, -138, -186), false), (Rect.fromLTRB(-132, -232, -94, -186), true)]) {
    c.drawRect(r.shift(const Offset(3, 4)), fill(const Color(0x44000000)));
    shadedRect(c, r, const Color(0xFFC8A060));
    final p = r.deflate(5);
    c.drawRect(p, fill(const Color(0xFFD8D0C0)));
    final head = Offset(p.center.dx, p.top + p.height * 0.38);
    c.drawCircle(head, p.width * 0.18, fill(kSkin));
    if (kid) {
      c.drawArc(Rect.fromCircle(center: head.translate(0, -2), radius: p.width * 0.19), pi, pi, true, fill(const Color(0xFF1A1412)));
      c.drawRect(Rect.fromLTWH(p.left + p.width * 0.2, head.dy + p.width * 0.18, p.width * 0.6, p.bottom - head.dy), fill(const Color(0xFFF2F2F0)));
    } else {
      c.drawPath(Path()
        ..moveTo(head.dx - p.width * 0.3, head.dy + p.width * 0.1)
        ..quadraticBezierTo(head.dx, head.dy - p.width * 0.42, head.dx + p.width * 0.3, head.dy + p.width * 0.1)
        ..lineTo(head.dx + p.width * 0.36, p.bottom)
        ..lineTo(head.dx - p.width * 0.36, p.bottom)
        ..close(), fill(const Color(0xFF6A8A7A)));
      c.drawCircle(head.translate(0, 2), p.width * 0.15, fill(kSkin));
    }
  }
  // The dried jasmine garland across the frames.
  final path = Path()..moveTo(-184, -238);
  path.quadraticBezierTo(-138, -196, -92, -228);
  c.drawPath(path, stroke(const Color(0xFFB8A878), 2));
  for (var k = 0; k < 10; k++) {
    final u = k / 9;
    final x = -184 + 92 * u;
    final y = -238 + (1 - u) * u * 4 * 22 + u * 10;
    c.drawCircle(Offset(x, y), 3, fill(const Color(0xFFE8DCB8)));
  }
}

void _kitchenShelf(Canvas c) {
  shelf(c, const Rect.fromLTRB(100, -208, 182, -200), color: const Color(0xFF9A948A));
  // The kettle, and one mug.
  final k = Path()
    ..moveTo(112, -208)
    ..lineTo(116, -252)
    ..quadraticBezierTo(132, -262, 148, -252)
    ..lineTo(152, -208)
    ..close();
  c.drawPath(k, Paint()..shader = Gradient.linear(const Offset(112, 0), const Offset(152, 0), const [Color(0xFFD8DCDE), Color(0xFF7A8086)]));
  c.drawArc(const Rect.fromLTRB(118, -268, 146, -248), pi, pi, false, stroke(const Color(0xFF2A2A2E), 3));
  c.drawLine(const Offset(112, -236), const Offset(102, -246), stroke(const Color(0xFFB8BCC0), 4));
  c.drawRect(const Rect.fromLTRB(160, -226, 174, -208), fill(const Color(0xFFE8E4DC)));
  c.drawArc(const Rect.fromLTRB(170, -222, 180, -212), -pi / 2, pi, false, stroke(const Color(0xFFE8E4DC), 2));
}

void _desk(Canvas c) {
  const top = Rect.fromLTRB(-56, -66, 168, -56);
  for (final x in [-48.0, 156.0]) {
    c.drawRect(Rect.fromLTWH(x, -56, 6, 30), fill(const Color(0xFF3A3A3C)));
  }
  contactShadow(c, const Rect.fromLTRB(-56, -36, 168, -24), opacity: 0.4);
  shadedRect(c, top, const Color(0xFF6A5A48), light: Alignment.topCenter);
  // The file: an empty cardboard folder, "3 CARS" in marker.
  c.save();
  c.translate(14, -84);
  c.rotate(-0.06);
  c.drawRect(const Rect.fromLTRB(-46, -18, 46, 20), fill(const Color(0x55000000)));
  c.drawRect(const Rect.fromLTRB(-48, -22, 44, 16), fill(const Color(0xFFC8A870)));
  c.drawRect(const Rect.fromLTRB(-44, -18, 0, 12), fill(const Color(0xFFF2ECDC)));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(6 + k * 10.0, -10), Offset(12 + k * 10.0, 2), stroke(const Color(0xFF1A1A2A), 2.4));
  }
  c.restore();
  // The police evidence marker where page 1 lay.
  final m = Path()
    ..moveTo(104, -60)
    ..lineTo(136, -60)
    ..lineTo(128, -98)
    ..lineTo(112, -98)
    ..close();
  c.drawPath(m, Paint()..shader = Gradient.linear(const Offset(104, 0), const Offset(136, 0), const [Color(0xFFF8D83A), Color(0xFFC8A010)]));
  c.drawRect(const Rect.fromLTRB(114, -84, 126, -72), fill(const Color(0xFF1A1A1A)));
}

void _cupboard(Canvas c) {
  // The cupboard, door open, and the red toolbox the police never opened.
  const box = Rect.fromLTRB(-192, 30, -64, 136);
  contactShadow(c, box, opacity: 0.5);
  shadedRect(c, box, const Color(0xFF5A5048));
  c.drawRect(box.deflate(6), fill(const Color(0xFF2A2420)));
  c.drawPath(Path()
    ..moveTo(-64, 30)
    ..lineTo(-36, 40)
    ..lineTo(-36, 128)
    ..lineTo(-64, 136)
    ..close(), fill(const Color(0xFF6A5E54)));
  const tb = Rect.fromLTRB(-178, 82, -88, 126);
  shadedRect(c, tb, const Color(0xFFC83A2A), radius: 3);
  c.drawRect(const Rect.fromLTRB(-178, 90, -88, 94), fill(const Color(0xFF8A2018)));
  c.drawLine(const Offset(-150, 82), const Offset(-150, 70), stroke(const Color(0xFF3A3A3C), 3));
  c.drawLine(const Offset(-150, 70), const Offset(-116, 70), stroke(const Color(0xFF3A3A3C), 3));
  c.drawLine(const Offset(-116, 70), const Offset(-116, 82), stroke(const Color(0xFF3A3A3C), 3));
  // The open tray: spanners in a row, one slot empty.
  const tray = Rect.fromLTRB(-182, 44, -84, 64);
  c.drawRect(tray, fill(const Color(0xFF3A2A24)));
  for (var k = 0; k < 7; k++) {
    if (k == 4) continue;
    final x = tray.left + 8 + k * 13.0;
    c.drawLine(Offset(x, tray.top + 3), Offset(x, tray.bottom - 3), stroke(const Color(0xFFC0C6CA), 3 + k * 0.3));
  }
  // The receipt, fallen from the lid.
  paper(c, const Rect.fromLTRB(-30, 70, 22, 98), turn: 0.18, color: const Color(0xFFF4F0E4), seed: 41);
}

void _laptop(Canvas c) {
  // His old laptop on a cardboard box, still on battery.
  const boxR = Rect.fromLTRB(78, 70, 184, 108);
  contactShadow(c, boxR, opacity: 0.5);
  shadedRect(c, boxR, const Color(0xFF9A7A50));
  c.drawLine(const Offset(78, 80), const Offset(184, 80), stroke(const Color(0x55000000), 1));
  const scr = Rect.fromLTRB(96, 28, 166, 66);
  c.drawPath(Path()
    ..moveTo(88, 70)
    ..lineTo(174, 70)
    ..lineTo(168, 64)
    ..lineTo(94, 64)
    ..close(), fill(const Color(0xFF3A3C40)));
  shadedRect(c, scr.inflate(3), const Color(0xFF2A2C30), radius: 2);
  c.drawRect(scr, Paint()..shader = Gradient.linear(scr.topLeft, scr.bottomRight, const [Color(0xFFDDE8F8), Color(0xFF9AB8E0)]));
  for (var k = 0; k < 6; k++) {
    c.drawRect(Rect.fromLTWH(scr.left + 4, scr.top + 4 + k * 5.6, scr.width - 8, 3.4), fill(k.isEven ? const Color(0xFF6A8AB8) : const Color(0xFF8AA8D0)));
  }
}
