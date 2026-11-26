import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import '../../unit_901/art/common.dart';

/// Kak Liza's small flat in SS2: the front door with its chain, a kitchen
/// shelf with her radio and requests notebook, the desk where she did the
/// station's accounts, plants everywhere, a shoe rack by the door, and the
/// balcony over Taman Paramount LRT station.

const double _wallBottom = -20;

void paintLizaFlat(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'da_liza_wall', base: const Color(0xFFE8D8BC), pattern: WallPattern.panels);
  floorPlane(c, v, _wallBottom, 'da_liza_floor', tiles(base: const Color(0xFFC8B494), size: 60), depth: 300);
  // The front door, chain on its runner, unbroken.
  door(c, const Rect.fromLTWH(-200, -280, 76, 260), leaf: const Color(0xFF8A5A3A), number: '4-12');
  c.drawLine(const Offset(-136, -190), const Offset(-128, -160), stroke(const Color(0xFFC8CCD0), 2));
  c.drawCircle(const Offset(-128, -160), 3, fill(const Color(0xFFC8CCD0)));
  // The kitchen shelf: radio, spice jars, the notebook below on the counter.
  shelf(c, const Rect.fromLTWH(50, -196, 150, 8), color: const Color(0xFFB8A07A));
  const radio = Rect.fromLTWH(70, -252, 84, 56);
  shadedRect(c, radio, const Color(0xFFD8C8A0), radius: 8);
  c.drawCircle(Offset(radio.left + 24, radio.center.dy + 4), 16, fill(const Color(0xFF6A5A44)));
  c.drawRect(Rect.fromLTWH(radio.left + 46, radio.top + 14, 30, 10), fill(const Color(0xFFE0B24A)));
  for (var k = 0; k < 3; k++) {
    shadedRect(c, Rect.fromLTWH(164 + k * 12.0, -230, 10, 34), [const Color(0xFFC84A2A), const Color(0xFFE0B24A), const Color(0xFF6A8A3A)][k], radius: 2);
  }
  shadedRect(c, const Rect.fromLTRB(40, -120, 210, -100), const Color(0xFFD8D0C0), light: Alignment.topCenter);
  shadedRect(c, const Rect.fromLTRB(40, -100, 210, 20), const Color(0xFF9A7A5A), light: Alignment.topCenter);
  const book = Rect.fromLTWH(80, -164, 92, 48);
  paper(c, book, turn: -0.05, color: const Color(0xFFF2E8D0), seed: 31, ink: const Color(0xFF8A3A5A));
  c.drawRect(Rect.fromLTWH(book.center.dx - 2, book.top, 4, book.height), fill(const Color(0x55000000)));
  // Her accounts desk, the folder open on it.
  shadedRect(c, const Rect.fromLTRB(-200, 10, -10, 30), const Color(0xFFB89A74), light: Alignment.topCenter);
  c.drawRect(const Rect.fromLTRB(-196, 30, -186, 120), fill(const Color(0xFF6A5440)));
  c.drawRect(const Rect.fromLTRB(-24, 30, -14, 120), fill(const Color(0xFF6A5440)));
  shadedRect(c, const Rect.fromLTWH(-176, -34, 140, 46), const Color(0xFF3A6AB8), light: Alignment.topCenter, radius: 3);
  paper(c, const Rect.fromLTWH(-166, -28, 120, 38), color: const Color(0xFFF8F4E8), seed: 14);
  plant(c, const Rect.fromLTWH(-90, -86, 40, 34), seed: 5, height: 50);
  plant(c, const Rect.fromLTWH(150, 120, 46, 40), seed: 9, height: 80);
  // The shoe rack by the door, the spare key taped under it.
  const rack = Rect.fromLTWH(-60, 140, 130, 50);
  contactShadow(c, Rect.fromLTWH(rack.left, rack.bottom - 4, rack.width, 10), opacity: 0.5);
  shadedRect(c, rack, const Color(0xFF8A6A4A), light: Alignment.topCenter);
  for (var k = 0; k < 3; k++) {
    c.drawOval(Rect.fromLTWH(rack.left + 10 + k * 40.0, rack.top - 10, 34, 14), fill([const Color(0xFFE8E4DC), const Color(0xFF2A2A2E), const Color(0xFFD84A6A)][k]));
  }
  c.drawRect(const Rect.fromLTWH(-8, 176, 30, 10), fill(const Color(0xCCE8E0B0)));
  c.drawCircle(const Offset(6, 181), 4, fill(const Color(0xFFC8A84A)));
  // The neighbour at the open door of the next flat.
  standing(c, const Rect.fromLTWH(134, 30, 62, 150), top: const Color(0xFFF2F0EA), legs: const Color(0xFF6A5A7A), tudung: const Color(0xFFF2F0EA), skirt: true);
  roomLight(c, v, const Offset(40, -200), 640, tint: kLamp, strength: 0.36);
  finish(c, v, strength: 0.42);
}

