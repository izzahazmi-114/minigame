import 'dart:math';
import 'dart:ui';

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Garden in the storm: the great banyan and its hanging roots, the
/// house's two lit windows, the muddy path full of prints, the frangipani
/// tree and the iron gate. Rain over everything; lightning in the sky.

const Offset _moon = Offset(-150, -320);

void paintGarden(Canvas c, Rect v, double t) {
  final f = flash(t);
  // Storm sky and clouds.
  final sky = Rect.fromLTRB(v.left, v.top, v.right, 60);
  c.drawRect(
    sky,
    Paint()
      ..shader = Gradient.linear(sky.topCenter, sky.bottomCenter, [
        Color.lerp(const Color(0xFF101828), const Color(0xFF8A9CB8), f)!,
        Color.lerp(const Color(0xFF34445A), const Color(0xFFB8C8DC), f)!,
      ]),
  );
  for (var i = 0; i < 7; i++) {
    final cx = v.left + hash(i + 1000) * v.width;
    final cy = v.top + 30 + hash(i + 1010) * 220;
    c.drawOval(Rect.fromCenter(center: Offset(cx + sin(t * 0.05 + i) * 6, cy), width: 180 + hash(i + 1020) * 160, height: 40 + hash(i + 1030) * 30),
        fill(Color.lerp(const Color(0x30485870), const Color(0x60E0E8F4), f)!));
  }
  // Distant tree line on the horizon.
  final line = Path()..moveTo(v.left, 60);
  for (var x = v.left; x <= v.right + 30; x += 30) {
    line.quadraticBezierTo(x + 15, 30 + hash(x.toInt() + 2000) * 14, x + 30, 44 + hash(x.toInt() + 2100) * 10);
  }
  line
    ..lineTo(v.right, 60)
    ..close();
  c.drawPath(line, fill(const Color(0xFF0C140E)));
  // The rise the house stands on.
  final rise = Path()
    ..moveTo(v.left, 60)
    ..lineTo(v.left, -32)
    ..lineTo(-70, -32)
    ..quadraticBezierTo(-30, -30, 20, 60)
    ..close();
  c.drawPath(rise, Paint()..shader = Gradient.linear(const Offset(0, -32), const Offset(0, 60), const [Color(0xFF16201A), Color(0xFF1A2618)]));
  _house(c);
  // Wet lawn.
  final ground = Rect.fromLTRB(v.left, 56, v.right, v.bottom);
  c.drawRect(ground, Paint()..shader = Gradient.linear(ground.topCenter, ground.bottomCenter, const [Color(0xFF1A2618), Color(0xFF2C3A26)]));
  final blade = stroke(const Color(0xFF3E5232), 1.2);
  for (var i = 0; i < 90; i++) {
    final x = v.left + hash(i + 3000) * v.width;
    final y = 70 + hash(i + 3100) * (v.bottom - 70);
    final h = 4 + (y - 60) / 40;
    c.drawLine(Offset(x, y), Offset(x + (hash(i + 3200) - 0.5) * 4, y - h), blade);
  }
  _path(c, v, f);
  _frangipani(c);
  _gate(c, v);
  _banyan(c, v, t);
  roomLight(c, v, const Offset(0, -100), 560, tint: kMoon, strength: 0.5);
  // Rain over everything.
  final rain = stroke(const Color(0x55A9C1D6), 1.1);
  for (var i = 0; i < 60; i++) {
    final x = v.left + hash(i + 4000) * v.width;
    final y = v.top + ((hash(i + 4100) * v.height + t * (480 + hash(i) * 120)) % v.height);
    c.drawLine(Offset(x, y), Offset(x - 4, y + 16), rain);
  }
  finish(c, v);
}

