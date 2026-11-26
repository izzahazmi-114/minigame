import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import '../../unit_901/art/common.dart';

/// The station roof at night: the PJ skyline, the LRT going off towards
/// KL, the mast with its red light, and the transmitter hut. Inside the
/// hut: the transmitter cabinet, warm and humming, and the bag behind it.
/// Both are searched by torch; their glows are the lights that stay on.

void paintRoof(Canvas c, Rect v, double t) {
  cityView(c, Rect.fromLTRB(v.left, v.top, v.right, -140), t, 'da_roof_city', top: const Color(0xFF1A1E44), low: const Color(0xFF6A4A5A), towerTone: 0.15);
  // The LRT viaduct across the city, a train's lit windows on it.
  c.drawRect(Rect.fromLTRB(v.left, -184, v.right, -176), fill(const Color(0xFF3A3A48)));
  for (var k = 0; k < 6; k++) {
    c.drawRect(Rect.fromLTWH(-160 + k * 70.0, -176, 6, 36), fill(const Color(0xFF2E2E3A)));
  }
  // The roof slab, its parapet and a puddle.
  c.drawRect(Rect.fromLTRB(v.left, -140, v.right, v.bottom), Paint()..shader = Gradient.linear(const Offset(0, -140), Offset(0, v.bottom), const [Color(0xFF5A5C60), Color(0xFF3A3C40)]));
  shadedRect(c, Rect.fromLTRB(v.left, -150, v.right, -126), const Color(0xFF7A7C80), light: Alignment.topCenter);
  c.drawOval(const Rect.fromLTWH(-120, 160, 140, 30), fill(const Color(0x332A3A5A)));
  // The mast.
  c.drawLine(const Offset(-130, -126), const Offset(-120, -340), stroke(const Color(0xFF8A8E96), 4));
  for (var y = -320.0; y < -130; y += 28) {
    c.drawLine(Offset(-136, y), Offset(-114, y + 22), stroke(const Color(0xFF6A6E76), 2));
  }
  // The hut on the right, its door ajar.
  const hut = Rect.fromLTWH(90, -200, 120, 240);
  shadedRect(c, hut, const Color(0xFF8A8478), light: Alignment.centerLeft);
  shadedRect(c, const Rect.fromLTWH(160, -110, 50, 150), const Color(0xFF4A4A44));
  c.drawRect(const Rect.fromLTWH(162, -104, 8, 140), fill(const Color(0xFF1A1A1C)));
  c.drawRect(const Rect.fromLTRB(80, -210, 210, -196), fill(const Color(0xFF6A6A64)));
  // A water tank, pipes.
  shadedRect(c, const Rect.fromLTWH(-200, -100, 120, 90), const Color(0xFF9AA0A6), radius: 8, light: Alignment.centerLeft);
  c.drawLine(const Offset(-80, -40), const Offset(90, -40), stroke(const Color(0xFF6A6E74), 6));
  roomLight(c, v, const Offset(0, -260), 680, tint: const Color(0xFFE8D8FF), strength: 0.4);
  finish(c, v, strength: 0.42);
}

/// Above the darkness: the mast's red light, the city's glow, the train.
void glowRoof(Canvas c, Rect v, double t) {
  c.drawRect(Rect.fromLTRB(v.left, v.top, v.right, -140), Paint()..shader = Gradient.linear(Offset(0, v.top), const Offset(0, -140), const [Color(0x00000000), Color(0x33FFB890)]));
  led(c, const Offset(-120, -342), const Color(0xFFFF3A2A), t, rate: 0.6, radius: 30);
  final x = -220 + (t * 40) % 480;
  for (var k = 0; k < 5; k++) {
    c.drawRect(Rect.fromLTWH(x + k * 12.0, -192, 8, 5), fill(const Color(0xCCFFF0C0)));
  }
}

void paintTransmitterHut(Canvas c, Rect v, double t) {
  wall(c, v, 20, 'da_hut_wall', base: const Color(0xFF7A766A), pattern: WallPattern.panels);
  floorPlane(c, v, 20, 'da_hut_floor', concrete(base: const Color(0xFF5A5C58)), depth: 220);
  // The single bulb.
  c.drawLine(Offset(0, v.top), const Offset(0, -330), stroke(const Color(0xFF2A2A2A), 2));
  c.drawCircle(const Offset(0, -322), 9, fill(const Color(0xFFE8D8A0)));
  // The transmitter cabinet.
  const cab = Rect.fromLTWH(-120, -250, 240, 260);
  contactShadow(c, Rect.fromLTWH(cab.left, cab.bottom - 6, cab.width, 14), opacity: 0.6);
  shadedRect(c, cab, const Color(0xFF3A4048), light: Alignment.centerLeft, radius: 4);
  for (var k = 0; k < 3; k++) {
    final panel = Rect.fromLTWH(cab.left + 14, cab.top + 16 + k * 78.0, cab.width - 28, 66);
    shadedRect(c, panel, const Color(0xFF2E343C), light: Alignment.topCenter, radius: 3);
    for (var j = 0; j < 6; j++) {
      c.drawLine(Offset(panel.left + 12, panel.top + 10 + j * 9.0), Offset(panel.right - 60, panel.top + 10 + j * 9.0), stroke(const Color(0xFF1A1E24), 3));
    }
    c.drawRect(Rect.fromLTWH(panel.right - 50, panel.top + 12, 38, 22), fill(const Color(0xFF14241A)));
  }
  paper(c, Rect.fromLTWH(cab.left + 20, cab.top - 26, 90, 20), color: const Color(0xFFE8C832), seed: 2, ink: const Color(0xFF1A1A1A));
  // Cables to the mast, and the bag wedged behind the cabinet's foot.
  c.drawPath(Path()
    ..moveTo(120, -200)
    ..quadraticBezierTo(180, -220, 210, -300), stroke(const Color(0xFF1A1A1C), 6));
  final bag = Path()
    ..moveTo(70, 100)
    ..quadraticBezierTo(64, 50, 100, 46)
    ..quadraticBezierTo(150, 40, 170, 60)
    ..quadraticBezierTo(184, 96, 160, 106)
    ..close();
  contactShadow(c, const Rect.fromLTWH(66, 96, 116, 14), opacity: 0.5);
  c.drawPath(bag, fill(const Color(0xCCE8E8F0)));
  c.drawPath(bag, stroke(const Color(0x88FFFFFF), 1.2));
  shadedRect(c, const Rect.fromLTWH(96, 62, 40, 30), const Color(0xFFE88AA8), radius: 5);
  roomLight(c, v, const Offset(0, -322), 560, tint: const Color(0xFFFFE8B0), strength: 0.5);
  finish(c, v, strength: 0.5);
}

/// Above the darkness: the transmitter's lights, and the bare bulb.
void glowTransmitterHut(Canvas c, Rect v, double t) {
  lampGlow(c, const Offset(0, -322), 110, const Color(0xFFFFD890));
  for (var k = 0; k < 3; k++) {
    led(c, Offset(70 + k * 10.0, -222 + k * 78.0), k == 1 ? const Color(0xFFFF4A3A) : const Color(0xFF4AE87A), t, rate: 1.2 + k * 0.4, radius: 26);
  }
}
