import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The staff compartment: Roslan's spare jacket on its hook, the line's
/// timetable pinned over a long desk with ticket pads, a thermos, a desk
/// lamp and the staff radio on its charger, two drawers pulled open, the
/// locked key cabinet, a stool with his log, and your print kit.

const double _floorY = 60;
const double _deskTop = -62;
const Rect _window = Rect.fromLTRB(-44, -326, 44, -262);
const Offset _lampHead = Offset(-128, -112);
const Offset _radioLed = Offset(-24, -84);

void paintStaff(Canvas c, Rect v, double t) {
  ceiling(c, v, -346);
  panelling(c, Rect.fromLTRB(v.left, -346, v.right, _floorY), 'nt_staff_wall', pitch: 66, base: const Color(0xFF5E3620));
  floorPlane(c, v, _floorY, 'nt_staff_floor', lino(base: const Color(0xFF424A44)));
  kickPlate(c, v, _floorY);
  roomLight(c, v, _lampHead.translate(0, 40), 500, strength: 0.5);
  trainWindow(c, _window, t, blind: 0.55, moonX: 0.4);
  _jacket(c);
  _timetable(c);
  _keyCabinet(c);
  _desk(c);
  _stool(c);
  fingerprintKit(c, const Rect.fromLTRB(52, 138, 138, 168));
  paper(c, const Rect.fromLTRB(96, 118, 150, 134), turn: 0.1, color: const Color(0xFFF4F0E4), seed: 101, ink: const Color(0xFF2A2A34));
  finish(c, v);
}

void glowStaff(Canvas c, Rect v, double t) {
  windowGlow(c, _window, t, blind: 0.55, floorY: -70, lean: 10, strength: 0.8);
  // The desk lamp's pool, and the radio's charging light.
  lampGlow(c, _lampHead.translate(0, 8), 160, kLamp);
  lampGlow(c, _lampHead.translate(4, 6), 30, const Color(0xFFFFE8C0));
  c.drawOval(Rect.fromCenter(center: Offset(_lampHead.dx + 30, _deskTop + 4), width: 180, height: 26), Paint()..shader = Gradient.radial(Offset(_lampHead.dx + 30, _deskTop + 4), 90, const [Color(0x55FFC27A), Color(0x00FFC27A)]));
  led(c, _radioLed, const Color(0xFFFF4A3A), t, rate: 0.8, radius: 22);
  led(c, const Offset(-8, -66), const Color(0xFF4CE07A), t, rate: 0.25, phase: 0.4, radius: 16);
}

void _jacket(Canvas c) {
  // Roslan's spare jacket, navy wool, on its brass hook; the left cuff torn.
  brass(c, const Offset(-156, -276), 4);
  brass(c, const Offset(-104, -276), 4);
  final coat = Path()
    ..moveTo(-156, -274)
    ..quadraticBezierTo(-178, -268, -184, -244)
    ..lineTo(-190, -150)
    ..lineTo(-124, -146)
    ..lineTo(-128, -244)
    ..quadraticBezierTo(-134, -268, -156, -274)
    ..close();
  final b = coat.getBounds();
  wallShadow(c, b.deflate(6));
  c.drawPath(coat, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, [lighten(kNavy, 0.18), kNavy, darken(kNavy, 0.35)], const [0, 0.5, 1]));
  // Lapels, brass buttons and an epaulette.
  c.drawPath(Path()
    ..moveTo(-164, -268)
    ..lineTo(-156, -226)
    ..lineTo(-148, -268), stroke(darken(kNavy, 0.4), 2));
  for (var k = 0; k < 3; k++) {
    brass(c, Offset(-152, -220 + k * 22.0), 2.4);
  }
  c.drawLine(const Offset(-182, -262), const Offset(-168, -266), stroke(kBrass, 3));
  // The left sleeve hangs at the front; its cuff torn, threads loose.
  c.drawLine(const Offset(-182, -240), const Offset(-186, -156), stroke(darken(kNavy, 0.1), 14));
  c.drawLine(const Offset(-193, -158), const Offset(-179, -156), stroke(darken(kNavy, 0.45), 3));
  for (var k = 0; k < 4; k++) {
    c.drawPath(Path()
      ..moveTo(-190 + k * 3.0, -154)
      ..quadraticBezierTo(-192 + k * 4.0, -148, -188 + k * 3.0, -142 + k * 2.0), stroke(const Color(0xFF3A4A7A), 1));
  }
  // His cap on the second hook.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-120, -278, -88, -262), const Radius.circular(5)), fill(const Color(0xFF16203A)));
  c.drawRect(const Rect.fromLTRB(-122, -264, -86, -259), fill(const Color(0xFF0C0C10)));
  c.drawCircle(const Offset(-104, -271), 2.6, fill(kBrass));
}

