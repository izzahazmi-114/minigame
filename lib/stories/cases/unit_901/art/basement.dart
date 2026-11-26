import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Car park B2: grey concrete, a yellow-and-black pillar, painted bay lines,
/// "LOT 117" on the wall over your white Myvi, the brake fluid spreading
/// under its wheel, and opposite, a grey Honda with a dashcam's red light.

const double _wallBottom = -150;

void paintBasement(Canvas c, Rect v, double t) {
  paintCarParkShell(c, v, t);
  // Your Myvi, front on, in lot 117.
  hatchFront(c, const Rect.fromLTRB(-208, -168, -36, 26));
  // The brake line hanging cut behind the front wheel, and the puddle.
  c.drawPath(Path()
    ..moveTo(-176, -40)
    ..quadraticBezierTo(-160, -24, -168, -8), stroke(const Color(0xFF2A2A2A), 3));
  c.drawLine(const Offset(-168, -8), const Offset(-160, -2), stroke(const Color(0xFFB8A040), 2));
  c.drawOval(const Rect.fromLTRB(-168, 46, -54, 92), Paint()..shader = Gradient.radial(const Offset(-112, 66), 60, const [Color(0xCC4A3A1A), Color(0x664A3A1A), Color(0x00000000)], const [0, 0.6, 1]));
  c.drawOval(const Rect.fromLTRB(-140, 56, -96, 66), fill(const Color(0x44FFFFFF)));
  // The work glove on the concrete.
  final glove = Path()
    ..moveTo(-52, 140)
    ..lineTo(-20, 132)
    ..lineTo(-6, 138)
    ..lineTo(-2, 150)
    ..lineTo(-14, 162)
    ..lineTo(-44, 162)
    ..close();
  contactShadow(c, const Rect.fromLTRB(-52, 150, -2, 164), opacity: 0.4);
  c.drawPath(glove, fill(const Color(0xFF8A8E92)));
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(-6 - k * 2.0, 140 + k * 5.0), Offset(6 - k * 1.0, 136 + k * 6.0), stroke(const Color(0xFF6A6E72), 4));
  }
  // The Honda opposite, with its dashcam.
  hatchFront(c, const Rect.fromLTRB(54, -236, 204, -40), body: kHonda);
  shadedRect(c, const Rect.fromLTRB(118, -196, 146, -180), const Color(0xFF1A1A1C), radius: 3);
  c.drawCircle(const Offset(128, -188), 4, fill(const Color(0xFF3A4A5A)));
  // Fresh tyre marks out of its bay.
  for (final dx in [0.0, 52.0]) {
    c.drawPath(Path()
      ..moveTo(84 + dx, 62)
      ..quadraticBezierTo(110 + dx, 90, 100 + dx, 118), stroke(const Color(0x88101010), 9));
  }
  roomLight(c, v, const Offset(0, -320), 640, tint: const Color(0xFFE8F0E0), strength: 0.5);
  finish(c, v, strength: 0.5);
}

/// The empty car park: back wall, floor, pillar, bays, pipes and the
/// "LOT 117" sign. Shared with the view through Zafran's windscreen.
void paintCarParkShell(Canvas c, Rect v, double t, {String key = 'u9_b2'}) {
  wall(c, v, _wallBottom, '${key}_wall', base: const Color(0xFF8A8C88), pattern: WallPattern.panels);
  floorPlane(c, v, _wallBottom, '${key}_floor', concrete(), depth: 260);
  // Pipes along the ceiling, a dim tube.
  for (final y in [v.top + 14, v.top + 26]) {
    c.drawRect(Rect.fromLTRB(v.left, y, v.right, y + 7), Paint()..shader = Gradient.linear(Offset(0, y), Offset(0, y + 7), const [Color(0xFFB8BCC0), Color(0xFF5A5E62)]));
  }
  tube(c, Rect.fromCenter(center: Offset(-20, v.top + 46), width: 100, height: 6));
  // Bay lines.
  bayLine(c, const Offset(-30, _wallBottom), const Offset(-10, 380));
  bayLine(c, const Offset(-214, _wallBottom + 10), const Offset(-260, 380));
  bayLine(c, const Offset(46, _wallBottom), const Offset(30, 40));
  // The sign on the wall.
  const sign = Rect.fromLTRB(-186, -248, -84, -204);
  shadedRect(c, sign, const Color(0xFFE8E0C0));
  c.drawRect(Rect.fromLTWH(sign.left, sign.top, sign.width, 10), fill(const Color(0xFF2A5AA0)));
  typeLines(c, Rect.fromLTWH(sign.left + 8, sign.top + 16, 70, 22), color: const Color(0xFF1A1A1A), step: 9, weight: 3.5);
  // The pillar.
  const p = Rect.fromLTRB(-16, -282, 36, -138);
  shadedRect(c, p, const Color(0xFF9A9C98), light: Alignment.centerLeft);
  for (var y = p.bottom - 40; y < p.bottom; y += 10) {
    c.drawRect(Rect.fromLTRB(p.left, y, p.right, y + 5), fill(y ~/ 10 % 2 == 0 ? const Color(0xFFE8C832) : const Color(0xFF1A1A1A)));
  }
  typeLines(c, Rect.fromLTWH(p.left + 8, p.top + 20, 34, 20), color: const Color(0xFF2A2A2A), step: 8, weight: 3);
  contactShadow(c, p, opacity: 0.4);
}

/// Above the darkness: the far tube, and the dashcam's red light.
void glowBasement(Canvas c, Rect v, double t) {
  lampGlow(c, Offset(-20, v.top + 46), 170, const Color(0xFFDDEEDD));
  led(c, const Offset(140, -192), const Color(0xFFFF3A2A), t, rate: 1.0, radius: 26);
}
