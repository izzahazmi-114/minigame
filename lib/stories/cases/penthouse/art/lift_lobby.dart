import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The lift lobby on floor 30: stone walls, two steel lift doors with the
/// floor display between them, the corridor camera with its light dark, an
/// orchid on a plinth, and the service door to the security office.

const double _floorY = 120;

void paintLiftLobby(Canvas c, Rect v, double t) {
  wallpaper(c, Rect.fromLTRB(v.left, v.top, v.right, _floorY), const Color(0xFF6A6258), WallPattern.panels, cacheKey: 'pf_lift_wall');
  _ceiling(c, v);
  stoneFloor(c, v, _floorY, const Color(0xFF4A4850), tile: 90);
  skirting(c, v, _floorY, const Color(0xFF2A2826));
  roomLight(c, v, const Offset(0, -40), 520, tint: kWarm, strength: 0.5);
  for (final x in [-150.0, 30.0]) {
    floorReflection(c, Rect.fromLTWH(x - 8, -188, 136, 308), _floorY, (c) => _lift(c, x), depth: 110, opacity: 0.18);
    _lift(c, x);
  }
  _display(c, t);
  _callButtons(c);
  _serviceDoor(c);
  _orchid(c);
  _camera(c);
  for (final x in [-90.0, 90.0]) {
    downlight(c, Offset(x, -330), _floorY + 30, color: const Color(0xFFFFE2B0), spread: 70);
  }
  // The doormat outside the penthouse.
  shadedRect(c, const Rect.fromLTWH(-56, 306, 112, 60), const Color(0xFF2E2A28), light: Alignment.topCenter, radius: 2);
  finish(c, v, strength: 0.5);
}

void _ceiling(Canvas c, Rect v) {
  final ceil = Rect.fromLTRB(v.left, v.top, v.right, -330);
  if (ceil.height > 0) c.drawRect(ceil, Paint()..shader = Gradient.linear(ceil.topCenter, ceil.bottomCenter, const [Color(0xFF14130F), Color(0xFF2A2824)]));
  c.drawRect(Rect.fromLTRB(v.left, -334, v.right, -328), fill(const Color(0xFF0E0D0C)));
  c.drawRect(Rect.fromLTRB(v.left, -328, v.right, -300), Paint()..shader = Gradient.linear(const Offset(0, -328), const Offset(0, -300), const [Color(0x55FFD8A0), Color(0x00FFD8A0)]));
}

void _lift(Canvas c, double x) {
  // A polished steel architrave and two brushed doors meeting in the middle.
  final frame = Rect.fromLTWH(x - 8, -188, 136, 308);
  shadedRect(c, frame, const Color(0xFF8A9098), light: Alignment.topLeft, radius: 1);
  final doors = Rect.fromLTWH(x, -180, 120, 300);
  c.drawRect(doors, fill(const Color(0xFF14161A)));
  for (final half in [Rect.fromLTWH(x + 1, -180, 58.5, 300), Rect.fromLTWH(x + 60.5, -180, 58.5, 300)]) {
    c.drawRect(half, Paint()..shader = Gradient.linear(half.topLeft, half.bottomRight, const [Color(0xFFC8CED6), Color(0xFF9AA2AC), Color(0xFFB8C0C8), Color(0xFF7A828C)], const [0, 0.35, 0.6, 1]));
    for (var k = 0; k < 10; k++) {
      final lx = half.left + 3 + hash(k + x.toInt()) * (half.width - 6);
      c.drawLine(Offset(lx, half.top + 2), Offset(lx, half.bottom - 2), stroke(const Color(0x18FFFFFF), 1));
    }
  }
  // The lamps on the far wall, caught in the steel.
  c.drawOval(Rect.fromLTWH(x + 16, -150, 24, 60), fill(const Color(0x22FFE2B0)));
  c.drawLine(Offset(x + 60, -180), Offset(x + 60, 120), stroke(const Color(0xFF3A3F46), 1.5));
  c.drawRect(Rect.fromLTWH(x - 8, 118, 136, 4), fill(const Color(0xFF5A6068)));
}

void _display(Canvas c, double t) {
  // The floor display: black glass, red digits and an arrow.
  const r = Rect.fromLTRB(-30, -240, 30, -216);
  c.drawRect(r.inflate(3).shift(const Offset(2, 3)), fill(const Color(0x55000000)));
  shadedRect(c, r.inflate(3), const Color(0xFF8A9098), radius: 2);
  c.drawRect(r, fill(const Color(0xFF07080A)));
  lampGlow(c, r.center, 34, const Color(0xFFFF3B30));
  segments(c, '30', const Rect.fromLTRB(-6, -235, 22, -221), const Color(0xFFFF4D3D));
  c.drawPath(
    Path()
      ..moveTo(-22, -222)
      ..lineTo(-15, -234)
      ..lineTo(-8, -222)
      ..close(),
    fill(const Color(0x88FF4D3D)),
  );
  c.drawLine(const Offset(-28, -238), const Offset(10, -238), stroke(const Color(0x22FFFFFF), 1));
}

