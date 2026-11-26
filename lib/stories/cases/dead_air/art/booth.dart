import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import '../../unit_901/art/common.dart';

/// The producer's booth: the glass back to the studio, the call screen with
/// its blinking lines, the contest board in Jai's handwriting, the shelf
/// with his Raya cards, his call sheet, and the talkback panel.

const double _wallBottom = 10;

void paintBooth(Canvas c, Rect v, double t) {
  wall(c, v, _wallBottom, 'da_booth_wall', base: const Color(0xFF8A8478), pattern: WallPattern.panels);
  floorPlane(c, v, _wallBottom, 'da_booth_floor', carpet(base: const Color(0xFF34323A)), depth: 260);
  // The studio window on the left, the studio lit beyond it.
  const g = Rect.fromLTWH(-200, -330, 150, 170);
  shadedRect(c, g.inflate(6), const Color(0xFF2A2A30), radius: 3);
  c.drawRect(g, Paint()..shader = Gradient.linear(g.topCenter, g.bottomCenter, const [Color(0xFF4A4250), Color(0xFF2A2430)]));
  c.drawRect(const Rect.fromLTWH(-200, -200, 150, 40), fill(const Color(0xFF3A3028)));
  c.drawLine(g.topLeft.translate(8, 6), Offset(g.left + 60, g.bottom - 6), stroke(const Color(0x18FFFFFF), 14));
  // The contest board.
  const board = Rect.fromLTWH(40, -300, 150, 100);
  shadedRect(c, board.inflate(4), const Color(0xFFB8BCC0), radius: 2);
  c.drawRect(board, fill(const Color(0xFFF4F4F0)));
  typeLines(c, Rect.fromLTWH(board.left + 10, board.top + 10, 130, 24), color: const Color(0xFFD83A3A), step: 11, weight: 4, seed: 4);
  typeLines(c, Rect.fromLTWH(board.left + 10, board.top + 46, 120, 40), color: const Color(0xFF2A4A9A), step: 9, weight: 2.4, seed: 7);
  // The shelf, with Raya cards standing on it.
  shelf(c, const Rect.fromLTWH(30, -136, 170, 8), color: const Color(0xFF8A6A4A));
  for (var k = 0; k < 3; k++) {
    final card = Rect.fromLTWH(48 + k * 46.0, -184 + (k == 1 ? 4 : 0), 38, 48);
    contactShadow(c, Rect.fromLTWH(card.left, card.bottom - 2, card.width, 6), opacity: 0.4);
    shadedRect(c, card, k == 1 ? const Color(0xFF2E8A5A) : (k == 0 ? const Color(0xFFE8C84A) : const Color(0xFF3A6AB8)), light: Alignment.topCenter);
    c.drawCircle(card.center.translate(0, -6), 8, fill(const Color(0x88FFF2C0)));
  }
  _desk(c, t);
  roomLight(c, v, const Offset(0, -200), 620, tint: const Color(0xFFFFE8D0), strength: 0.38);
  finish(c, v, strength: 0.42);
}

void _desk(Canvas c, double t) {
  c.drawRect(const Rect.fromLTRB(-210, -10, 210, 20), Paint()..shader = Gradient.linear(const Offset(0, -10), const Offset(0, 20), const [Color(0xFF5A4A3C), Color(0xFF7A6450)]));
  shadedRect(c, const Rect.fromLTRB(-210, 20, 210, 150), const Color(0xFF4A3E34), light: Alignment.topCenter);
  // The call screen: six lines, two blinking.
  const scr = Rect.fromLTWH(-180, -120, 200, 110);
  shadedRect(c, scr.inflate(5), const Color(0xFF16181C), radius: 5);
  c.drawRect(scr, fill(const Color(0xFF0E2230)));
  for (var k = 0; k < 6; k++) {
    final row = Rect.fromLTWH(scr.left + 8, scr.top + 8 + k * 16.0, scr.width - 16, 12);
    final blink = k < 2 && (t * 1.6 + k) % 1 < 0.5;
    c.drawRect(Rect.fromLTWH(row.left, row.top, 10, row.height), fill(blink ? const Color(0xFF4AE87A) : const Color(0xFF2A4A3A)));
    typeLines(c, Rect.fromLTWH(row.left + 16, row.top + 3, 120 - k * 8.0, 6), color: const Color(0xAA9AD8F0), step: 6, weight: 2, seed: k);
  }
  c.drawRect(const Rect.fromLTWH(-90, -10, 20, 10), fill(const Color(0xFF16181C)));
  // The talkback panel: one big button, two small ones.
  const panel = Rect.fromLTWH(-180, 40, 160, 70);
  shadedRect(c, panel, const Color(0xFF2A2A30), radius: 6, light: Alignment.topCenter);
  shadedRect(c, Rect.fromCircle(center: const Offset(-140, 75), radius: 20), const Color(0xFFD8B83A), radius: 20);
  for (final x in [-90.0, -50.0]) {
    shadedRect(c, Rect.fromCircle(center: Offset(x, 75), radius: 11), const Color(0xFF5A5A62), radius: 11);
  }
  // The call sheet and a pen.
  paper(c, const Rect.fromLTWH(40, 38, 120, 66), turn: -0.04, color: const Color(0xFFF4EEDC), seed: 12, ink: const Color(0xFF2A3A6A));
  c.drawLine(const Offset(150, 96), const Offset(176, 82), stroke(const Color(0xFF2A4A8A), 3));
}
