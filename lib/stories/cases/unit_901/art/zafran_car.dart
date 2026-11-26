import 'dart:math';
import 'dart:ui';


import '../../../scene/paint_kit.dart';
import 'basement.dart';
import 'common.dart';

/// Inside Zafran's car in B2, seen from the back seat: the car park through
/// the windscreen, the dashcam by the mirror, the lanyard swinging, the
/// glovebox and the console tray, the backs of the front seats, the rear
/// bench with a folded jacket, and his laptop bag on the floor.

const Rect _screen = Rect.fromLTRB(-196, -360, 196, -226);

void paintZafranCar(Canvas c, Rect v, double t) {
  // The cabin's dark trim, under everything.
  c.drawRect(v, Paint()..shader = Gradient.linear(v.topCenter, v.bottomCenter, const [Color(0xFF2A2C30), Color(0xFF141416)]));
  // B2 through the glass, then the car's roof lining around it.
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(_screen, const Radius.circular(18)));
  c.save();
  c.translate(0, -300);
  c.scale(0.55);
  paintCarParkShell(c, Rect.fromCenter(center: Offset.zero, width: v.width * 2, height: v.height * 2), t, key: 'u9_car_b2');
  hatchFront(c, const Rect.fromLTRB(-260, -168, -60, 50));
  c.restore();
  c.drawRect(_screen, Paint()..shader = Gradient.linear(_screen.topLeft, _screen.bottomRight, const [Color(0x332A3A48), Color(0x11000000), Color(0x332A3A48)], const [0, 0.5, 1]));
  c.restore();
  final roof = Path()
    ..addRect(Rect.fromLTRB(v.left, v.top, v.right, -220))
    ..addRRect(RRect.fromRectAndRadius(_screen, const Radius.circular(18)))
    ..fillType = PathFillType.evenOdd;
  c.drawPath(roof, fill(const Color(0xFF3A3C40)));
  // The mirror, the dashcam, the swinging lanyard.
  shadedRect(c, const Rect.fromLTRB(-36, -350, 36, -332), const Color(0xFF1E2024), radius: 6);
  shadedRect(c, const Rect.fromLTRB(44, -348, 70, -330), const Color(0xFF1A1A1C), radius: 3);
  c.drawCircle(const Offset(52, -339), 4, fill(const Color(0xFF3A4A5A)));
  final swing = sin(t * 1.4) * 0.12;
  c.save();
  c.translate(0, -332);
  c.rotate(swing);
  c.drawLine(Offset.zero, const Offset(-8, 40), stroke(const Color(0xFF3E8A6A), 2));
  c.drawLine(Offset.zero, const Offset(8, 40), stroke(const Color(0xFF3E8A6A), 2));
  shadedRect(c, const Rect.fromLTRB(-10, 40, 10, 54), const Color(0xFFE8E4DC), radius: 2);
  c.restore();
  _dashboard(c, v);
  _seats(c, v);
  roomLight(c, v, const Offset(0, -300), 600, tint: const Color(0xFFE0E8F0), strength: 0.55);
  finish(c, v, strength: 0.55);
}

/// Above the darkness: the car park's light through the glass, and the
/// dashcam recording.
void glowZafranCar(Canvas c, Rect v, double t) {
  c.drawRRect(RRect.fromRectAndRadius(_screen, const Radius.circular(18)), fill(const Color(0x1ADDE8F0)));
  lampGlow(c, const Offset(-40, -320), 140, const Color(0xFFDDE8E0));
  led(c, const Offset(64, -336), const Color(0xFFFF3A2A), t, rate: 1.0, radius: 22);
}

