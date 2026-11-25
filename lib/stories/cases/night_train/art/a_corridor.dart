import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// The Carriage A corridor: varnished doors 3 to 8 under brass numbers, each
/// with a keycard reader, the linen cupboard standing ajar, a laundry
/// hamper with the conductor's clipboard, Roslan by the vestibule, and your
/// fingerprint kit on the runner. Dim night lights in the vaulted ceiling.

const double _floorY = -40;
const double _doorTop = -250;
const List<double> _doorX = [-126, -68, -10, 48, 106, 164];
const List<Offset> _nightLights = [Offset(-120, -338), Offset(60, -338)];

void paintCorridor(Canvas c, Rect v, double t) {
  ceiling(c, v, -300);
  panelling(c, Rect.fromLTRB(v.left, -300, v.right, _floorY), 'nt_corridor_wall', pitch: 58);
  floorPlane(c, v, _floorY, 'nt_corridor_floor', lino(runner: const Color(0xFF6A1E22), runnerTop: 130, runnerBottom: 290));
  kickPlate(c, v, _floorY);
  for (final p in _nightLights) {
    _nightLight(c, p);
  }
  for (var i = 0; i < _doorX.length; i++) {
    _door(c, i);
  }
  _cupboard(c);
  roomLight(c, v, const Offset(0, -200), 520, tint: kMoon, strength: 0.5);
  _hamper(c);
  fingerprintKit(c, const Rect.fromLTRB(-88, 178, -6, 208));
  standing(c, const Rect.fromLTRB(112, -40, 168, 130), suit: kNavy, cap: const Color(0xFF16203A), skin: kSkinDark);
  _sweep(c, v, t, 0.18);
  finish(c, v);
}

void glowCorridor(Canvas c, Rect v, double t) {
  for (final p in _nightLights) {
    lampGlow(c, p.translate(0, 6), 170, const Color(0xFF4A5E86));
    lampGlow(c, p.translate(0, 4), 40, const Color(0xFF9AB0D8));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: 46, height: 8), const Radius.circular(4)), fill(const Color(0xFFCAD8F0)));
  }
  // The card readers' green lights, one beside each door.
  for (var i = 0; i < _doorX.length; i++) {
    led(c, Offset(_doorX[i] + 49, -140), const Color(0xFF4CE07A), t, rate: 0.6, phase: i * 0.17, radius: 18);
  }
  _sweep(c, v, t, 0.22);
}

/// A passing lamp outside (behind you) throwing the corridor windows'
/// light across the doors for a moment.
void _sweep(Canvas c, Rect v, double t, double strength) {
  final s = passing(t);
  if (s <= 0) return;
  final p = ((t + 2.2) % 7.0) / 1.2;
  final x = v.right + 60 - p * (v.width + 200);
  for (final dx in [0.0, 150.0]) {
    final r = Rect.fromLTRB(x + dx, -300, x + dx + 70, _floorY + 40);
    c.drawRect(r, Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, [const Color(0x00FFC890), Color.fromRGBO(255, 200, 140, strength * s), const Color(0x00FFC890)]));
  }
}

void _nightLight(Canvas c, Offset p) {
  final r = Rect.fromCenter(center: p, width: 54, height: 14);
  shadedRect(c, r, const Color(0xFF8A8E92), radius: 4);
  c.drawRRect(RRect.fromRectAndRadius(r.deflate(3), const Radius.circular(3)), fill(const Color(0xFF8A9AB4)));
}

void _door(Canvas c, int i) {
  final x = _doorX[i];
  final r = Rect.fromLTRB(x + 3, _doorTop, x + 41, _floorY - 2);
  cabinDoor(c, r, handleLeft: false);
  // The brass number plate above the door.
  final plate = Rect.fromCenter(center: Offset(x + 22, -276), width: 28, height: 20);
  wallShadow(c, plate, dx: 2, dy: 3);
  c.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(10)), Paint()..shader = Gradient.linear(plate.topLeft, plate.bottomRight, const [Color(0xFFF6E1A8), kBrass, Color(0xFF7A5A28)], const [0, 0.5, 1]));
  digit(c, i + 3, plate.center);
  // Keycard reader beside the door.
  final reader = Rect.fromCenter(center: Offset(x + 49, -150), width: 8, height: 26);
  shadedRect(c, reader, const Color(0xFF2A2C30), radius: 2);
  c.drawRect(Rect.fromCenter(center: reader.center.translate(0, 4), width: 5, height: 10), fill(const Color(0xFF15161A)));
  c.drawCircle(Offset(x + 49, -140), 1.6, fill(const Color(0xFF2E9A50)));
}

