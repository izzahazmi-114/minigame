import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Meranti & Co., Bangsar South: a glass wall onto the city at dusk, the
/// pitch on a big screen, the team's desks pushed together with a balloon
/// still tied to Farah's chair, your desk in front with its kopi and sticky
/// note, the comms cabinet by the pillar, and Zafran leaning on the end.

const double _floorTop = -180;

void paintOffice(Canvas c, Rect v, double t) {
  _glassWall(c, v, t);
  floorPlane(c, v, _floorTop, 'u9_office_floor', carpet(), depth: 300);
  _ceiling(c, v);
  _pitchScreen(c);
  _teamDesks(c, t);
  _cabinet(c, t);
  _yourDesk(c, v);
  standing(c, const Rect.fromLTWH(78, 46, 86, 220), top: const Color(0xFF3A5A8A), legs: const Color(0xFF2A2E38), hair: const Color(0xFF141010));
  // His bandaged right hand (on your left as he faces you).
  c.drawCircle(const Offset(93, 163), 6, fill(const Color(0xFFF2EEE6)));
  c.drawLine(const Offset(88, 160), const Offset(98, 166), stroke(const Color(0xFFC8C0B0), 1));
  roomLight(c, v, const Offset(0, -260), 620, tint: const Color(0xFFFFE8C8), strength: 0.3);
  finish(c, v, strength: 0.4);
}

void _glassWall(Canvas c, Rect v, double t) {
  final r = Rect.fromLTRB(v.left, v.top, v.right, _floorTop);
  cityView(c, r, t, 'u9_office_city', top: const Color(0xFF3A3A6A), low: kDusk, towerTone: 0.2);
  // Mullions and a transom: a curtain wall of tall panes.
  for (var x = -200.0; x <= 200; x += 100) {
    c.drawRect(Rect.fromLTWH(x - 3, r.top, 6, r.height), fill(const Color(0xFF9AA0A6)));
  }
  c.drawRect(Rect.fromLTRB(r.left, -298, r.right, -292), fill(const Color(0xFF9AA0A6)));
  c.drawRect(Rect.fromLTRB(r.left, r.bottom - 10, r.right, r.bottom), fill(const Color(0xFF6A7076)));
  // A wash of reflection across the glass.
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0x22FFFFFF), Color(0x00FFFFFF), Color(0x18FFFFFF)], const [0, 0.5, 1]));
}

void _ceiling(Canvas c, Rect v) {
  for (final x in [-120.0, 120.0]) {
    tube(c, Rect.fromCenter(center: Offset(x, v.top + 18), width: 120, height: 7));
  }
}

void _pitchScreen(Canvas c) {
  // The big screen on its stand, the pitch slide still up.
  const s = Rect.fromLTRB(-186, -276, -24, -186);
  c.drawRect(const Rect.fromLTRB(-110, -186, -100, -170), fill(const Color(0xFF2A2C30)));
  c.drawRect(const Rect.fromLTRB(-140, -172, -70, -166), fill(const Color(0xFF2A2C30)));
  shadedRect(c, s.inflate(4), const Color(0xFF1A1C20), radius: 3);
  c.drawRect(s, fill(const Color(0xFFF4F0E6)));
  c.drawRect(Rect.fromLTWH(s.left, s.top, s.width, 14), fill(const Color(0xFF3E8A6A)));
  typeLines(c, Rect.fromLTWH(s.left + 6, s.top + 3, 70, 8), color: const Color(0xFFFFFFFF), step: 8, weight: 2);
  for (var k = 0; k < 3; k++) {
    final y = s.top + 24 + k * 20.0;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.left + 8, y, 46, 14), const Radius.circular(3)), fill(const [Color(0xFFE8B04A), Color(0xFF5A8AC8), Color(0xFF6AAA5A)][k]));
    c.drawLine(Offset(s.left + 58, y + 7), Offset(s.left + 74, y + 7), stroke(const Color(0xFF8A8A8A), 1.5));
    typeLines(c, Rect.fromLTWH(s.left + 78, y + 2, 74, 10), color: const Color(0xFF3A3A40), step: 5, seed: k);
  }
}

