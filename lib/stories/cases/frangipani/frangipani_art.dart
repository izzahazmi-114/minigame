import 'dart:math';
import 'dart:ui';

import '../../scene/room_art.dart';

/// Drawings for Villa Kemboja's rooms. Everything is simple shapes: the
/// darkness and the torch do most of the work.

const Color _wallA = Color(0xFF3B2A26);
const Color _wallB = Color(0xFF2E211E);
const Color _wood = Color(0xFF4A3021);
const Color _woodDark = Color(0xFF2C1C13);

void registerFrangipaniArt() {
  registerRoomArt('foyer', _foyer);
  registerRoomArt('dining', _dining);
  registerRoomArt('fuse_room', _fuseRoom);
  registerRoomArt('bedroom', _bedroom);
  registerRoomArt('kitchen', _kitchen);
  registerRoomArt('study', _study);
  registerRoomArt('drawing_room', _drawingRoom);
  registerRoomArt('garden', _garden);
  registerRoomArt('guest_wing', _guestWing);
}

Paint _p(Color c) => Paint()..color = c;

/// Panelled colonial walls down to [floorY], then floorboards.
void _room(Canvas c, Rect v, {double floorY = 120, Color wall = _wallA}) {
  c.drawRect(Rect.fromLTRB(v.left, v.top, v.right, floorY), _p(wall));
  for (var x = v.left + 10; x < v.right; x += 70) {
    c.drawRect(Rect.fromLTWH(x, floorY - 150, 56, 120), _p(_wallB));
  }
  c.drawRect(Rect.fromLTRB(v.left, floorY - 12, v.right, floorY), _p(_woodDark));
  c.drawRect(Rect.fromLTRB(v.left, floorY, v.right, v.bottom), _p(_wood));
  final line = Paint()
    ..color = const Color(0x44000000)
    ..strokeWidth = 2;
  for (var x = v.left - 200; x < v.right + 200; x += 44) {
    c.drawLine(Offset(x, floorY), Offset(x * 1.6, v.bottom), line);
  }
}

/// A shuttered window with rain and the odd flash of lightning.
void _window(Canvas c, Rect r, double t, {bool open = false}) {
  final flash = (t % 9.0) < 0.09 || ((t + 0.2) % 9.0) < 0.05;
  c.drawRect(r.inflate(8), _p(_woodDark));
  c.drawRect(r, _p(flash ? const Color(0xFFBFD4E8) : const Color(0xFF141C26)));
  final rain = Paint()
    ..color = const Color(0x55A9C1D6)
    ..strokeWidth = 1.2;
  for (var i = 0; i < 14; i++) {
    final x = r.left + (i * 37 % r.width);
    final y = r.top + ((i * 53 + t * 420) % r.height);
    c.drawLine(Offset(x, y), Offset(x - 3, min(r.bottom, y + 12)), rain);
  }
  if (open) {
    c.drawRect(Rect.fromLTWH(r.left - 30, r.top, 28, r.height), _p(const Color(0xFF5A3A22)));
    c.drawRect(Rect.fromLTWH(r.right + 2, r.top, 28, r.height), _p(const Color(0xFF5A3A22)));
  } else {
    c.drawLine(r.topCenter, r.bottomCenter, Paint()
      ..color = _woodDark
      ..strokeWidth = 5);
  }
}

void _door(Canvas c, Rect r) {
  c.drawRect(r.inflate(6), _p(_woodDark));
  c.drawRect(r, _p(const Color(0xFF5A3A22)));
  c.drawRect(r.deflate(12), _p(const Color(0xFF4A2F1C)));
  c.drawCircle(Offset(r.right - 14, r.center.dy), 4, _p(const Color(0xFFC9A15B)));
}

void _frame(Canvas c, Rect r, Color inside) {
  c.drawRect(r.inflate(6), _p(const Color(0xFF8C6A35)));
  c.drawRect(r, _p(inside));
  c.drawOval(Rect.fromCenter(center: r.center.translate(0, -r.height * 0.1), width: r.width * 0.35, height: r.height * 0.45), _p(const Color(0x66D9C2A0)));
}

