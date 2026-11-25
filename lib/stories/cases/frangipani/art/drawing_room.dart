import 'dart:math';
import 'dart:ui';

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Drawing Room: the stone fireplace with its dying embers and the key
/// log on the mantel, a landscape above, the tall window, and five
/// armchairs in a half circle on the rug.

const Rect _win = Rect.fromLTWH(120, -280, 80, 150);
const Offset _embers = Offset(0, 104);

void paintDrawingRoom(Canvas c, Rect v, double t) {
  shell(c, v, 'drawing_room', wall: const Color(0xFF5A3E50), pattern: WallPattern.damask);
  roomLight(c, v, _embers, 460, tint: const Color(0xFFFF9050), strength: 0.6);
  window(c, _win, t, rows: 4);
  drapes(c, _win, const Color(0xFF3A2440), t);
  giltFrame(c, const Rect.fromLTWH(-66, -250, 132, 92), _landscape);
  _fireplace(c, t);
  _rug(c);
  _chairs(c);
  finish(c, v);
}

void glowDrawingRoom(Canvas c, Rect v, double t) {
  final k = 0.9 + 0.1 * sin(t * 3.3) * sin(t * 1.7);
  lampGlow(c, _embers, 120 * k, const Color(0xFFE0602A));
  for (var i = 0; i < 6; i++) {
    final a = 0.5 + 0.4 * sin(t * 4 + i * 1.3);
    c.drawCircle(Offset(-40 + i * 16.0, 108), 4, fill(Color.fromRGBO(255, 120, 50, a)));
  }
  windowGlow(c, _win, t, rows: 4, shaftLean: 0);
  lightningWash(c, v, t);
}

void _landscape(Canvas c, Rect r) {
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF6A7A80), Color(0xFFB8A880)]));
  final hills = Path()
    ..moveTo(r.left, r.bottom - 30)
    ..quadraticBezierTo(r.left + 40, r.bottom - 58, r.left + 80, r.bottom - 36)
    ..quadraticBezierTo(r.left + 110, r.bottom - 50, r.right, r.bottom - 34)
    ..lineTo(r.right, r.bottom)
    ..lineTo(r.left, r.bottom)
    ..close();
  c.drawPath(hills, fill(const Color(0xFF3E5038)));
  c.drawRect(Rect.fromLTWH(r.left, r.bottom - 16, r.width, 16), fill(const Color(0xFF5A6A3A)));
  for (var i = 0; i < 9; i++) {
    final x = r.left + 8 + i * 14.0;
    c.drawCircle(Offset(x, r.bottom - 24), 5, fill(const Color(0xFF2A3A24)));
  }
  c.drawRect(r, fill(const Color(0x22402010)));
}

