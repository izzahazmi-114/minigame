import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import '../../unit_901/art/common.dart';

/// The rest of the third floor: the logger room's racks, the office where
/// Kak Liza did the accounts, the corridor with its water cooler and
/// framed photos, and Pak Mat's desk downstairs.

// ---------------------------------------------------------------- logger --

void paintLoggerRoom(Canvas c, Rect v, double t) {
  wall(c, v, -40, 'da_logger_wall', base: const Color(0xFF8A9090), pattern: WallPattern.panels);
  floorPlane(c, v, -40, 'da_logger_floor', tiles(base: const Color(0xFF6A6E70), size: 56), depth: 260);
  tube(c, Rect.fromCenter(center: Offset(0, v.top + 20), width: 120, height: 7));
  // The logger rack: four units, drive lights blinking.
  const rack = Rect.fromLTWH(-180, -260, 200, 200);
  shadedRect(c, rack.inflate(6), const Color(0xFF1A1C20), radius: 3);
  for (var k = 0; k < 4; k++) {
    final unit = Rect.fromLTWH(rack.left + 6, rack.top + 8 + k * 48.0, rack.width - 12, 40);
    shadedRect(c, unit, const Color(0xFF2E3238), light: Alignment.topCenter, radius: 2);
    for (var j = 0; j < 8; j++) {
      led(c, Offset(unit.left + 14 + j * 12.0, unit.center.dy), j.isEven ? const Color(0xFF4AE87A) : const Color(0xFF3AA8E8), t, rate: 0.7 + hash(k * 8 + j) * 2, phase: hash(j + k), radius: 0);
    }
    c.drawRect(Rect.fromLTWH(unit.right - 50, unit.top + 10, 40, 20), fill(const Color(0xFF0E1A14)));
  }
  // The logger's own screen on a small desk.
  shadedRect(c, const Rect.fromLTRB(30, -100, 210, -84), const Color(0xFF8A7056), light: Alignment.topCenter);
  const scr = Rect.fromLTWH(40, -200, 150, 100);
  shadedRect(c, scr.inflate(5), const Color(0xFF16181C), radius: 4);
  c.drawRect(scr, fill(const Color(0xFF14243A)));
  for (var k = 0; k < 3; k++) {
    shadedRect(c, Rect.fromLTWH(scr.left + 30, scr.top + 20 + k * 24.0, 90, 16), const Color(0xFF2A4A6A), radius: 3);
  }
  // On the floor: the old laptop and the grey mirror drive, cabled together.
  _laptop(c, const Rect.fromLTWH(-170, 50, 180, 64));
  const drive = Rect.fromLTWH(70, 56, 100, 56);
  contactShadow(c, Rect.fromLTWH(drive.left, drive.bottom - 4, drive.width, 10), opacity: 0.5);
  shadedRect(c, drive, const Color(0xFF9A9C9E), radius: 4);
  paper(c, Rect.fromLTWH(drive.left + 12, drive.top + 10, 76, 18), color: const Color(0xFFF8F4E0), seed: 3, ink: const Color(0xFF1A1A1A));
  led(c, Offset(drive.right - 12, drive.bottom - 12), const Color(0xFF4AE87A), t, rate: 2.4, radius: 0);
  c.drawPath(Path()
    ..moveTo(10, 100)
    ..quadraticBezierTo(40, 130, 70, 100), stroke(const Color(0xFF1A1A1C), 3));
  roomLight(c, v, Offset(0, v.top + 20), 640, tint: const Color(0xFFE8F0FF), strength: 0.42);
  finish(c, v, strength: 0.45);
}

void _laptop(Canvas c, Rect r) {
  contactShadow(c, Rect.fromLTWH(r.left, r.bottom - 6, r.width, 12), opacity: 0.5);
  final lid = Rect.fromLTWH(r.left + 20, r.top - 4, r.width - 40, r.height * 0.62);
  shadedRect(c, lid, const Color(0xFF3A3C42), radius: 4);
  c.drawRect(lid.deflate(5), fill(const Color(0xFF1E3A5A)));
  typeLines(c, lid.deflate(12), color: const Color(0xAAB8E0FF), step: 5, weight: 1.6, seed: 9);
  final base = Path()
    ..moveTo(r.left + 14, lid.bottom)
    ..lineTo(r.right - 14, lid.bottom)
    ..lineTo(r.right, r.bottom)
    ..lineTo(r.left, r.bottom)
    ..close();
  c.drawPath(base, Paint()..shader = Gradient.linear(Offset(0, lid.bottom), Offset(0, r.bottom), const [Color(0xFF5A5C62), Color(0xFF3A3C42)]));
}

// ---------------------------------------------------------------- office --