void _foyer(Canvas c, Rect v, double t) {
  _room(c, v);
  // Staircase rising to the right.
  for (var i = 0; i < 9; i++) {
    c.drawRect(Rect.fromLTWH(40 + i * 18.0, 110 - i * 40.0, 210, 14), _p(_woodDark));
  }
  c.drawLine(const Offset(40, 70), const Offset(200, -280), Paint()
    ..color = const Color(0xFF6B4A2E)
    ..strokeWidth = 6);
  _door(c, const Rect.fromLTWH(-60, -40, 120, 160));
  _door(c, const Rect.fromLTWH(-205, -90, 36, 200));
  // Grandfather clock.
  c.drawRect(const Rect.fromLTWH(-175, -210, 44, 170), _p(const Color(0xFF3E2716)));
  c.drawCircle(const Offset(-153, -180), 15, _p(const Color(0xFFD8CBB4)));
  final a = sin(t * 3) * 0.3;
  c.drawLine(const Offset(-153, -150), Offset(-153 + sin(a) * 30, -150 + cos(a) * 60), Paint()
    ..color = const Color(0xFFC9A15B)
    ..strokeWidth = 3);
  _frame(c, const Rect.fromLTWH(-20, -200, 70, 54), const Color(0xFF4F5B4A));
  c.drawRect(const Rect.fromLTWH(-125, 150, 36, 60), _p(const Color(0xFF2B2B2B)));
}

void _dining(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF3A2424));
  _window(c, const Rect.fromLTWH(-150, -280, 110, 150), t);
  _window(c, const Rect.fromLTWH(40, -280, 110, 150), t);
  // Long table with candles.
  c.drawRect(const Rect.fromLTWH(-170, 130, 340, 110), _p(const Color(0xFF3E2716)));
  for (var i = 0; i < 4; i++) {
    final x = -120 + i * 80.0;
    c.drawRect(Rect.fromLTWH(x - 4, 140, 8, 30), _p(const Color(0xFFEDE4D3)));
    final f = 4 + sin(t * 9 + i) * 1.5;
    c.drawCircle(Offset(x, 135), f, _p(const Color(0xFFFFC46B)));
  }
  c.drawRect(const Rect.fromLTWH(-190, -20, 120, 90), _p(_woodDark));
  c.drawRect(const Rect.fromLTWH(150, 120, 40, 160), _p(const Color(0xFF5A1E1E)));
}

void _fuseRoom(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF2A2A2A), floorY: 160);
  c.drawRect(const Rect.fromLTWH(-80, -200, 160, 220), _p(const Color(0xFF4A4F55)));
  c.drawRect(const Rect.fromLTWH(-70, -190, 140, 200), _p(const Color(0xFF2B2F33)));
  for (var i = 0; i < 5; i++) {
    c.drawRect(Rect.fromLTWH(-58 + i * 26.0, -60, 14, 40), _p(const Color(0xFF6B1010)));
  }
  c.drawRect(const Rect.fromLTWH(110, -120, 90, 10), _p(_wood));
  c.drawRect(const Rect.fromLTWH(-190, 200, 50, 70), _p(const Color(0xFF39526B)));
  c.drawLine(const Offset(-165, 200), const Offset(-150, 60), Paint()
    ..color = _wood
    ..strokeWidth = 5);
}