void _dashboard(Canvas c, Rect v) {
  final dash = Path()
    ..moveTo(v.left, -232)
    ..quadraticBezierTo(0, -244, v.right, -232)
    ..lineTo(v.right, -46)
    ..lineTo(v.left, -46)
    ..close();
  c.drawPath(dash, Paint()..shader = Gradient.linear(const Offset(0, -240), const Offset(0, -46), const [Color(0xFF4A4C52), Color(0xFF26282C)]));
  // Steering wheel on the right (Malaysian cars), instruments, vents.
  c.drawCircle(const Offset(118, -176), 48, stroke(const Color(0xFF141416), 10));
  c.drawLine(const Offset(70, -176), const Offset(166, -176), stroke(const Color(0xFF141416), 7));
  c.drawCircle(const Offset(118, -176), 12, fill(const Color(0xFF2A2C30)));
  for (final x in [-130.0, -60.0, 0.0]) {
    shadedRect(c, Rect.fromLTWH(x - 22, -214, 44, 14), const Color(0xFF1E2024), radius: 3);
    for (var k = 0; k < 4; k++) {
      c.drawLine(Offset(x - 18, -210 + k * 3.0), Offset(x + 18, -210 + k * 3.0), stroke(const Color(0xFF3A3C42), 1));
    }
  }
  // The centre screen.
  shadedRect(c, const Rect.fromLTRB(-40, -196, 40, -146), const Color(0xFF141416), radius: 4);
  c.drawRect(const Rect.fromLTRB(-34, -190, 34, -152), fill(const Color(0xFF1E3248)));
  // The glovebox (passenger side, on the left), and the console tray.
  for (final (r, lid) in const [(Rect.fromLTRB(-148, -106, -22, -54), Color(0xFF34363C)), (Rect.fromLTRB(42, -106, 158, -54), Color(0xFF2E3036))]) {
    shadedRect(c, r, lid, radius: 5);
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(5), const Radius.circular(4)), stroke(const Color(0x33FFFFFF), 1));
    shadedRect(c, Rect.fromCenter(center: Offset(r.center.dx, r.top + 12), width: 28, height: 6), const Color(0xFF8A8E96), radius: 3);
  }
  // The charger cable trailing out of the glovebox.
  c.drawPath(Path()
    ..moveTo(-60, -54)
    ..quadraticBezierTo(-50, -30, -76, -20), stroke(const Color(0xFFE8E8E8), 2));
}

void _seats(Canvas c, Rect v) {
  // The backs of the two front seats.
  for (final cx in [-112.0, 112.0]) {
    final r = Rect.fromCenter(center: Offset(cx, 2), width: 150, height: 104);
    c.drawRRect(RRect.fromRectAndCorners(r, topLeft: const Radius.circular(24), topRight: const Radius.circular(24)), Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF3A3A3E), Color(0xFF1E1E22)]));
    shadedRect(c, Rect.fromCenter(center: Offset(cx, -56), width: 70, height: 28), const Color(0xFF34343A), radius: 10);
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(16).translate(0, 10), const Radius.circular(10)), stroke(const Color(0x22FFFFFF), 1));
  }
  // The rear bench you're sitting on, with a folded jacket and brochures.
  final bench = Rect.fromLTRB(v.left, 66, v.right, 176);
  c.drawRect(bench, Paint()..shader = Gradient.linear(bench.topCenter, bench.bottomCenter, const [Color(0xFF4A4A50), Color(0xFF2A2A2E)]));
  for (var x = -140.0; x <= 140; x += 140) {
    c.drawLine(Offset(x, 70), Offset(x, 172), stroke(const Color(0x33000000), 3));
  }
  shadedRect(c, const Rect.fromLTRB(-130, 84, -40, 116), const Color(0xFF2A3A5A), radius: 6);
  c.drawLine(const Offset(-128, 100), const Offset(-42, 100), stroke(const Color(0x33FFFFFF), 1));
  for (var k = 0; k < 3; k++) {
    shadedRect(c, Rect.fromLTWH(40 + k * 6.0, 92 - k * 4.0, 70, 46), const Color(0xFFF2F0E8));
  }
  c.drawRect(const Rect.fromLTRB(52, 84, 122, 96), fill(const Color(0xFF3E8A6A)));
  // The floor mat, and his laptop bag on it.
  c.drawRect(Rect.fromLTRB(v.left, 176, v.right, v.bottom), fill(const Color(0xFF18181A)));
  final bag = RRect.fromRectAndRadius(const Rect.fromLTRB(-56, 204, 56, 256), const Radius.circular(6));
  contactShadow(c, const Rect.fromLTRB(-56, 246, 56, 258), opacity: 0.6);
  c.drawRRect(bag, Paint()..shader = Gradient.linear(const Offset(0, 204), const Offset(0, 256), const [Color(0xFF4A4E56), Color(0xFF2A2C32)]));
  c.drawLine(const Offset(-50, 214), const Offset(50, 214), stroke(const Color(0xFF8A8E96), 1.5));
  shadedRect(c, const Rect.fromLTRB(-16, 224, 16, 236), const Color(0xFF3E8A6A), radius: 2);
  c.drawPath(Path()
    ..moveTo(-30, 206)
    ..quadraticBezierTo(0, 186, 30, 206), stroke(const Color(0xFF1A1A1E), 4));
  c.drawRect(Rect.fromLTRB(v.left, 176, v.right, 184), fill(const Color(0x4D000000)));
}