void paintStationOffice(Canvas c, Rect v, double t) {
  wall(c, v, -110, 'da_office_wall', base: const Color(0xFFD8D2C2));
  floorPlane(c, v, -110, 'da_office_floor', carpet(base: const Color(0xFF3E5A48)), depth: 280);
  tube(c, Rect.fromCenter(center: Offset(-60, v.top + 20), width: 120, height: 7));
  // Puan Hasnah's door, ajar, a brochure on the chair inside.
  door(c, const Rect.fromLTWH(60, -300, 130, 190), leaf: const Color(0xFF8A6A4A), number: 'MANAGER');
  // The station calendar and a shelf of box files.
  shadedRect(c, const Rect.fromLTWH(-180, -310, 90, 110), const Color(0xFFF4F0E8));
  typeLines(c, const Rect.fromLTWH(-172, -290, 74, 80), color: const Color(0xFF6A6E78), step: 8, weight: 1.6, seed: 2);
  c.drawRect(const Rect.fromLTWH(-180, -310, 90, 22), fill(const Color(0xFFE0B24A)));
  for (var k = 0; k < 5; k++) {
    shadedRect(c, Rect.fromLTWH(-60 + k * 22.0, -270, 20, 70), [const Color(0xFF3A6AB8), const Color(0xFFD84A3A), const Color(0xFF4A8A5A), const Color(0xFF3A6AB8), const Color(0xFFE0B24A)][k], light: Alignment.centerLeft);
  }
  shelf(c, const Rect.fromLTWH(-66, -200, 124, 8));
  // Kak Liza's desk: the contest files and the payout ledger side by side.
  shadedRect(c, const Rect.fromLTRB(-200, -80, 200, -50), const Color(0xFFB89A74), light: Alignment.topCenter);
  shadedRect(c, const Rect.fromLTRB(-200, -50, 200, 70), const Color(0xFF7A6248), light: Alignment.topCenter);
  for (var k = 0; k < 3; k++) {
    shadedRect(c, Rect.fromLTWH(-176 + k * 8.0, -66 - k * 6.0, 150, 30), [const Color(0xFFE8C84A), const Color(0xFF3A6AB8), const Color(0xFFE8E4D8)][k], light: Alignment.topCenter, radius: 2);
  }
  paper(c, const Rect.fromLTWH(-150, -58, 100, 40), color: const Color(0xFFF4F0E4), seed: 21);
  shadedRect(c, const Rect.fromLTWH(30, -62, 160, 44), const Color(0xFF2A3A5A), light: Alignment.topCenter, radius: 3);
  paper(c, const Rect.fromLTWH(44, -56, 132, 34), color: const Color(0xFFF8F4E8), seed: 5, ink: const Color(0xFF2A3A6A));
  // The front desk and her mug.
  shadedRect(c, const Rect.fromLTRB(-210, 120, 210, 150), const Color(0xFFB89A74), light: Alignment.topCenter);
  c.drawRect(const Rect.fromLTRB(-210, 150, 210, 380), fill(const Color(0xFF6A5440)));
  const mug = Rect.fromLTWH(-44, 88, 46, 48);
  contactShadow(c, Rect.fromLTWH(mug.left, mug.bottom - 4, mug.width, 8), opacity: 0.4);
  shadedRect(c, mug, const Color(0xFFF2EEE6), light: Alignment.centerLeft, radius: 5);
  c.drawArc(Rect.fromLTWH(mug.right - 10, mug.top + 10, 22, 24), -1.4, 2.8, false, stroke(const Color(0xFFE2DED6), 5));
  typeLines(c, Rect.fromLTWH(mug.left + 6, mug.top + 14, 34, 16), color: const Color(0xFFD84A6A), step: 6, weight: 2.4, seed: 1);
  roomLight(c, v, Offset(-60, v.top + 20), 660, tint: const Color(0xFFF0F4E0), strength: 0.34);
  finish(c, v, strength: 0.4);
}

// -------------------------------------------------------------- corridor --