void _bedroom(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF332A2E));
  _window(c, const Rect.fromLTWH(60, -290, 120, 170), t, open: true);
  // The bed and the shape under the sheet.
  c.drawRect(const Rect.fromLTWH(-190, 40, 250, 200), _p(const Color(0xFF3E2716)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-180, 50, 230, 180), const Radius.circular(18)), _p(const Color(0xFFD9D2C5)));
  c.drawOval(const Rect.fromLTWH(-150, 90, 170, 80), _p(const Color(0xFFC4BCAE)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-175, 55, 70, 40), const Radius.circular(10)), _p(const Color(0xFFEDEAE3)));
  // Bedside table, cup and clock.
  c.drawRect(const Rect.fromLTWH(80, 60, 70, 80), _p(_woodDark));
  c.drawRect(const Rect.fromLTWH(92, 38, 18, 22), _p(const Color(0xFFEDE4D3)));
  c.drawCircle(const Offset(132, 46), 13, _p(const Color(0xFFD8CBB4)));
  c.drawLine(const Offset(132, 46), const Offset(132, 36), Paint()
    ..color = const Color(0xFF111111)
    ..strokeWidth = 2);
  c.drawLine(const Offset(132, 46), const Offset(129, 39), Paint()
    ..color = const Color(0xFF111111)
    ..strokeWidth = 2);
  // Petals by the window.
  for (var i = 0; i < 7; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(100 + i * 13.0 - (i.isEven ? 0 : 6), 290 + (i % 3) * 9.0), width: 12, height: 7), _p(const Color(0xFFF5EBD8)));
  }
  c.drawRect(const Rect.fromLTWH(-200, -230, 80, 230), _p(_woodDark));
}

void _kitchen(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF3A3328), floorY: 140);
  // Shelf of jars.
  c.drawRect(const Rect.fromLTWH(-190, -150, 380, 10), _p(_wood));
  final jars = [const Color(0xFF4E7A3A), const Color(0xFFC9A15B), const Color(0xFFD99A2B), const Color(0xFFEDEDED)];
  for (var i = 0; i < 4; i++) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-170 + i * 95.0, -215, 56, 64), const Radius.circular(8)), _p(jars[i].withValues(alpha: 0.8)));
  }
  // Stove and tray.
  c.drawRect(const Rect.fromLTWH(-190, 150, 170, 120), _p(const Color(0xFF2B2B2B)));
  c.drawCircle(const Offset(-150, 170), 18, _p(const Color(0xFF111111)));
  c.drawCircle(const Offset(-70, 170), 18, _p(const Color(0xFF111111)));
  c.drawRect(const Rect.fromLTWH(40, 160, 140, 60), _p(const Color(0xFF8C6A35)));
  c.drawRect(const Rect.fromLTWH(70, 140, 22, 22), _p(const Color(0xFFEDE4D3)));
  c.drawOval(const Rect.fromLTWH(110, 140, 50, 26), _p(const Color(0xFFB0A89A)));
}

void _study(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF2A2E26));
  // Portraits.
  _frame(c, const Rect.fromLTWH(-180, -280, 90, 110), const Color(0xFF3E4A3A));
  _frame(c, const Rect.fromLTWH(-50, -260, 80, 64), const Color(0xFF4A3E3A));
  // The tall mirror.
  c.drawRect(const Rect.fromLTWH(110, -290, 80, 200), _p(const Color(0xFF8C6A35)));
  c.drawRect(const Rect.fromLTWH(116, -284, 68, 188), _p(const Color(0xFF6E7C86)));
  // Desk with the safe beside it.
  c.drawRect(const Rect.fromLTWH(-150, 90, 240, 80), _p(const Color(0xFF3E2716)));
  c.drawRect(const Rect.fromLTWH(-130, 70, 50, 26), _p(const Color(0xFF7A1C1C)));
  c.drawRect(const Rect.fromLTWH(110, 140, 80, 90), _p(const Color(0xFF35393D)));
  c.drawCircle(const Offset(150, 185), 16, _p(const Color(0xFFC9A15B)));
  // Bookshelf.
  c.drawRect(const Rect.fromLTWH(-205, -100, 60, 200), _p(_woodDark));
  for (var i = 0; i < 4; i++) {
    c.drawRect(Rect.fromLTWH(-200, -90 + i * 50.0, 50, 36), _p(Color.lerp(const Color(0xFF5A1E1E), const Color(0xFF2B3A4A), i / 3)!));
  }
  // Motto over the door.
  _door(c, const Rect.fromLTWH(-20, -90, 100, 200));
  c.drawRect(const Rect.fromLTWH(-30, -130, 120, 26), _p(const Color(0xFF5A3A22)));
}

