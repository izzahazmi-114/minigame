import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Unit 9-05: a busy, kind home. The fridge covered in Aleya's crayon
/// drawings and her school form, two pressed nurse's uniforms on the
/// bedroom door, the balcony door with the city beyond, a sofa with a
/// crocheted throw, and the tea tray on the low table.

const double _wallBottom = -36;

void paintMiraFlat(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'u9_mira_wall', base: const Color(0xFFD8E2D0), pattern: WallPattern.damask);
  floorPlane(c, v, _wallBottom, 'u9_mira_floor', tiles(base: const Color(0xFFD0C4B0), size: 70), depth: 300);
  _balconyDoor(c, t);
  _fridge(c);
  _uniforms(c, t);
  _sofa(c);
  _teaTable(c);
  roomLight(c, v, const Offset(0, -240), 620, tint: const Color(0xFFFFE8C8), strength: 0.34);
  finish(c, v, strength: 0.42);
}

void _balconyDoor(Canvas c, double t) {
  const r = Rect.fromLTRB(-40, -346, 44, -40);
  cityWindow(c, r, t, 'u9_mira_city', top: const Color(0xFF1C2440), low: const Color(0xFF4A4A6A));
  c.drawRect(Rect.fromLTRB(r.left, r.top + r.height * 0.6, r.right, r.top + r.height * 0.6 + 4), fill(const Color(0xFFB8BCC0)));
  // A lace curtain pulled to one side.
  c.drawPath(Path()
    ..moveTo(r.right - 30, r.top)
    ..lineTo(r.right + 8, r.top)
    ..lineTo(r.right + 8, r.bottom)
    ..quadraticBezierTo(r.right - 6, r.center.dy, r.right - 30, r.top), fill(const Color(0xCCF2EEE6)));
}

void _fridge(Canvas c) {
  const f = Rect.fromLTRB(-194, -282, -56, -36);
  contactShadow(c, f, opacity: 0.45);
  shadedRect(c, f, const Color(0xFFE8ECEE), light: Alignment.centerLeft, radius: 6);
  c.drawLine(const Offset(-194, -194), const Offset(-56, -194), stroke(const Color(0xFFB8BCC0), 2));
  c.drawRect(const Rect.fromLTRB(-70, -260, -64, -210), fill(const Color(0xFFB8BCC0)));
  c.drawRect(const Rect.fromLTRB(-70, -180, -64, -120), fill(const Color(0xFFB8BCC0)));
  // Aleya's drawings, held up by magnets.
  const cols = [Color(0xFFE84A4A), Color(0xFF4A8AE8), Color(0xFF4AB04A), Color(0xFFE8B030)];
  for (var k = 0; k < 4; k++) {
    final r = Rect.fromLTWH(-186 + (k % 2) * 58.0, -272 + (k ~/ 2) * 40.0, 52, 36);
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.rotate((hash(k + 4) - 0.5) * 0.2);
    final local = Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height);
    c.drawRect(local.shift(const Offset(1, 2)), fill(const Color(0x33000000)));
    c.drawRect(local, fill(const Color(0xFFFFFDF4)));
    // Crayon scribbles: a figure, a house, a sun.
    c.drawCircle(Offset(-14, -6), 5, stroke(cols[k], 1.6));
    c.drawLine(const Offset(-14, -1), const Offset(-14, 10), stroke(cols[k], 1.6));
    c.drawRect(const Rect.fromLTWH(2, -4, 14, 12), stroke(cols[(k + 1) % 4], 1.6));
    c.drawCircle(const Offset(18, -12), 3, fill(const Color(0xFFF8C83A)));
    c.restore();
    c.drawCircle(Offset(r.center.dx, r.top + 1), 3, fill(cols[(k + 2) % 4]));
  }
  // The school form, lower down.
  paper(c, const Rect.fromLTRB(-184, -104, -86, -46), turn: -0.04, color: const Color(0xFFF8F8F2), seed: 17, ink: const Color(0xFF3A3A5A));
  c.drawRect(const Rect.fromLTRB(-184, -104, -86, -96), fill(const Color(0xFF3A8A5A)));
  c.drawCircle(const Offset(-135, -106), 3.5, fill(const Color(0xFFE84A8A)));
  c.drawPath(Path()
    ..moveTo(-120, -56)
    ..quadraticBezierTo(-110, -64, -100, -54)
    ..quadraticBezierTo(-94, -50, -90, -58), stroke(const Color(0xFF1A2A6A), 1.6));
}

