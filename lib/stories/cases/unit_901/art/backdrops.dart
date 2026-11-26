import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The two places that are only ever behind dialogue: the quiet restaurant
/// in Bangsar where Zafran takes you to dinner, and the meeting room at
/// Cheras police station.

void paintRestaurant(Canvas c, Rect v, double t) {
  // Exposed brick, warm pendant lamps, a window onto a Bangsar street.
  cachedDrawing(c, Rect.fromLTRB(v.left, v.top, v.right, 0), _brick, cacheKey: 'u9_restaurant_brick');
  floorPlane(c, v, 0, 'u9_restaurant_floor', (cv, r) => woodFloor(cv, r, const Color(0xFF5A3420), cacheKey: 'u9_restaurant_boards'), depth: 300);
  cityWindow(c, const Rect.fromLTRB(-150, -300, 150, -130), t, 'u9_restaurant_street', top: const Color(0xFF1A1E34), low: const Color(0xFF6A4A3A));
  for (final x in [-130.0, 0.0, 130.0]) {
    c.drawLine(Offset(x, v.top), Offset(x, -330), stroke(const Color(0xFF1A1A1A), 1.5));
    c.drawPath(Path()
      ..moveTo(x - 18, -312)
      ..lineTo(x + 18, -312)
      ..lineTo(x + 8, -334)
      ..lineTo(x - 8, -334)
      ..close(), fill(const Color(0xFF2A2A2A)));
    c.drawOval(Rect.fromCenter(center: Offset(x, -312), width: 30, height: 8), fill(const Color(0xFFFFE0A0)));
    lampGlow(c, Offset(x, -300), 120, kLamp);
  }
  // Your table: a white cloth, two plates, a candle in a glass.
  final cloth = Path()
    ..moveTo(-170, 60)
    ..lineTo(170, 60)
    ..lineTo(200, 160)
    ..lineTo(-200, 160)
    ..close();
  c.drawPath(cloth, Paint()..shader = Gradient.linear(const Offset(0, 60), const Offset(0, 160), const [Color(0xFFE8E2D6), Color(0xFFF8F4EC)]));
  c.drawRect(const Rect.fromLTRB(-200, 160, 200, 230), fill(const Color(0xFFDCD4C6)));
  for (final x in [-90.0, 90.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, 112), width: 92, height: 34), fill(const Color(0xFFFFFFFF)));
    c.drawOval(Rect.fromCenter(center: Offset(x, 112), width: 54, height: 18), fill(x < 0 ? const Color(0xFFC8783A) : const Color(0xFF8AA05A)));
    c.drawLine(Offset(x + 54, 98), Offset(x + 56, 128), stroke(const Color(0xFFB8BCC0), 2));
  }
  final flame = 1 + sin(t * 7) * 0.08;
  c.drawRect(const Rect.fromLTRB(-10, 70, 10, 100), fill(const Color(0x66E8E0D0)));
  c.drawOval(Rect.fromCenter(center: const Offset(0, 64), width: 6, height: 12 * flame), fill(const Color(0xFFFFD060)));
  lampGlow(c, const Offset(0, 70), 90 * flame, kLamp);
  // Two wine glasses of iced lime.
  for (final x in [-40.0, 40.0]) {
    c.drawPath(Path()
      ..moveTo(x - 9, 60)
      ..lineTo(x + 9, 60)
      ..lineTo(x + 6, 90)
      ..lineTo(x - 6, 90)
      ..close(), fill(const Color(0x998AC86A)));
  }
  roomLight(c, v, const Offset(0, -200), 640, tint: kLamp, strength: 0.55);
  finish(c, v, strength: 0.55);
}

void _brick(Canvas cv, Rect r) {
  cv.drawRect(r, fill(const Color(0xFF4A2A20)));
  const bw = 44.0, bh = 18.0;
  var i = 0;
  for (var y = 0.0; y < r.height; y += bh) {
    final off = ((y / bh).floor().isOdd) ? bw / 2 : 0.0;
    for (var x = -off; x < r.width; x += bw) {
      final tone = (hash(i++) - 0.5) * 0.2;
      final base = const Color(0xFF8A4A34);
      cv.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, bw - 3, bh - 3), fill(tone > 0 ? lighten(base, tone) : darken(base, -tone)));
    }
  }
}

void paintMeetingRoom(Canvas c, Rect v, double t) {
  // Grey walls, vertical blinds, a long table, a file, a clock.
  wall(c, v, -60, 'u9_meeting_wall', base: const Color(0xFFB8BCB4));
  floorPlane(c, v, -60, 'u9_meeting_floor', tiles(base: const Color(0xFF8A8E88), size: 50), depth: 300);
  tube(c, Rect.fromCenter(center: Offset(0, v.top + 20), width: 140, height: 7));
  const blinds = Rect.fromLTRB(-180, -320, 60, -140);
  c.drawRect(blinds, fill(const Color(0xFF2A3040)));
  for (var x = blinds.left; x < blinds.right; x += 14) {
    c.drawRect(Rect.fromLTWH(x, blinds.top, 11, blinds.height), Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + 11, 0), const [Color(0xFFE8E8E0), Color(0xFFB8B8B0)]));
  }
  // The clock at nine.
  c.drawCircle(const Offset(130, -270), 24, fill(const Color(0xFFF8F8F4)));
  c.drawCircle(const Offset(130, -270), 24, stroke(const Color(0xFF2A2A2A), 3));
  c.drawLine(const Offset(130, -270), const Offset(130, -288), stroke(const Color(0xFF1A1A1A), 2.4));
  c.drawLine(const Offset(130, -270), const Offset(114, -270), stroke(const Color(0xFF1A1A1A), 3));
  // A Malaysian flag on a small stand, and a whiteboard.
  shadedRect(c, const Rect.fromLTRB(100, -220, 196, -120), const Color(0xFFF2F2EE));
  typeLines(c, const Rect.fromLTRB(108, -210, 188, -130), color: const Color(0xFF3A5AA0), step: 10, weight: 2);
  // The table.
  final top = Path()
    ..moveTo(-180, 30)
    ..lineTo(180, 30)
    ..lineTo(210, 150)
    ..lineTo(-210, 150)
    ..close();
  c.drawPath(top, Paint()..shader = Gradient.linear(const Offset(0, 30), const Offset(0, 150), const [Color(0xFF7A6A58), Color(0xFF9A8A74)]));
  c.drawRect(const Rect.fromLTRB(-210, 150, 210, 166), fill(const Color(0xFF5A4C3E)));
  for (final x in [-120.0, 0.0, 120.0]) {
    shadedRect(c, Rect.fromLTWH(x - 26, -30, 52, 60), const Color(0xFF2A2E38), radius: 8);
  }
  shadedRect(c, const Rect.fromLTRB(-60, 70, 40, 110), const Color(0xFFC8A870), light: Alignment.topCenter);
  paper(c, const Rect.fromLTRB(-50, 74, 30, 104), color: const Color(0xFFF4F0E4), seed: 77);
  c.drawRect(const Rect.fromLTRB(90, 70, 104, 96), fill(const Color(0xFFE8E4DC)));
  c.drawLine(const Offset(60, 120), const Offset(84, 112), stroke(const Color(0xFF1A1A1A), 2));
  roomLight(c, v, Offset(0, v.top + 20), 640, tint: const Color(0xFFE8F0FF), strength: 0.45);
  finish(c, v, strength: 0.45);
}