void paintLizaBalcony(Canvas c, Rect v, double t) {
  // The view first: PJ at night, the LRT viaduct and the station below.
  cityView(c, Rect.fromLTRB(v.left, v.top, v.right, 40), t, 'da_balcony_city', top: const Color(0xFF14183A), low: const Color(0xFF4A3A5A), towerTone: 0.1);
  c.drawRect(Rect.fromLTRB(v.left, 40, v.right, v.bottom), Paint()..shader = Gradient.linear(Offset(0, 40), Offset(0, v.bottom), const [Color(0xFF2A2A3A), Color(0xFF14141C)]));
  // The station: the platform roof, the board, a train pulling in.
  shadedRect(c, const Rect.fromLTRB(-200, 60, 200, 84), const Color(0xFFB8BCC4), light: Alignment.topCenter);
  c.drawRect(const Rect.fromLTRB(-200, 84, 200, 190), fill(const Color(0xFF3A3E4A)));
  for (var x = -180.0; x <= 180; x += 60) {
    c.drawRect(Rect.fromLTWH(x - 3, 84, 6, 106), fill(const Color(0xFF8A8E96)));
  }
  final trainX = -200 + ((t * 30) % 520) - 60;
  shadedRect(c, Rect.fromLTWH(trainX, 120, 260, 50), const Color(0xFFE8ECF0), radius: 10, light: Alignment.topCenter);
  for (var k = 0; k < 8; k++) {
    c.drawRect(Rect.fromLTWH(trainX + 14 + k * 30.0, 130, 20, 16), fill(const Color(0xFFFFF0C0)));
  }
  c.drawRect(Rect.fromLTWH(trainX, 158, 260, 5), fill(const Color(0xFFD83A3A)));
  const board = Rect.fromLTWH(30, 226, 140, 56);
  c.drawLine(const Offset(70, 190), const Offset(70, 226), stroke(const Color(0xFF6A6E74), 4));
  c.drawLine(const Offset(130, 190), const Offset(130, 226), stroke(const Color(0xFF6A6E74), 4));
  shadedRect(c, board, const Color(0xFF1A1E2A), radius: 4);
  typeLines(c, board.deflate(10), color: const Color(0xFFE0B24A), step: 10, weight: 3, seed: 6);
  // The balcony: the railing across the view, the laundry line above.
  for (var x = -200.0; x <= 200; x += 22) {
    c.drawLine(Offset(x, 0), Offset(x, 40), stroke(const Color(0xFFB8BCC0), 3));
  }
  shadedRect(c, const Rect.fromLTRB(-210, -8, 210, 2), const Color(0xFFC8CCD0), light: Alignment.topCenter);
  c.drawLine(const Offset(-200, -290), const Offset(200, -296), stroke(const Color(0xFFD8D8D8), 1.5));
  const clothes = [Color(0xFFE88AA8), Color(0xFFF2F0EA), Color(0xFF3A6AB8), Color(0xFFE0B24A), Color(0xFF6A8A5A), Color(0xFFF2F0EA)];
  for (var k = 0; k < clothes.length; k++) {
    final x = -176 + k * 60.0;
    final h = 60 + hash(k + 20) * 50;
    final r = Rect.fromLTWH(x, -292, 46, h);
    shadedRect(c, r, clothes[k], light: Alignment.topLeft, radius: 3);
    c.drawRect(Rect.fromLTWH(x + 6, -298, 6, 10), fill(const Color(0xFFE84A4A)));
    c.drawRect(Rect.fromLTWH(r.right - 12, -298, 6, 10), fill(const Color(0xFFE84A4A)));
  }
  roomLight(c, v, const Offset(0, -320), 700, tint: const Color(0xFFE8E0FF), strength: 0.34);
  finish(c, v, strength: 0.42);
}