void _drawingRoom(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF3A2A33));
  // Fireplace with dying embers.
  c.drawRect(const Rect.fromLTWH(-90, -60, 180, 180), _p(const Color(0xFF5A4A42)));
  c.drawRect(const Rect.fromLTWH(-60, 10, 120, 110), _p(const Color(0xFF110B09)));
  for (var i = 0; i < 6; i++) {
    final glow = 0.4 + 0.3 * sin(t * 4 + i * 1.3);
    c.drawCircle(Offset(-40 + i * 16.0, 108), 5, _p(Color.fromRGBO(224, 90, 40, glow)));
  }
  // Chairs in a half circle.
  for (var i = 0; i < 5; i++) {
    final x = -170 + i * 85.0;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 28, 190 + (i == 2 ? 30 : 0), 56, 70), const Radius.circular(10)), _p(const Color(0xFF5A1E2A)));
  }
  _window(c, const Rect.fromLTWH(120, -280, 80, 150), t);
}

void _garden(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF0D1410)));
  // Ground and wet path.
  c.drawRect(Rect.fromLTRB(v.left, 60, v.right, v.bottom), _p(const Color(0xFF1C2418)));
  final path = Path()
    ..moveTo(-40, v.bottom)
    ..lineTo(40, v.bottom)
    ..lineTo(20, 60)
    ..lineTo(-10, 60)
    ..close();
  c.drawPath(path, _p(const Color(0xFF3A3326)));
  // The great banyan.
  c.drawRect(const Rect.fromLTWH(60, -200, 70, 280), _p(const Color(0xFF2A1F16)));
  for (var i = 0; i < 9; i++) {
    final x = 50.0 + i * 11;
    c.drawLine(Offset(x, -180), Offset(x + sin(t * 0.6 + i) * 4, 70 + (i % 3) * 10), Paint()
      ..color = const Color(0xFF3B2E20)
      ..strokeWidth = 2);
  }
  c.drawOval(const Rect.fromLTWH(-60, -360, 320, 200), _p(const Color(0xFF14201A)));
  // The house's lit windows far off, and the gate.
  c.drawRect(const Rect.fromLTWH(-200, -120, 120, 90), _p(const Color(0xFF151313)));
  c.drawRect(const Rect.fromLTWH(-185, -100, 26, 30), _p(const Color(0x55FFC46B)));
  c.drawRect(const Rect.fromLTWH(-140, -100, 26, 30), _p(const Color(0x33FFC46B)));
  for (var i = 0; i < 6; i++) {
    c.drawRect(Rect.fromLTWH(-200 + i * 14.0, 200, 5, 90), _p(const Color(0xFF2B2B2B)));
  }
  final rain = Paint()
    ..color = const Color(0x44A9C1D6)
    ..strokeWidth = 1.2;
  for (var i = 0; i < 40; i++) {
    final x = v.left + (i * 53 % v.width);
    final y = v.top + ((i * 97 + t * 500) % v.height);
    c.drawLine(Offset(x, y), Offset(x - 3, y + 14), rain);
  }
}

void _guestWing(Canvas c, Rect v, double t) {
  _room(c, v, wall: const Color(0xFF2B2A33));
  _door(c, const Rect.fromLTWH(-205, -90, 40, 200));
  // A neat bed, a writing desk, a doctor's bag and shoes by the door.
  c.drawRect(const Rect.fromLTWH(40, 60, 160, 140), _p(const Color(0xFF3E2716)));
  c.drawRect(const Rect.fromLTWH(50, 70, 140, 120), _p(const Color(0xFFB8B0A2)));
  c.drawRect(const Rect.fromLTWH(-120, -40, 150, 70), _p(_woodDark));
  c.drawRect(const Rect.fromLTWH(-100, -60, 50, 24), _p(const Color(0xFFEDE4D3)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-150, 200, 90, 60), const Radius.circular(10)), _p(const Color(0xFF2B1A12)));
  c.drawRect(const Rect.fromLTWH(-30, 250, 34, 16), _p(const Color(0xFF1A1210)));
  c.drawRect(const Rect.fromLTWH(10, 252, 34, 16), _p(const Color(0xFF1A1210)));
  _window(c, const Rect.fromLTWH(60, -280, 110, 150), t);
}