void _timetable(Canvas c) {
  // The line's timetable, pinned over the desk.
  const r = Rect.fromLTRB(-96, -214, -10, -126);
  wallShadow(c, r, dx: 2, dy: 3);
  c.drawRect(r, fill(const Color(0xFFF2ECDA)));
  c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + 10), fill(const Color(0xFF2A4A8A)));
  for (var k = 0; k < 11; k++) {
    final y = r.top + 16 + k * 6.6;
    c.drawLine(Offset(r.left + 5, y), Offset(r.left + 44, y), stroke(const Color(0xFF4A4A56), 1.2));
    c.drawLine(Offset(r.right - 30, y), Offset(r.right - 6, y), stroke(const Color(0xFF4A4A56), 1.2));
  }
  for (final p in [r.topLeft.translate(4, 4), r.topRight.translate(-4, 4)]) {
    c.drawCircle(p, 2.4, fill(const Color(0xFFC0302A)));
  }
}

void _keyCabinet(Canvas c) {
  // The staff key cabinet: a glazed steel box of hooks, each with a name.
  const r = Rect.fromLTRB(102, -232, 190, -108);
  wallShadow(c, r);
  shadedRect(c, r, const Color(0xFF5A6A62), radius: 3);
  const inner = Rect.fromLTRB(110, -224, 182, -116);
  c.drawRect(inner, fill(const Color(0xFF2A302C)));
  for (var row = 0; row < 3; row++) {
    for (var col = 0; col < 4; col++) {
      final x = inner.left + 10 + col * 17.0, y = inner.top + 10 + row * 34.0;
      c.drawCircle(Offset(x, y), 1.6, fill(kBrass));
      if (!(row == 1 && col == 2)) {
        c.drawLine(Offset(x, y), Offset(x, y + 6), stroke(const Color(0xFFB0B4B8), 1));
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 2.5, y + 6, 5, 10), const Radius.circular(2)), fill(kBrass));
      }
      c.drawRect(Rect.fromLTWH(x - 6, y + 20, 12, 5), fill(const Color(0xFFE8E2D0)));
    }
  }
  // Glass, and a padlock on the hasp.
  c.drawRect(inner, fill(const Color(0x1AC8E0F0)));
  c.drawLine(inner.topLeft.translate(8, 4), inner.bottomLeft.translate(26, -4), stroke(const Color(0x22FFFFFF), 6));
  c.drawArc(const Rect.fromLTRB(180, -176, 192, -162), pi, pi, false, stroke(const Color(0xFFB0B4B8), 2.2));
  shadedRect(c, const Rect.fromLTRB(178, -170, 194, -156), kBrass, radius: 2);
}