void _teamDesks(Canvas c, double t) {
  // Four desks pushed together, monitors back to back.
  const top = Rect.fromLTRB(24, -222, 186, -204);
  for (final x in [34.0, 176.0]) {
    c.drawRect(Rect.fromLTWH(x - 2, -204, 4, 22), fill(const Color(0xFF5A5E62)));
  }
  for (var k = 0; k < 3; k++) {
    final m = Rect.fromLTWH(36 + k * 50.0, -262, 40, 28);
    shadedRect(c, m.inflate(2), const Color(0xFF1E2024), radius: 2);
    c.drawRect(m, fill(Color.lerp(const Color(0xFF3A5A8A), const Color(0xFF8AB0D8), hash(k + 3))!));
    c.drawRect(Rect.fromLTWH(m.center.dx - 2, m.bottom, 4, 8), fill(const Color(0xFF2A2C30)));
  }
  shadedRect(c, top, const Color(0xFFE6E0D4), light: Alignment.topCenter);
  c.drawRect(Rect.fromLTRB(top.left, top.bottom, top.right, top.bottom + 4), fill(const Color(0xFF9A948A)));
  // Chairs, and the balloon tied to Farah's.
  for (final x in [50.0, 110.0, 166.0]) {
    shadedRect(c, Rect.fromLTWH(x - 12, -200, 24, 16), const Color(0xFF2A2C34), radius: 4);
  }
  final sway = sin(t * 0.7) * 4;
  c.drawPath(Path()
    ..moveTo(166, -200)
    ..quadraticBezierTo(170 + sway, -236, 162 + sway, -266), stroke(const Color(0xFFDDDDDD), 1));
  final b = Offset(162 + sway, -278);
  c.drawOval(Rect.fromCenter(center: b, width: 22, height: 26), Paint()..shader = Gradient.radial(b.translate(-4, -5), 16, const [Color(0xFFFF8A8A), Color(0xFFC8303A)]));
  // A paper party popper's streamers on the desk.
  for (var k = 0; k < 6; k++) {
    c.drawLine(Offset(70 + k * 9.0, -214), Offset(76 + k * 9.0, -208), stroke([const Color(0xFFE8C832), const Color(0xFF4AA0E8), const Color(0xFFE85A8A)][k % 3], 1.5));
  }
}

void _cabinet(Canvas c, double t) {
  // The comms cabinet by the pillar: a grey steel box, a router and a
  // switch blinking behind its smoked glass door.
  const r = Rect.fromLTRB(-166, -146, -64, -82);
  contactShadow(c, r, opacity: 0.4);
  shadedRect(c, r, const Color(0xFF6A7076), radius: 2);
  final glass = r.deflate(7);
  c.drawRect(glass, fill(const Color(0xFF1E2228)));
  for (var k = 0; k < 3; k++) {
    final u = Rect.fromLTWH(glass.left + 4, glass.top + 4 + k * 16.0, glass.width - 8, 12);
    c.drawRect(u, fill(const Color(0xFF3A3E44)));
    for (var j = 0; j < 6; j++) {
      led(c, Offset(u.left + 8 + j * 12.0, u.center.dy), const Color(0xFF4AE87A), t, rate: 1.7 + j * 0.3, phase: k * 0.4 + j * 0.2, radius: 0);
    }
  }
  c.drawLine(Offset(glass.right - 6, glass.top + 10), Offset(glass.right - 6, glass.bottom - 10), stroke(const Color(0xFFB8BCC0), 2));
}

