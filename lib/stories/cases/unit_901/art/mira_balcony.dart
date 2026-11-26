import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Kak Mira's balcony: Cheras at night beyond a steel railing, a washing
/// line with Aleya's school blouses and a nurse's cardigan, chilli plants
/// in old paint tins, and, tucked behind them, a scorched biscuit tin.

const double _floorTop = -50;

void paintMiraBalcony(Canvas c, Rect v, double t) {
  cityView(c, Rect.fromLTRB(v.left, v.top, v.right, _floorTop), t, 'u9_balcony_city', top: const Color(0xFF121A34), low: const Color(0xFF5A4A5A));
  floorPlane(c, v, _floorTop, 'u9_balcony_floor', tiles(base: const Color(0xFFB89A80), size: 60), depth: 260);
  // The block's wall on either side, and the railing.
  c.drawRect(Rect.fromLTRB(v.left, v.top, v.left + 20, _floorTop), fill(const Color(0xFFCCC6B8)));
  c.drawRect(Rect.fromLTRB(v.right - 20, v.top, v.right, _floorTop), fill(const Color(0xFFB8B2A4)));
  shadedRect(c, Rect.fromLTRB(v.left, -170, v.right, -162), const Color(0xFFB8BCC0), light: Alignment.topCenter);
  for (var x = v.left + 10; x < v.right; x += 22) {
    c.drawRect(Rect.fromLTWH(x, -162, 3, _floorTop + 162), fill(const Color(0xFF8A9096)));
  }
  c.drawRect(Rect.fromLTRB(v.left, _floorTop - 6, v.right, _floorTop), fill(const Color(0xFF6A6E72)));
  _washing(c, t);
  _tin(c, t);
  _chillies(c);
  roomLight(c, v, const Offset(0, -200), 600, tint: const Color(0xFFB8C8E8), strength: 0.4);
  finish(c, v, strength: 0.45);
}

void _washing(Canvas c, double t) {
  final line = Path()
    ..moveTo(10, -238)
    ..quadraticBezierTo(104, -222, 200, -238);
  c.drawPath(line, stroke(const Color(0xFFD8D8D8), 1.4));
  const items = [
    (24.0, 30.0, 52.0, Color(0xFFF2F2F0)),
    (62.0, 30.0, 52.0, Color(0xFFF2F2F0)),
    (102.0, 42.0, 66.0, Color(0xFFE8E4F2)),
    (152.0, 28.0, 40.0, Color(0xFF3A6AA8)),
  ];
  for (var i = 0; i < items.length; i++) {
    final (x, w, h, col) = items[i];
    final top = -234 + 4 * sin((x - 10) / 190 * pi);
    final sway = sin(t * 1.1 + i) * 2;
    c.drawPath(Path()
      ..moveTo(x, top)
      ..lineTo(x + w, top)
      ..lineTo(x + w + sway, top + h)
      ..lineTo(x + sway, top + h)
      ..close(), Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + w, 0), [col, darken(col, 0.15)]));
    for (final px in [x + 3, x + w - 5]) {
      c.drawRect(Rect.fromLTWH(px, top - 4, 3, 7), fill(const Color(0xFFE84A8A)));
    }
  }
}

void _tin(Canvas c, double t) {
  // A biscuit tin, black inside, ash and one corner of paper.
  const r = Rect.fromLTRB(-20, -82, 54, -40);
  contactShadow(c, r, opacity: 0.5);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, const [Color(0xFF8A2A2A), Color(0xFF4A1A1A)]));
  for (var k = 0; k < 3; k++) {
    c.drawRect(Rect.fromLTWH(r.left, r.top + 10 + k * 10.0, r.width, 3), fill(const Color(0x66E8C060)));
  }
  c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + 10), Paint()..shader = Gradient.linear(Offset(0, r.top), Offset(0, r.top + 10), const [Color(0xFF3A3A3A), Color(0xFF1A1A1A)]));
  c.drawOval(Rect.fromLTRB(r.left + 4, r.top - 6, r.right - 4, r.top + 8), fill(const Color(0xFF141414)));
  for (var k = 0; k < 8; k++) {
    c.drawCircle(Offset(r.left + 10 + hash(k) * 52, r.top - 1 + hash(k + 9) * 6), 2 + hash(k + 3) * 2, fill(const Color(0xFF5A5652)));
  }
  final scrap = Path()
    ..moveTo(18, -88)
    ..lineTo(40, -84)
    ..lineTo(36, -74)
    ..lineTo(24, -72)
    ..close();
  c.drawPath(scrap, fill(const Color(0xFFE8DCC0)));
  c.drawPath(scrap, stroke(const Color(0xFF3A2A1A), 1.2));
  c.drawLine(const Offset(22, -80), const Offset(34, -79), stroke(const Color(0xFF2A2A4A), 1.4));
  // The lid, scorched, leaning against the railing.
  c.drawOval(const Rect.fromLTRB(56, -96, 78, -40), fill(const Color(0xFF6A2222)));
}

void _chillies(Canvas c) {
  for (var k = 0; k < 3; k++) {
    final pot = Rect.fromLTWH(-186 + k * 42.0, 96 - (k == 1 ? 12 : 0), 34, 34);
    plant(c, pot, potColor: const [Color(0xFF8A9AA8), Color(0xFFC8A060), Color(0xFF6A8AA0)][k], leaf: const Color(0xFF3A7A2A), seed: 70 + k * 9, height: 56);
    for (var j = 0; j < 4; j++) {
      final p = Offset(pot.center.dx - 12 + hash(k * 5 + j) * 24, pot.top - 14 - hash(k * 7 + j) * 30);
      c.drawPath(Path()
        ..moveTo(p.dx, p.dy)
        ..quadraticBezierTo(p.dx + 4, p.dy + 6, p.dx + 1, p.dy + 12)
        ..quadraticBezierTo(p.dx - 2, p.dy + 6, p.dx, p.dy), fill(const Color(0xFFE83A2A)));
    }
  }
}
