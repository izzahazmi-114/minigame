import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import '../../unit_901/art/common.dart';

/// Studio 1: walls of grey egg-box foam, the red ON AIR light over the door,
/// the glass to the producer's booth with Jai behind it, your mic on its
/// arm, the mixing desk lit by its own LEDs, and a teh tarik in a bag.
/// [paintStudioOnAir] is the same room at night with the light lit.

const double _wallBottom = 40;

void paintStudio(Canvas c, Rect v, double t) => _studio(c, v, t, onAir: false);

void paintStudioOnAir(Canvas c, Rect v, double t) => _studio(c, v, t, onAir: true);

void _studio(Canvas c, Rect v, double t, {required bool onAir}) {
  cachedDrawing(c, Rect.fromLTRB(v.left, v.top, v.right, _wallBottom), _foam, cacheKey: 'da_studio_foam');
  floorPlane(c, v, _wallBottom, 'da_studio_floor', carpet(base: const Color(0xFF2E2C34)), depth: 260);
  _onAirLight(c, t, onAir);
  _boothGlass(c, t, onAir);
  _deskTop(c);
  _mic(c);
  _tehTarik(c);
  _mixingDesk(c, t);
  if (onAir) {
    c.drawRect(v, fill(const Color(0x33100818)));
    lampGlow(c, const Offset(0, -305), 150, const Color(0xFFFF3A2A));
  }
  roomLight(c, v, Offset(0, onAir ? 40 : -200), 640, tint: onAir ? const Color(0xFFFFB0A0) : const Color(0xFFFFE8D0), strength: onAir ? 0.55 : 0.4);
  finish(c, v, strength: onAir ? 0.55 : 0.42);
}

/// Grey acoustic foam in square tiles, the pyramids turned alternately.
void _foam(Canvas cv, Rect r) {
  cv.drawRect(r, fill(const Color(0xFF3E3C44)));
  const s = 48.0;
  var i = 0;
  for (var y = 0.0; y < r.height; y += s) {
    for (var x = 0.0; x < r.width; x += s) {
      final across = (i++).isEven;
      for (var k = 0; k < 4; k++) {
        final band = across ? Rect.fromLTWH(x, y + k * s / 4, s, s / 4) : Rect.fromLTWH(x + k * s / 4, y, s / 4, s);
        cv.drawRect(band.deflate(1), Paint()..shader = Gradient.linear(band.topLeft, across ? band.bottomLeft : band.topRight, const [Color(0xFF55525C), Color(0xFF2E2C34)]));
      }
    }
  }
}

void _onAirLight(Canvas c, double t, bool lit) {
  const r = Rect.fromLTWH(-40, -330, 80, 50);
  shadedRect(c, r.inflate(4), const Color(0xFF1A1A1E), radius: 6);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fill(lit ? const Color(0xFFE8342A) : const Color(0xFF5A2420)));
  for (var k = 0; k < 5; k++) {
    c.drawRect(Rect.fromLTWH(r.left + 10 + k * 13.0, r.top + 18, 8, 14), fill(lit ? const Color(0xFFFFE8E0) : const Color(0xFF8A5A54)));
  }
}

void _boothGlass(Canvas c, double t, bool onAir) {
  const g = Rect.fromLTWH(30, -290, 170, 140);
  shadedRect(c, g.inflate(8), const Color(0xFF2A2A30), radius: 4);
  c.drawRect(g, Paint()..shader = Gradient.linear(g.topCenter, g.bottomCenter, onAir ? const [Color(0xFF1A2A30), Color(0xFF0E161A)] : const [Color(0xFF3A5058), Color(0xFF223038)]));
  // The booth behind: its desk, its screen, and Jai with his headphones.
  c.save();
  c.clipRect(g);
  shadedRect(c, const Rect.fromLTWH(140, -258, 48, 34), const Color(0xFF141618), radius: 3);
  c.drawRect(const Rect.fromLTWH(144, -254, 40, 26), fill(onAir ? const Color(0xFF3A8A6A) : const Color(0xFF4A7A9A)));
  standing(c, const Rect.fromLTWH(70, -276, 54, 150), top: const Color(0xFF4A6A58), legs: const Color(0xFF2A2E38), hair: const Color(0xFF141010));
  c.drawArc(Rect.fromCircle(center: const Offset(97, -262), radius: 13), pi, pi, false, stroke(const Color(0xFF1A1A1C), 3));
  c.drawRect(Rect.fromLTWH(g.left, g.bottom - 34, g.width, 34), Paint()..shader = Gradient.linear(Offset(0, g.bottom - 34), Offset(0, g.bottom), const [Color(0xFF4A3C30), Color(0xFF2A2420)]));
  c.restore();
  c.drawLine(g.topLeft.translate(10, 6), Offset(g.left + 70, g.bottom - 6), stroke(const Color(0x18FFFFFF), 16));
  c.drawRect(g, stroke(const Color(0xFF6A6E74), 2));
}