void paintStationCorridor(Canvas c, Rect v, double t) {
  wall(c, v, -80, 'da_corridor_wall', base: const Color(0xFFCAC6B4));
  floorPlane(c, v, -80, 'da_corridor_floor', carpet(base: const Color(0xFF4A6A50)), depth: 340);
  for (final y in [v.top + 20, v.top + 120]) {
    tube(c, Rect.fromCenter(center: Offset(0, y), width: 110, height: 7));
  }
  // The stairs up to the roof, at the far end.
  shadedRect(c, const Rect.fromLTWH(-56, -330, 112, 250), const Color(0xFF5A5C58), radius: 2);
  for (var k = 0; k < 8; k++) {
    c.drawRect(Rect.fromLTWH(-52, -300 + k * 26.0, 104, 6), fill(const Color(0xFF8A8C86)));
  }
  c.drawLine(const Offset(-52, -90), const Offset(52, -320), stroke(const Color(0xFFB8BCC0), 4));
  // Framed photos on the wall.
  for (var k = 0; k < 2; k++) {
    final f = Rect.fromLTWH(-134 + k * 38.0, -272 + k * 30.0, 32, 40);
    shadedRect(c, f.inflate(3), const Color(0xFF2A2A2E), radius: 1);
    c.drawRect(f, Paint()..shader = Gradient.linear(f.topLeft, f.bottomRight, [lighten(const Color(0xFF6A7A8A), hash(k) * 0.3), const Color(0xFF3A3A4A)]));
  }
  // Doors: studio and logger room at the back, the office nearer.
  door(c, const Rect.fromLTWH(-200, -260, 56, 180), leaf: const Color(0xFF6A4E3A), number: 'S1');
  door(c, const Rect.fromLTWH(144, -260, 56, 180), leaf: const Color(0xFF6A4E3A), number: 'LOG', handleLeft: true);
  door(c, const Rect.fromLTWH(150, 80, 60, 220), leaf: const Color(0xFF7A5A40), number: 'OFFICE', handleLeft: true);
  // The water cooler.
  const cooler = Rect.fromLTWH(-190, 40, 80, 110);
  contactShadow(c, Rect.fromLTWH(cooler.left, cooler.bottom - 4, cooler.width, 10), opacity: 0.5);
  shadedRect(c, cooler, const Color(0xFFE8E8E4), light: Alignment.centerLeft, radius: 4);
  c.drawOval(const Rect.fromLTWH(-178, 0, 56, 50), Paint()..shader = Gradient.linear(const Offset(-178, 0), const Offset(-122, 0), const [Color(0xCC9AC8E8), Color(0xCC4A88B8)]));
  shadedRect(c, const Rect.fromLTWH(-166, 70, 32, 14), const Color(0xFF3A6AB8), radius: 2);
  paper(c, const Rect.fromLTWH(-180, 100, 60, 26), color: const Color(0xFFF8F4E0), seed: 4, ink: const Color(0xFFD83A3A));
  roomLight(c, v, Offset(0, v.top + 60), 640, tint: const Color(0xFFF0F4E0), strength: 0.36);
  finish(c, v, strength: 0.42);
}

// ------------------------------------------------------------- guard desk --

void paintGuardDesk(Canvas c, Rect v, double t) {
  wall(c, v, -120, 'da_guard_wall', base: const Color(0xFFD8D0B4));
  floorPlane(c, v, -120, 'da_guard_floor', tiles(base: const Color(0xFF9A9480), size: 50), depth: 280);
  tube(c, Rect.fromCenter(center: Offset(0, v.top + 20), width: 120, height: 7));
  // The glass doors to the street at night.
  const glass = Rect.fromLTWH(-150, -330, 300, 200);
  shadedRect(c, glass.inflate(6), const Color(0xFF6A6E72), radius: 2);
  c.drawRect(glass, Paint()..shader = Gradient.linear(glass.topCenter, glass.bottomCenter, const [Color(0xFF141A2E), Color(0xFF2A2A3A)]));
  c.drawRect(Rect.fromCenter(center: glass.center, width: 5, height: glass.height), fill(const Color(0xFF6A6E72)));
  for (var k = 0; k < 6; k++) {
    c.drawCircle(Offset(glass.left + 30 + k * 48.0, glass.bottom - 30 - hash(k) * 30), 3, fill(const Color(0xAAFFD890)));
  }
  // The desk with the visitors' book and his little radio.
  shadedRect(c, const Rect.fromLTRB(-210, -70, 210, -50), const Color(0xFFB8A27E), light: Alignment.topCenter);
  shadedRect(c, const Rect.fromLTRB(-210, -50, 210, 120), const Color(0xFF7A6248), light: Alignment.topCenter);
  for (final (l, turn) in const [(-176.0, -0.03), (-90.0, 0.03)]) {
    paper(c, Rect.fromLTWH(l, -58, 84, 40), turn: turn, color: const Color(0xFFF2ECD8), seed: l.toInt().abs(), ink: const Color(0xFF2A3A6A));
  }
  c.drawRect(const Rect.fromLTRB(-94, -60, -90, -16), fill(const Color(0x55000000)));
  c.drawLine(const Offset(-20, -24), const Offset(6, -40), stroke(const Color(0xFF2A4A8A), 2.4));
  const radio = Rect.fromLTWH(70, -56, 80, 44);
  contactShadow(c, Rect.fromLTWH(radio.left, radio.bottom - 4, radio.width, 8), opacity: 0.4);
  shadedRect(c, radio, const Color(0xFF8A3A2A), radius: 6);
  c.drawCircle(Offset(radio.left + 22, radio.center.dy), 13, fill(const Color(0xFF3A1A14)));
  c.drawRect(Rect.fromLTWH(radio.left + 42, radio.top + 10, 30, 10), fill(const Color(0xFFE8D8A0)));
  c.drawLine(Offset(radio.right - 10, radio.top), Offset(radio.right + 10, radio.top - 40), stroke(const Color(0xFFB8BCC0), 2));
  roomLight(c, v, Offset(0, v.top + 20), 640, tint: const Color(0xFFF0F4E0), strength: 0.4);
  finish(c, v, strength: 0.44);
}