void _fireplace(Canvas c, double t) {
  const stone = Color(0xFF8A7A6C);
  wallShadow(c, const Rect.fromLTRB(-100, -56, 100, 120), dx: 5, dy: 0);
  shadedRect(c, const Rect.fromLTRB(-100, -56, 100, 120), stone);
  // Fluted pilasters.
  for (final x in [-96.0, 68.0]) {
    shadedRect(c, Rect.fromLTWH(x, -50, 28, 170), lighten(stone, 0.06));
    for (var k = 0; k < 3; k++) {
      c.drawLine(Offset(x + 7 + k * 7.0, -40), Offset(x + 7 + k * 7.0, 110), stroke(darken(stone, 0.3), 1.2));
    }
  }
  // Lintel with a keystone.
  shadedRect(c, const Rect.fromLTRB(-70, -10, 70, 8), lighten(stone, 0.1));
  shadedRect(c, const Rect.fromLTRB(-10, -14, 10, 10), lighten(stone, 0.15));
  // Firebox: soot-black brick, the grate, ash and dying coals.
  const box = Rect.fromLTWH(-60, 10, 120, 110);
  c.drawRect(box, Paint()..shader = Gradient.linear(box.topCenter, box.bottomCenter, const [Color(0xFF0A0605), Color(0xFF241410)]));
  final brick = stroke(const Color(0x40603020), 1);
  for (var y = 20.0; y < 100; y += 10) {
    c.drawLine(Offset(box.left, y), Offset(box.right, y), brick);
    for (var x = box.left + ((y ~/ 10).isEven ? 0 : 10); x < box.right; x += 20) {
      c.drawLine(Offset(x, y), Offset(x, y + 10), brick);
    }
  }
  c.drawOval(const Rect.fromLTRB(-50, 98, 50, 118), fill(const Color(0xFF3A3430)));
  for (var i = 0; i < 6; i++) {
    final glow = 0.5 + 0.35 * sin(t * 4 + i * 1.3);
    c.drawCircle(Offset(-40 + i * 16.0, 108), 5.5, fill(Color.fromRGBO(224, 90, 40, glow)));
    c.drawCircle(Offset(-40 + i * 16.0, 107), 2.5, fill(Color.fromRGBO(255, 190, 90, glow)));
  }
  // Paper scraps curling in the grate.
  for (var i = 0; i < 3; i++) {
    final p = Offset(-22 + i * 20.0, 100 + (i.isEven ? 0 : 3));
    c.drawPath(Path()
      ..moveTo(p.dx - 6, p.dy)
      ..quadraticBezierTo(p.dx, p.dy - 7, p.dx + 6, p.dy - 1)
      ..lineTo(p.dx + 2, p.dy + 2)
      ..close(), fill(const Color(0xFFD8CCB0)));
    c.drawLine(Offset(p.dx - 6, p.dy), Offset(p.dx + 2, p.dy + 2), stroke(const Color(0xFF2A1A10), 1.2));
  }
  final bar = stroke(const Color(0xFF1A1A1A), 3);
  c.drawLine(const Offset(-48, 96), const Offset(48, 96), bar);
  for (var x = -44.0; x <= 44; x += 11) {
    c.drawLine(Offset(x, 96), Offset(x, 114), stroke(const Color(0xFF1A1A1A), 2));
  }
  // Hearth slab.
  shadedRect(c, const Rect.fromLTRB(-112, 118, 112, 132), darken(stone, 0.1));
  // Mantel shelf: a clock, the key log and the hook of keys.
  c.drawRect(const Rect.fromLTRB(-106, -56, 106, -50), fill(const Color(0x55000000)));
  shadedRect(c, const Rect.fromLTRB(-108, -64, 108, -54), kTeak);
  carvedEdge(c, -108, 108, -54, kTeak);
  shadedRect(c, const Rect.fromLTRB(-84, -84, -62, -64), kTeakDark, radius: 3);
  c.drawCircle(const Offset(-73, -76), 6, fill(const Color(0xFFEDE4D3)));
  c.drawLine(const Offset(-73, -76), const Offset(-73, -80), stroke(const Color(0xFF1A1A1A), 1));
  final book = Path()
    ..moveTo(-38, -72)
    ..lineTo(-8, -76)
    ..lineTo(22, -72)
    ..lineTo(22, -64)
    ..lineTo(-38, -64)
    ..close();
  c.drawPath(book, fill(const Color(0xFFEDE4CC)));
  c.drawLine(const Offset(-8, -76), const Offset(-8, -64), stroke(const Color(0xFF8A7A5A), 1));
  for (var k = 0; k < 3; k++) {
    c.drawLine(Offset(-34, -70 + k * 2.0), Offset(-12, -70 + k * 2.0), stroke(const Color(0x995A4A3A), 0.6));
    c.drawLine(Offset(-4, -70 + k * 2.0), Offset(18, -70 + k * 2.0), stroke(const Color(0x995A4A3A), 0.6));
  }
  c.drawRect(const Rect.fromLTRB(-40, -65, 24, -63), fill(const Color(0xFF6A2418)));
  brass(c, const Offset(46, -80), 2);
  for (var k = 0; k < 3; k++) {
    c.drawLine(const Offset(46, -80), Offset(42 + k * 4.0, -68), stroke(kBrass, 1.4));
  }
  candle(c, const Offset(80, -64), t, 7, height: 10);
}

void _rug(Canvas c) {
  onFloor(c, const [Offset(-190, 168), Offset(190, 168), Offset(300, 380), Offset(-300, 380)], 200, 100, (c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 200, 100), fill(const Color(0xFF3A2A4A)));
    c.drawRect(const Rect.fromLTWH(5, 5, 190, 90), stroke(const Color(0xFF8A6A3A), 4));
    c.drawOval(const Rect.fromLTWH(60, 25, 80, 50), stroke(const Color(0xFF8A6A3A), 2));
    c.drawOval(const Rect.fromLTWH(80, 38, 40, 24), fill(const Color(0xFF6A2A30)));
  });
}

void _chairs(Canvas c) {
  const ys = [190.0, 206.0, 218.0, 206.0, 190.0];
  for (var i = 0; i < 5; i++) {
    _armchair(c, Offset(-170 + i * 85.0, ys[i]));
  }
}

void _armchair(Canvas c, Offset at) {
  const wood = Color(0xFF5A3620);
  const velvet = Color(0xFF7A2634);
  final x = at.dx, y = at.dy;
  contactShadow(c, Rect.fromLTRB(x - 32, y + 40, x + 32, y + 70), opacity: 0.55);
  leg(c, x - 24, y + 50, y + 70, wood, w: 5);
  leg(c, x + 24, y + 50, y + 70, wood, w: 5);
  final back = Rect.fromLTRB(x - 26, y, x + 26, y + 42);
  c.drawRRect(RRect.fromRectAndCorners(back, topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: const Radius.circular(3), bottomRight: const Radius.circular(3)), fill(wood));
  final pad = back.deflate(4);
  c.drawRRect(
    RRect.fromRectAndCorners(pad, topLeft: const Radius.circular(15), topRight: const Radius.circular(15)),
    Paint()..shader = Gradient.radial(pad.center.translate(-6, -8), 34, [lighten(velvet, 0.15), darken(velvet, 0.35)]),
  );
  for (final b in [Offset(x - 8, y + 16), Offset(x + 8, y + 16), Offset(x, y + 27)]) {
    c.drawCircle(b, 1.5, fill(darken(velvet, 0.5)));
  }
  shadedRect(c, Rect.fromLTRB(x - 25, y + 38, x + 25, y + 52), velvet, radius: 4);
  for (final s in [-1.0, 1.0]) {
    shadedRect(c, Rect.fromLTRB(x + s * 30 - 4, y + 24, x + s * 30 + 4, y + 54), wood, radius: 3);
    brass(c, Offset(x + s * 30, y + 24), 2.5);
  }
}