void _uniforms(Canvas c, double t) {
  // The bedroom door, two pressed white uniforms on hangers.
  door(c, const Rect.fromLTRB(60, -300, 176, -36), leaf: const Color(0xFFB8946A));
  for (var k = 0; k < 2; k++) {
    final x = 74 + k * 48.0;
    final sway = sin(t * 0.5 + k) * 1.2;
    c.drawLine(Offset(x + 20, -276), Offset(x + 20, -268), stroke(const Color(0xFF8A8E92), 2));
    c.drawLine(Offset(x + 4, -260), Offset(x + 20, -268), stroke(const Color(0xFF8A8E92), 2));
    c.drawLine(Offset(x + 36, -260), Offset(x + 20, -268), stroke(const Color(0xFF8A8E92), 2));
    final u = Path()
      ..moveTo(x + 2, -262)
      ..lineTo(x + 38, -262)
      ..lineTo(x + 40 + sway, -146)
      ..lineTo(x + sway, -146)
      ..close();
    c.drawPath(u, Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + 40, 0), const [Color(0xFFFFFFFF), Color(0xFFC8D0D8)]));
    c.drawLine(Offset(x + 20, -260), Offset(x + 20 + sway, -150), stroke(const Color(0x22000000), 1));
    c.drawRect(Rect.fromLTWH(x + 26, -240, 8, 6), fill(const Color(0xFF3A6AA8)));
  }
}

void _sofa(Canvas c) {
  const back = Rect.fromLTRB(-206, 0, -40, 44);
  const seat = Rect.fromLTRB(-210, 40, -36, 70);
  contactShadow(c, const Rect.fromLTRB(-210, 80, -36, 92), opacity: 0.45);
  shadedRect(c, back, const Color(0xFF8A5A6A), radius: 8);
  shadedRect(c, seat, const Color(0xFF9A6A7A), light: Alignment.topCenter, radius: 6);
  // A crocheted throw.
  final throwR = const Rect.fromLTRB(-150, 4, -96, 62);
  c.drawRect(throwR, fill(const Color(0xFFE8D8B8)));
  for (var y = throwR.top + 6; y < throwR.bottom; y += 8) {
    for (var x = throwR.left + 6; x < throwR.right; x += 8) {
      c.drawCircle(Offset(x, y), 2, stroke(const Color(0xFFC8A87A), 1));
    }
  }
}

void _teaTable(Canvas c) {
  // A low table: a tray of teh tarik and kuih lapis, Aleya's crayons.
  const top = Rect.fromLTRB(-76, 104, 76, 114);
  for (final x in [-68.0, 64.0]) {
    c.drawRect(Rect.fromLTWH(x, 114, 6, 26), fill(const Color(0xFF5A3A24)));
  }
  contactShadow(c, const Rect.fromLTRB(-76, 132, 76, 144), opacity: 0.4);
  shadedRect(c, top, const Color(0xFF8A5A38), light: Alignment.topCenter);
  final tray = RRect.fromRectAndRadius(const Rect.fromLTRB(-56, 82, 54, 106), const Radius.circular(4));
  c.drawRRect(tray, fill(const Color(0xFFC8A060)));
  for (final x in [-42.0, -18.0]) {
    final g = Rect.fromLTWH(x, 66, 16, 26);
    c.drawRect(g, fill(const Color(0xCCD8A870)));
    c.drawRect(Rect.fromLTWH(x, 66, 16, 7), fill(const Color(0xFFF2E6D0)));
    c.drawRect(g, stroke(const Color(0x66FFFFFF), 1));
  }
  // Kuih lapis: layered pink and white squares on a plate.
  c.drawOval(const Rect.fromLTRB(4, 86, 48, 100), fill(const Color(0xFFF2F2F0)));
  for (var k = 0; k < 3; k++) {
    final b = Rect.fromLTWH(10 + k * 12.0, 78, 10, 12);
    for (var j = 0; j < 4; j++) {
      c.drawRect(Rect.fromLTWH(b.left, b.top + j * 3.0, b.width, 3), fill(j.isEven ? const Color(0xFFE85A8A) : const Color(0xFFF8E8E8)));
    }
  }
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(58 + k * 3.0, 106), Offset(64 + k * 3.0, 96), stroke(const [Color(0xFFE84A4A), Color(0xFF4A8AE8), Color(0xFF4AB04A), Color(0xFFE8B030), Color(0xFF8A4AC8)][k], 2.4));
  }
  paper(c, Rect.fromCenter(center: const Offset(-66, 98), width: 26, height: 18), turn: 0.3, color: const Color(0xFFFFFDF4), seed: 61, ink: const Color(0xFFE84A4A));
}