void _callButtons(Canvas c) {
  const plate = Rect.fromLTRB(-7, -40, 7, 6);
  shadedRect(c, plate, const Color(0xFFB8C0C8), radius: 2);
  for (final (y, lit) in [(-28.0, true), (-8.0, false)]) {
    if (lit) lampGlow(c, Offset(0, y), 12, const Color(0xFFFFB84D));
    c.drawCircle(Offset(0, y), 4, fill(lit ? const Color(0xFFFFC870) : const Color(0xFF6A7078)));
    c.drawCircle(Offset(0, y), 4, stroke(const Color(0xFF4A5058), 1));
  }
}

void _serviceDoor(Canvas c) {
  // A plain steel service door, a keypad, and a slot of cold light below.
  const d = Rect.fromLTRB(-206, -60, -162, 138);
  shadedRect(c, d.inflate(4), const Color(0xFF3A3A3E));
  shadedRect(c, d, const Color(0xFF5A6068), light: Alignment.topRight);
  c.drawRect(const Rect.fromLTRB(-200, -40, -170, -28), fill(const Color(0xFFDADCDE)));
  c.drawLine(const Offset(-196, -35), const Offset(-176, -35), stroke(const Color(0xFF3A3A3E), 1.2));
  shadedRect(c, const Rect.fromLTWH(-172, 30, 6, 26), const Color(0xFFB8BEC8), radius: 2);
  shadedRect(c, const Rect.fromLTWH(-156, 10, 10, 16), const Color(0xFF1A1A1E), radius: 1);
  c.drawCircle(const Offset(-151, 14), 1.4, fill(const Color(0xFF3DDC84)));
  c.drawRect(const Rect.fromLTRB(-204, 136, -164, 138), fill(const Color(0xCCDDF0FF)));
}

void _orchid(Canvas c) {
  // White orchids on a stone plinth.
  contactShadow(c, const Rect.fromLTRB(160, 112, 204, 124), opacity: 0.55);
  shadedRect(c, const Rect.fromLTRB(162, 40, 202, 120), const Color(0xFF8A8278), light: Alignment.centerLeft);
  shadedRect(c, const Rect.fromLTRB(172, 14, 192, 40), const Color(0xFF1A1A1E), radius: 3);
  final stem = stroke(const Color(0xFF3A5A2A), 1.5);
  c.drawPath(Path()
    ..moveTo(182, 16)
    ..quadraticBezierTo(176, -30, 196, -52), stem);
  c.drawPath(Path()
    ..moveTo(182, 16)
    ..quadraticBezierTo(186, -20, 168, -40), stem);
  for (var i = 0; i < 7; i++) {
    final p = i < 4 ? Offset(178 + i * 5.0, -14 - i * 10.0) : Offset(180 - (i - 4) * 4.0, -6 - (i - 4) * 11.0);
    c.drawCircle(p, 4.5, fill(const Color(0xFFF4F0F4)));
    c.drawCircle(p, 1.5, fill(const Color(0xFFC85A8A)));
  }
  for (final s in [-1.0, 1.0]) {
    c.drawPath(
      Path()
        ..moveTo(182, 16)
        ..quadraticBezierTo(182 + s * 14, 6, 182 + s * 20, 12)
        ..quadraticBezierTo(182 + s * 10, 14, 182, 16),
      fill(const Color(0xFF2E5A2A)),
    );
  }
}

void _camera(Canvas c) {
  // Camera 30-C on its bracket, aimed at the penthouse door, light dark.
  shadedRect(c, const Rect.fromLTWH(184, -306, 10, 14), const Color(0xFFB8BEC8));
  c.save();
  c.translate(170, -288);
  c.rotate(0.2);
  final body = RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -9, 40, 18), const Radius.circular(6));
  c.drawRRect(body.shift(const Offset(2, 3)), fill(const Color(0x55000000)));
  c.drawRRect(body, Paint()..shader = Gradient.linear(const Offset(0, -9), const Offset(0, 9), const [Color(0xFFF2F2F0), Color(0xFFB0B4B8)]));
  c.drawRect(const Rect.fromLTWH(-24, -11, 18, 4), fill(const Color(0xFFD8DADC)));
  c.drawCircle(const Offset(-20, 0), 6, fill(const Color(0xFF1A1C20)));
  c.drawCircle(const Offset(-20, 0), 3.4, Paint()..shader = Gradient.radial(const Offset(-21, -1), 4, const [Color(0xFF6A7A9A), Color(0xFF0A0C10)]));
  c.drawCircle(const Offset(-21.5, -1.5), 1, fill(const Color(0xAAFFFFFF)));
  c.drawCircle(const Offset(12, -3), 2, fill(const Color(0xFF4A2A2A)));
  c.restore();
}