void _yourDesk(Canvas c, Rect v) {
  // Your desk, close up: the monitor with Zafran's sticky note, a keyboard,
  // the kopi peng in its plastic cup.
  const topBack = -6.0, topFront = 34.0;
  final desk = Path()
    ..moveTo(-214, topBack)
    ..lineTo(150, topBack)
    ..lineTo(160, topFront)
    ..lineTo(-224, topFront)
    ..close();
  c.drawPath(desk, Paint()..shader = Gradient.linear(const Offset(0, topBack), const Offset(0, topFront), const [Color(0xFFD8D0C2), Color(0xFFEEE8DC)]));
  shadedRect(c, const Rect.fromLTRB(-224, topFront, 160, topFront + 10), const Color(0xFFB8B0A2), light: Alignment.topCenter);
  for (final x in [-200.0, 140.0]) {
    c.drawRect(Rect.fromLTWH(x, topFront + 10, 6, 90), fill(const Color(0xFF5A5E62)));
  }
  // Monitor.
  const m = Rect.fromLTRB(-168, -38, -62, 14);
  c.drawRect(const Rect.fromLTRB(-120, 14, -110, 22), fill(const Color(0xFF2A2C30)));
  c.drawRect(const Rect.fromLTRB(-136, 20, -94, 24), fill(const Color(0xFF2A2C30)));
  shadedRect(c, m.inflate(3), const Color(0xFF1E2024), radius: 2);
  c.drawRect(m, Paint()..shader = Gradient.linear(m.topLeft, m.bottomRight, const [Color(0xFF2A4A6A), Color(0xFF5A8AB0)]));
  typeLines(c, Rect.fromLTWH(m.left + 6, m.top + 6, 54, 30), color: const Color(0x88FFFFFF), step: 5);
  // The sticky note on the screen's corner.
  c.save();
  c.translate(-84, -26);
  c.rotate(0.12);
  c.drawRect(const Rect.fromLTWH(-15, -13, 30, 28), fill(const Color(0x44000000)));
  c.drawRect(const Rect.fromLTWH(-16, -15, 30, 28), fill(const Color(0xFFF8E05A)));
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(-12, -9 + k * 6.0), Offset(-12 + 20 + hash(k) * 4, -9 + k * 6.0), stroke(const Color(0xFF2A2A6A), 1.6));
  }
  c.restore();
  // Keyboard and a notebook.
  shadedRect(c, const Rect.fromLTRB(-150, 4, -40, 18), const Color(0xFF3A3C42), radius: 2);
  for (var k = 0; k < 12; k++) {
    c.drawRect(Rect.fromLTWH(-146 + k * 9.0, 7, 6, 3), fill(const Color(0xFF6A6E76)));
  }
  paper(c, const Rect.fromLTRB(-30, 6, 16, 28), turn: -0.1, color: const Color(0xFFF4EEDC), seed: 5);
  // The kopi peng: a plastic cup, ice, a straw, in a string bag.
  const cup = Rect.fromLTRB(70, -46, 102, 6);
  contactShadow(c, cup, opacity: 0.35);
  c.drawPath(Path()
    ..moveTo(cup.left, cup.top)
    ..lineTo(cup.right, cup.top)
    ..lineTo(cup.right - 4, cup.bottom)
    ..lineTo(cup.left + 4, cup.bottom)
    ..close(), fill(const Color(0xCC9A6A3A)));
  c.drawRect(Rect.fromLTRB(cup.left, cup.top, cup.right, cup.top + 12), fill(const Color(0xAAE8D8C0)));
  for (var k = 0; k < 4; k++) {
    c.drawRect(Rect.fromLTWH(cup.left + 4 + k * 6.0, cup.top + 14 + hash(k) * 10, 6, 6), fill(const Color(0x66FFFFFF)));
  }
  c.drawLine(const Offset(90, -60), const Offset(84, -30), stroke(const Color(0xFFE84A4A), 3));
  c.drawPath(Path()
    ..moveTo(cup.left - 2, cup.top + 4)
    ..quadraticBezierTo(cup.center.dx, cup.top - 16, cup.right + 2, cup.top + 4), stroke(const Color(0xFFE8E0D0), 1.4));
  c.drawRect(cup, stroke(const Color(0x55FFFFFF), 1));
}