void _desk(Canvas c) {
  const wood = Color(0xFF5A3620);
  // Kneehole on the left, a bank of drawers on the right, two pulled out.
  contactShadow(c, const Rect.fromLTRB(-176, _floorY - 8, 186, _floorY + 6), opacity: 0.6);
  c.drawRect(const Rect.fromLTRB(-168, _deskTop + 10, 8, _floorY), fill(const Color(0xFF140C08)));
  shadedRect(c, const Rect.fromLTRB(-174, _deskTop + 10, -162, _floorY), wood, light: Alignment.centerLeft);
  shadedRect(c, const Rect.fromLTRB(8, _deskTop + 10, 186, _floorY), wood);
  for (var k = 0; k < 2; k++) {
    final d = Rect.fromLTWH(14, 4 + k * 28.0, 166, 24);
    shadedRect(c, d, darken(wood, 0.1), light: Alignment.bottomRight);
    brass(c, d.center, 2.6);
  }
  shadedRect(c, const Rect.fromLTRB(-180, _deskTop, 192, _deskTop + 12), lighten(wood, 0.08), light: Alignment.topCenter);
  c.drawLine(const Offset(-180, _deskTop), const Offset(192, _deskTop), stroke(const Color(0x55F0D8A0), 1));
  _drawer(c, const Rect.fromLTRB(20, -40, 92, -4), (c, r) {
    // His staff badge, face down.
    c.save();
    c.translate(r.center.dx, r.center.dy + 3);
    c.rotate(0.12);
    shadedRect(c, const Rect.fromLTRB(-16, -8, 16, 8), const Color(0xFFE8E4DA), radius: 2);
    c.drawRect(const Rect.fromLTRB(-12, -4, 12, -1), fill(const Color(0x33000000)));
    c.restore();
  });
  _drawer(c, const Rect.fromLTRB(108, -40, 172, -4), (c, r) {
    // Nurul's master key on its pink lanyard.
    c.drawPath(Path()
      ..moveTo(r.left + 6, r.top + 10)
      ..quadraticBezierTo(r.center.dx, r.bottom + 4, r.right - 8, r.top + 12), stroke(const Color(0xFFE86AA0), 2.6));
    c.drawCircle(Offset(r.right - 8, r.top + 14), 3, stroke(kBrass, 1.6));
    c.drawLine(Offset(r.right - 10, r.top + 17), Offset(r.right - 22, r.top + 24), stroke(kBrass, 3));
    c.drawCircle(Offset(r.right - 8, r.top + 15), 4.4, fill(kBrass));
    c.drawCircle(Offset(r.right - 8, r.top + 15), 1.6, fill(const Color(0xFF3A2A10)));
    c.drawLine(Offset(r.right - 20, r.top + 24), Offset(r.right - 20, r.top + 28), stroke(kBrass, 2));
  });
  // Ticket pads, a thermos of kopi, and the radio on its charger.
  for (var k = 0; k < 3; k++) {
    final p = Rect.fromLTWH(-166 + k * 4.0, _deskTop - 6 - k * 5.0, 44, 6);
    shadedRect(c, p, k == 1 ? const Color(0xFFE8C8A0) : const Color(0xFFF0EAD8), light: Alignment.topCenter);
  }
  const thermos = Rect.fromLTRB(-84, -122, -64, _deskTop);
  c.drawRRect(RRect.fromRectAndRadius(thermos, const Radius.circular(5)), Paint()..shader = Gradient.linear(thermos.centerLeft, thermos.centerRight, const [Color(0xFF3A6A9A), Color(0xFF8AB0D0), Color(0xFF2A4A6A)], const [0, 0.35, 1]));
  c.drawRect(const Rect.fromLTRB(-82, -132, -66, -120), fill(const Color(0xFFB8BEC4)));
  c.drawRect(const Rect.fromLTRB(-84, -92, -64, -86), fill(const Color(0xFFE8E4DA)));
  shadedRect(c, const Rect.fromLTRB(-46, -72, 6, _deskTop), const Color(0xFF2A2C30), light: Alignment.topCenter, radius: 2);
  const radio = Rect.fromLTRB(-36, -118, -12, -70);
  shadedRect(c, radio, const Color(0xFF1E2024), radius: 3);
  c.drawLine(const Offset(-30, -118), const Offset(-30, -150), stroke(const Color(0xFF1A1A1C), 3));
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(radio.left + 5, radio.top + 22 + k * 4.0), Offset(radio.right - 5, radio.top + 22 + k * 4.0), stroke(const Color(0xFF3A3C40), 1.5));
  }
  c.drawRect(Rect.fromLTRB(radio.left + 4, radio.top + 6, radio.right - 4, radio.top + 14), fill(const Color(0xFF4A6A4A)));
  c.drawCircle(_radioLed, 1.8, fill(const Color(0xFF8A2A1A)));
  // The desk lamp, a gooseneck bending over the pads.
  c.drawOval(const Rect.fromLTRB(-160, _deskTop - 6, -132, _deskTop + 2), fill(const Color(0xFF2A2C30)));
  c.drawPath(Path()
    ..moveTo(-146, _deskTop - 4)
    ..quadraticBezierTo(-150, -130, -128, -120), stroke(const Color(0xFF3A3C40), 3));
  final shade = Path()
    ..moveTo(_lampHead.dx - 8, _lampHead.dy - 8)
    ..lineTo(_lampHead.dx + 8, _lampHead.dy - 10)
    ..lineTo(_lampHead.dx + 16, _lampHead.dy + 6)
    ..lineTo(_lampHead.dx - 10, _lampHead.dy + 8)
    ..close();
  c.drawPath(shade, fill(const Color(0xFF2A5A3A)));
  c.drawOval(Rect.fromCenter(center: _lampHead.translate(3, 7), width: 24, height: 5), fill(const Color(0xFFFFF0C8)));
}