void _deskTop(Canvas c) {
  // The back of the desk where things get put down.
  final top = Path()
    ..moveTo(-210, -30)
    ..lineTo(210, -30)
    ..lineTo(210, 20)
    ..lineTo(-210, 20)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, -30), const Offset(0, 20), const [Color(0xFF4A3E34), Color(0xFF6A5644)]));
  c.drawRect(const Rect.fromLTRB(-210, -32, 210, -28), fill(const Color(0xFF8A7460)));
}

void _mic(Canvas c) {
  // The arm comes down from the left; the mic hangs in its shock mount.
  c.drawLine(const Offset(-150, -150), const Offset(-40, -130), stroke(const Color(0xFF2A2A2E), 6));
  c.drawLine(const Offset(-40, -130), const Offset(-6, -96), stroke(const Color(0xFF2A2A2E), 6));
  c.drawCircle(const Offset(-40, -130), 5, fill(const Color(0xFF5A5A60)));
  c.drawCircle(const Offset(0, -80), 22, stroke(const Color(0xFF3A3A40), 3));
  const body = Rect.fromLTWH(-15, -110, 30, 70);
  shadedRect(c, body, const Color(0xFF2E2E34), radius: 14, light: Alignment.centerLeft);
  // The foam cover Kak Liza sent, with RINA stitched on it.
  final cover = RRect.fromRectAndRadius(const Rect.fromLTWH(-19, -118, 38, 40), const Radius.circular(19));
  c.drawRRect(cover, Paint()..shader = Gradient.linear(const Offset(-19, 0), const Offset(19, 0), const [Color(0xFFE88AA8), Color(0xFFA85070)]));
  c.drawLine(const Offset(-10, -98), const Offset(10, -96), stroke(const Color(0xFFF8E8EE), 2));
  c.drawLine(const Offset(0, -40), const Offset(0, -30), stroke(const Color(0xFF1A1A1C), 3));
}

void _tehTarik(Canvas c) {
  // Tied plastic bag, milky tea, a red straw.
  final bag = Path()
    ..moveTo(130, -20)
    ..quadraticBezierTo(124, 14, 150, 16)
    ..quadraticBezierTo(176, 14, 170, -20)
    ..close();
  contactShadow(c, const Rect.fromLTRB(126, 10, 174, 22), opacity: 0.4);
  c.drawPath(bag, fill(const Color(0xDDC89A6A)));
  c.drawPath(bag, stroke(const Color(0x66FFFFFF), 1));
  c.drawLine(const Offset(140, -22), const Offset(146, -28), stroke(const Color(0xCCFFFFFF), 1.4));
  c.drawLine(const Offset(160, -22), const Offset(154, -28), stroke(const Color(0xCCFFFFFF), 1.4));
  c.drawLine(const Offset(152, -10), const Offset(160, -30), stroke(const Color(0xFFE84A4A), 2.4));
}

void _mixingDesk(Canvas c, double t) {
  const front = Rect.fromLTWH(-200, 20, 400, 110);
  shadedRect(c, front, const Color(0xFF26262C), light: Alignment.topCenter, radius: 6);
  // Channel strips: a fader and three knobs each, LEDs over the meters.
  for (var k = 0; k < 10; k++) {
    final x = front.left + 20 + k * 38.0;
    for (var j = 0; j < 3; j++) {
      c.drawCircle(Offset(x, front.top + 16 + j * 14.0), 4.5, fill(const Color(0xFF4A4A52)));
      c.drawLine(Offset(x, front.top + 16 + j * 14.0), Offset(x + 3, front.top + 13 + j * 14.0), stroke(const Color(0xFFD8D8D8), 1.2));
    }
    c.drawRect(Rect.fromLTWH(x - 1.5, front.top + 60, 3, 40), fill(const Color(0xFF0E0E10)));
    final pos = 0.3 + hash(k + 40) * 0.5;
    shadedRect(c, Rect.fromCenter(center: Offset(x, front.top + 60 + 40 * pos), width: 16, height: 9), const Color(0xFFB8BCC0), radius: 2);
    final level = 0.4 + 0.4 * sin(t * (2 + k * 0.3) + k);
    for (var j = 0; j < 4; j++) {
      final on = j / 4 < level;
      c.drawRect(Rect.fromLTWH(x + 9, front.top + 96 - j * 9.0, 4, 6), fill(on ? (j == 3 ? const Color(0xFFE84A3A) : const Color(0xFF4AE87A)) : const Color(0xFF1E2A22)));
    }
  }
}