void glowGarden(Canvas c, Rect v, double t) {
  // A moon smothered in cloud, so the banyan stands out against the sky.
  lampGlow(c, _moon, 150, const Color(0xFF3A4C66));
  c.drawCircle(_moon, 13, fill(const Color(0x55D8E0EC)));
  c.drawOval(Rect.fromCenter(center: _moon.translate(6, 6), width: 70, height: 16), fill(const Color(0x66202A38)));
  for (final w in const [Rect.fromLTWH(-188, -90, 22, 26), Rect.fromLTWH(-146, -90, 22, 26)]) {
    lampGlow(c, w.center, 40, const Color(0xFFB07A30));
    c.drawRect(w, fill(const Color(0x88FFC46B)));
  }
  final f = flash(t);
  if (f > 0) {
    // The bolt, and the whole garden lit pale for an instant.
    if (f > 0.5) {
      final bolt = Path()..moveTo(-140, v.top);
      const pts = [Offset(-150, -340), Offset(-128, -300), Offset(-146, -250), Offset(-124, -200), Offset(-136, -150)];
      for (final p in pts) {
        bolt.lineTo(p.dx, max(p.dy, v.top));
      }
      c.drawPath(bolt, stroke(Color.fromRGBO(200, 220, 255, 0.5 * f), 7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      c.drawPath(bolt, stroke(Color.fromRGBO(245, 250, 255, f), 2));
    }
    lightningWash(c, v, t, strength: 0.35);
  }
}

void _house(Canvas c) {
  // The house far off across the lawn, two windows still lit by lamps.
  final roof = Path()
    ..moveTo(-222, -100)
    ..lineTo(-190, -128)
    ..lineTo(-90, -128)
    ..lineTo(-62, -100)
    ..close();
  c.drawPath(roof, fill(const Color(0xFF221A18)));
  c.drawRect(const Rect.fromLTRB(-206, -100, -78, -30), fill(const Color(0xFF1C1816)));
  c.drawRect(const Rect.fromLTRB(-206, -100, -78, -96), fill(const Color(0x33000000)));
  for (final w in const [Rect.fromLTWH(-188, -90, 22, 26), Rect.fromLTWH(-146, -90, 22, 26)]) {
    c.drawRect(w.inflate(2), fill(const Color(0xFF0E0A08)));
    c.drawRect(w, fill(const Color(0xFF8A6430)));
    c.drawLine(w.topCenter, w.bottomCenter, stroke(const Color(0xFF2A1A10), 1.5));
  }
  c.drawRect(const Rect.fromLTRB(-110, -70, -92, -30), fill(const Color(0xFF0E0A08)));
  for (var k = 0; k < 3; k++) {
    c.drawRect(Rect.fromLTRB(-116 + k * 2.0, -30 + k * 4.0, -86 - k * 2.0, -26 + k * 4.0), fill(const Color(0xFF2A2420)));
  }
}

void _path(Canvas c, Rect v, double f) {
  final path = Path()
    ..moveTo(-80, v.bottom)
    ..lineTo(80, v.bottom)
    ..lineTo(20, 60)
    ..lineTo(-12, 60)
    ..close();
  c.drawPath(path, Paint()..shader = Gradient.linear(const Offset(0, 60), Offset(0, v.bottom), const [Color(0xFF3A3226), Color(0xFF54462F)]));
  // Puddles holding the sky.
  for (final p in const [Rect.fromLTWH(-30, 250, 46, 12), Rect.fromLTWH(6, 160, 30, 8), Rect.fromLTWH(-20, 90, 22, 5)]) {
    c.drawOval(p, fill(Color.lerp(const Color(0xFF2A3644), const Color(0xFFB8C8DC), f)!));
    c.drawLine(p.centerLeft.translate(6, -1), p.center.translate(4, -1), stroke(const Color(0x55E0E8F0), 1));
  }
  // Three trails of shoe prints crossing the mud.
  void print(Offset at, double s, double turn, Color col) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 7 * s, height: 11 * s), fill(col));
    c.drawOval(Rect.fromCenter(center: Offset(0, 9 * s), width: 6 * s, height: 5 * s), fill(col));
    c.restore();
  }

  for (var k = 0; k < 6; k++) {
    final y = 120 + k * 20.0;
    print(Offset(-30 + (k.isEven ? 0 : 9), y), 1 + (y - 110) / 260, -0.15, const Color(0xFF1E1810));
    print(Offset(18 + (k.isEven ? 0 : -8), y + 8), 1.1 + (y - 110) / 240, 0.25, const Color(0xFF261E14));
    if (k.isOdd) print(Offset(-6 + k * 3.0, y + 4), 0.9 + (y - 110) / 280, 0.05, const Color(0xFF16120C));
  }
}

void _frangipani(Canvas c) {
  // A small twisted tree, the only one in the garden; one bare branch.
  final bark = stroke(const Color(0xFF6A5A4A), 6);
  c.drawLine(const Offset(-160, 60), const Offset(-162, 22), bark);
  final branch = stroke(const Color(0xFF6A5A4A), 3.5);
  const tips = [Offset(-190, -8), Offset(-172, -14), Offset(-146, -12), Offset(-128, 2)];
  for (final tip in tips) {
    c.drawPath(Path()
      ..moveTo(-162, 22)
      ..quadraticBezierTo((tip.dx - 162) / 2, 18, tip.dx, tip.dy), branch);
  }
  c.drawLine(const Offset(-162, 22), const Offset(-200, 4), stroke(const Color(0xFF6A5A4A), 2.5));
  for (var i = 1; i < tips.length; i++) {
    final tip = tips[i];
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * pi / 5 + i;
      c.save();
      c.translate(tip.dx, tip.dy);
      c.rotate(a);
      c.drawOval(const Rect.fromLTRB(2, -3, 18, 3), fill(const Color(0xFF2E5A2A)));
      c.restore();
    }
    frangipaniFlower(c, tip.translate(-4, -2), 5, i * 0.7);
    frangipaniFlower(c, tip.translate(5, 3), 4.5, i * 1.3);
  }
  contactShadow(c, const Rect.fromLTRB(-180, 40, -140, 60), opacity: 0.5);
}