void _cupboard(Canvas c) {
  const r = Rect.fromLTRB(-212, -298, -134, _floorY);
  shadedRect(c, r.inflate(4), kVarnishDeep);
  // The cupboard's insides: shelves of folded sheets and pillowcases.
  const inner = Rect.fromLTRB(-208, -290, -138, -50);
  c.drawRect(inner, fill(const Color(0xFF1A100A)));
  for (var s = 0; s < 5; s++) {
    final y = inner.top + 10 + s * 48.0;
    for (var k = 0; k < 4; k++) {
      final sheet = Rect.fromLTWH(inner.left + 4, y + 8 + k * 8.0, inner.width - 8 - hash(s * 5 + k) * 6, 7);
      shadedRect(c, sheet, k.isEven ? kCream : const Color(0xFFCBD4DC), light: Alignment.topCenter, radius: 3);
    }
    shadedRect(c, Rect.fromLTWH(inner.left, y + 42, inner.width, 5), kVarnish, light: Alignment.topCenter);
  }
  // The right leaf shut, the left leaf swung open towards you.
  final shut = Rect.fromLTRB(-172, -292, -138, -48);
  shadedRect(c, shut, kVarnish);
  c.drawRect(shut.deflate(5), stroke(darken(kVarnish, 0.35), 1.2));
  brass(c, Offset(shut.left + 6, -170), 2.6);
  final open = Path()
    ..moveTo(-208, -292)
    ..lineTo(-226, -306)
    ..lineTo(-226, -34)
    ..lineTo(-208, -48)
    ..close();
  c.drawPath(open, Paint()..shader = Gradient.linear(const Offset(-226, 0), const Offset(-208, 0), [lighten(kVarnish, 0.15), darken(kVarnish, 0.3)]));
  shadedRect(c, const Rect.fromLTRB(-212, -50, -134, _floorY), kVarnishDark);
  c.drawRect(const Rect.fromLTRB(-205, -40, -140, -10), Paint()..shader = Gradient.linear(const Offset(0, -40), const Offset(0, -10), const [Color(0x88000000), Color(0x00000000)]));
  // A sheet trailing from the open shelf.
  c.drawPath(Path()
    ..moveTo(-206, -90)
    ..quadraticBezierTo(-196, -70, -204, -52)
    ..lineTo(-188, -54)
    ..quadraticBezierTo(-186, -70, -190, -90)
    ..close(), fill(const Color(0xFFD8D2C0)));
}

void _hamper(Canvas c) {
  // A canvas laundry hamper on castors, with the clipboard hung on its rail.
  const body = Rect.fromLTRB(-204, 22, -92, 110);
  contactShadow(c, Rect.fromLTRB(body.left, body.bottom - 6, body.right, body.bottom + 8), opacity: 0.55);
  c.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(6)), Paint()..shader = Gradient.linear(body.topLeft, body.bottomRight, const [Color(0xFF9A9480), Color(0xFF5E5848)]));
  for (var x = body.left + 12; x < body.right; x += 18) {
    c.drawLine(Offset(x, body.top + 6), Offset(x + 2, body.bottom - 4), stroke(const Color(0x22000000), 2));
  }
  // Used sheets heaped above the rim.
  c.drawPath(Path()
    ..moveTo(body.left + 4, body.top + 4)
    ..quadraticBezierTo(body.left + 30, body.top - 22, body.center.dx, body.top - 10)
    ..quadraticBezierTo(body.right - 20, body.top - 26, body.right - 4, body.top + 4)
    ..close(), fill(const Color(0xFFCFC8B4)));
  shadedRect(c, Rect.fromLTRB(body.left - 3, body.top, body.right + 3, body.top + 5), kSteel, light: Alignment.topCenter, radius: 2);
  for (final x in [body.left + 10, body.right - 10]) {
    c.drawCircle(Offset(x, body.bottom + 4), 5, fill(const Color(0xFF1A1A1C)));
    c.drawCircle(Offset(x, body.bottom + 4), 2, fill(kSteel));
  }
  // The clipboard and its printout.
  c.save();
  c.translate(-145, 60);
  c.rotate(-0.03);
  const board = Rect.fromLTRB(-44, -19, 44, 19);
  c.drawRect(board.shift(const Offset(2, 3)), fill(const Color(0x66000000)));
  shadedRect(c, board, const Color(0xFF8A6438), radius: 2);
  const sheet = Rect.fromLTRB(-40, -14, 40, 17);
  c.drawRect(sheet, fill(const Color(0xFFF2EEE2)));
  typeLines(c, sheet.deflate(4), color: const Color(0xFF4A4E5A), step: 3.2, seed: 11, weight: 0.9);
  for (final y in [-4.0, 5.0]) {
    c.drawRect(Rect.fromLTRB(-36, y, 36, y + 2.4), fill(const Color(0x55E05A47)));
  }
  shadedRect(c, const Rect.fromLTRB(-12, -22, 12, -14), kSteel, radius: 2);
  c.restore();
}