void _drawer(Canvas c, Rect r, void Function(Canvas c, Rect inside) contents) {
  // An open drawer seen from above: its box, its contents, its front.
  final box = Path()
    ..moveTo(r.left + 4, r.top)
    ..lineTo(r.right - 4, r.top)
    ..lineTo(r.right, r.bottom - 8)
    ..lineTo(r.left, r.bottom - 8)
    ..close();
  c.drawPath(box, fill(const Color(0xFF3A2414)));
  c.drawPath(Path()
    ..moveTo(r.left + 8, r.top + 4)
    ..lineTo(r.right - 8, r.top + 4)
    ..lineTo(r.right - 4, r.bottom - 10)
    ..lineTo(r.left + 4, r.bottom - 10)
    ..close(), fill(const Color(0xFF6A4A30)));
  contents(c, Rect.fromLTRB(r.left + 6, r.top + 4, r.right - 6, r.bottom - 10));
  final front = Rect.fromLTRB(r.left - 2, r.bottom - 10, r.right + 2, r.bottom + 6);
  shadedRect(c, front, const Color(0xFF5A3620), light: Alignment.topCenter);
  brass(c, front.center, 2.6);
}

void _stool(Canvas c) {
  // A tip-up stool, Roslan's log open on it.
  for (final x in const [-146.0, -44.0]) {
    c.drawLine(Offset(x, 110), Offset(x + (x < -100 ? -6 : 6), 168), stroke(kSteel, 4));
  }
  contactShadow(c, const Rect.fromLTRB(-158, 160, -32, 172), opacity: 0.45);
  final top = Path()
    ..moveTo(-150, 94)
    ..lineTo(-40, 94)
    ..lineTo(-34, 112)
    ..lineTo(-156, 112)
    ..close();
  c.drawPath(top, fill(const Color(0xFF2A3A4A)));
  shadedRect(c, const Rect.fromLTRB(-156, 112, -34, 118), const Color(0xFF1E2A36));
  for (final side in [const Rect.fromLTRB(-144, 82, -96, 112), const Rect.fromLTRB(-96, 82, -48, 112)]) {
    c.drawRect(side.shift(const Offset(1, 2)), fill(const Color(0x44000000)));
    c.drawRect(side, fill(const Color(0xFFF2ECD8)));
    typeLines(c, side.deflate(5), color: const Color(0xFF4A4A5A), step: 3.6, seed: side.left.toInt().abs(), weight: 1);
  }
  c.drawLine(const Offset(-96, 82), const Offset(-96, 112), stroke(const Color(0x55000000), 1.2));
}