void _gate(Canvas c, Rect v) {
  // A low garden wall, the stone pillar, and the wrought-iron gate.
  shadedRect(c, Rect.fromLTRB(v.left, 240, -200, 292), const Color(0xFF34322C));
  shadedRect(c, const Rect.fromLTRB(-116, 190, -98, 292), const Color(0xFF5A5850));
  shadedRect(c, const Rect.fromLTRB(-120, 184, -94, 192), const Color(0xFF6A6860));
  final iron = stroke(const Color(0xFF16161A), 2.5);
  for (var x = -198.0; x < -118; x += 11) {
    c.drawLine(Offset(x, 208), Offset(x, 290), iron);
    c.drawPath(Path()
      ..moveTo(x - 3, 210)
      ..lineTo(x, 202)
      ..lineTo(x + 3, 210)
      ..close(), fill(const Color(0xFF16161A)));
  }
  c.drawLine(const Offset(-200, 222), const Offset(-118, 222), iron);
  c.drawLine(const Offset(-200, 278), const Offset(-118, 278), iron);
  c.drawArc(const Rect.fromLTRB(-176, 226, -142, 250), pi, pi, false, stroke(const Color(0xFF16161A), 2));
  // Two kinds of cigarette butts in the mud.
  for (final b in const [Offset(-176, 286), Offset(-160, 289), Offset(-140, 285)]) {
    c.drawLine(b, b.translate(6, -1), stroke(const Color(0xFFE8E0D0), 2));
    c.drawLine(b.translate(4, -0.7), b.translate(6, -1), stroke(b.dx < -150 ? const Color(0xFFC08040) : const Color(0xFFE8E0D0), 2));
  }
}

void _banyan(Canvas c, Rect v, double t) {
  // Canopy: a ragged dark mass of leaf clusters, rimmed by the moon.
  for (var i = 0; i < 70; i++) {
    final cx = -76 + hash(i + 5000) * 330;
    final cy = -380 + hash(i + 5100) * 200;
    final r = 16 + hash(i + 5200) * 22;
    c.drawCircle(Offset(cx - r * 0.25, cy - r * 0.3), r, fill(const Color(0x1E8AA0B8)));
    c.drawCircle(Offset(cx, cy), r, fill(Color.lerp(const Color(0xFF0C1610), const Color(0xFF182A1C), hash(i + 5300))!));
  }
  // Great limbs reaching into the dark.
  final limb = Paint()..color = const Color(0xFF2E2418)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
  for (final l in const [[Offset(80, -196), Offset(60, -270), Offset(40, -320)], [Offset(110, -196), Offset(130, -280), Offset(180, -330)], [Offset(120, -200), Offset(160, -240), Offset(188, -250)], [Offset(90, -200), Offset(96, -290), Offset(100, -336)]]) {
    c.drawPath(Path()
      ..moveTo(l[0].dx, l[0].dy)
      ..quadraticBezierTo(l[1].dx, l[1].dy, l[2].dx, l[2].dy), limb..strokeWidth = 7);
  }
  // Trunk with buttress roots and bark.
  final trunk = Path()
    ..moveTo(36, 82)
    ..quadraticBezierTo(62, 60, 66, -10)
    ..lineTo(70, -204)
    ..lineTo(122, -204)
    ..lineTo(126, -10)
    ..quadraticBezierTo(130, 60, 156, 82)
    ..close();
  c.drawPath(trunk, Paint()..shader = Gradient.linear(const Offset(40, 0), const Offset(150, 0), const [Color(0xFF4A3A28), Color(0xFF2E2418), Color(0xFF1A140E)], const [0, 0.5, 1]));
  final barkLine = stroke(const Color(0x55120C08), 1.5);
  for (var k = 0; k < 7; k++) {
    final x = 74 + k * 7.0;
    c.drawPath(Path()
      ..moveTo(x, -200)
      ..quadraticBezierTo(x + 3, -60, x - 6 + k * 2.0, 78), barkLine);
  }
  contactShadow(c, const Rect.fromLTRB(30, 60, 160, 84), opacity: 0.6);
  // Hanging aerial roots, swaying.
  for (var i = 0; i < 9; i++) {
    final x = 52.0 + i * 11;
    final end = Offset(x + sin(t * 0.6 + i) * 4, 70 + (i % 3) * 10);
    c.drawPath(Path()
      ..moveTo(x, -180)
      ..quadraticBezierTo(x + 3, -60, end.dx, end.dy), stroke(const Color(0xFF3E3022), 1.8));
  }
}
