import 'dart:math';
import 'dart:ui';

import '../../scene/room_art.dart';

/// Drawings for Menara Seri: a glass penthouse above Kuala Lumpur at night,
/// the building's back rooms, the police incident room and KLIA.

void registerPenthouseArt() {
  registerRoomArt('pf_living', _living);
  registerRoomArt('pf_balcony', _balcony);
  registerRoomArt('pf_study', _study);
  registerRoomArt('pf_lift', _liftLobby);
  registerRoomArt('pf_security', _security);
  registerRoomArt('pf_basement', _basement);
  registerRoomArt('pf_incident', _incident);
  registerRoomArt('pf_gate', _gate);
}

Paint _p(Color c) => Paint()..color = c;

/// City lights through glass: towers with lit windows, the twin towers far off.
void _skyline(Canvas c, Rect r, double t) {
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF0B1230), Color(0xFF2A2350)]));
  final rng = Random(7);
  for (var i = 0; i < 14; i++) {
    final w = 20 + rng.nextDouble() * 30;
    final h = r.height * (0.3 + rng.nextDouble() * 0.6);
    final x = r.left + i * r.width / 14;
    final tower = Rect.fromLTWH(x, r.bottom - h, w, h);
    c.drawRect(tower, _p(const Color(0xFF151A33)));
    for (var y = tower.top + 6; y < tower.bottom - 4; y += 10) {
      for (var wx = tower.left + 4; wx < tower.right - 4; wx += 8) {
        if (rng.nextDouble() < 0.45) c.drawRect(Rect.fromLTWH(wx, y, 3, 4), _p(const Color(0xAAFFD58A)));
      }
    }
  }
  // Twin towers, with a blinking light on top.
  for (final dx in [-18.0, 18.0]) {
    final base = Offset(r.center.dx + 60 + dx, r.bottom);
    final path = Path()
      ..moveTo(base.dx - 9, base.dy)
      ..lineTo(base.dx - 6, base.dy - r.height * 0.85)
      ..lineTo(base.dx, base.dy - r.height * 0.95)
      ..lineTo(base.dx + 6, base.dy - r.height * 0.85)
      ..lineTo(base.dx + 9, base.dy)
      ..close();
    c.drawPath(path, _p(const Color(0xFF8C9BC4)));
  }
  if ((t * 1.2) % 1 < 0.5) c.drawCircle(Offset(r.center.dx + 42, r.bottom - r.height * 0.96), 3, _p(const Color(0xFFFF4D4D)));
}

void _floor(Canvas c, Rect v, double y, Color color) {
  c.drawRect(Rect.fromLTRB(v.left, y, v.right, v.bottom), _p(color));
  final line = Paint()
    ..color = const Color(0x22FFFFFF)
    ..strokeWidth = 1;
  for (var x = v.left; x < v.right; x += 60) {
    c.drawLine(Offset(x, y), Offset(x * 1.5, v.bottom), line);
  }
}

void _door(Canvas c, Rect r, {Color color = const Color(0xFF3A3F4A)}) {
  c.drawRect(r, _p(color));
  c.drawRect(r.deflate(6), _p(Color.lerp(color, const Color(0xFF000000), 0.2)!));
  c.drawRect(Rect.fromLTWH(r.right - 14, r.center.dy - 3, 8, 6), _p(const Color(0xFFC0C6D0)));
}

void _living(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF1C1F2B)));
  _skyline(c, Rect.fromLTRB(v.left, v.top + 40, v.right, -40), t);
  for (var x = v.left; x < v.right; x += 105) {
    c.drawRect(Rect.fromLTWH(x, v.top + 40, 4, -40 - v.top - 40), _p(const Color(0xFF2E3344)));
  }
  _floor(c, v, -40, const Color(0xFF3B3430));
  _door(c, const Rect.fromLTWH(-210, -160, 50, 240));
  c.drawRect(const Rect.fromLTWH(150, -200, 60, 260), _p(const Color(0x335A7BB5)));
  // Sofa, party table with cake, the bar.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-190, 100, 180, 90), const Radius.circular(18)), _p(const Color(0xFF5A4E8A)));
  c.drawRect(const Rect.fromLTWH(-60, 200, 120, 50), _p(const Color(0xFF2A2A2A)));
  c.drawRect(const Rect.fromLTWH(-20, 186, 40, 16), _p(const Color(0xFF2ECC71)));
  c.drawRect(const Rect.fromLTWH(90, 40, 120, 110), _p(const Color(0xFF26201C)));
  for (var i = 0; i < 5; i++) {
    c.drawRect(Rect.fromLTWH(100 + i * 20.0, 22, 8, 22), _p(Color.lerp(const Color(0xFF7FA88A), const Color(0xFFB0678E), i / 4)!));
  }
  // Someone standing by the bar, and a guard's tablet by the door.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(35, 160, 40, 110), const Radius.circular(14)), _p(const Color(0xFF2F3A55)));
  c.drawCircle(const Offset(55, 150), 14, _p(const Color(0xFFC49A7A)));
  c.drawRect(const Rect.fromLTWH(-196, 236, 52, 32), _p(const Color(0xFF111111)));
  c.drawRect(const Rect.fromLTWH(-192, 240, 44, 24), _p(const Color(0xFF3B6BD6)));
  _door(c, const Rect.fromLTWH(-60, 300, 120, 60), color: const Color(0xFF4A3B2E));
}

void _balcony(Canvas c, Rect v, double t) {
  _skyline(c, Rect.fromLTRB(v.left, v.top, v.right, 140), t);
  c.drawRect(Rect.fromLTRB(v.left, 140, v.right, v.bottom), _p(const Color(0xFF4B4F58)));
  // Glass rail along the edge.
  c.drawRect(const Rect.fromLTWH(-210, 110, 420, 50), _p(const Color(0x445A7BB5)));
  c.drawRect(const Rect.fromLTWH(-210, 106, 420, 6), _p(const Color(0xFFB8C2D0)));
  // Police tape.
  final tape = Paint()
    ..color = const Color(0xFFF2C94C)
    ..strokeWidth = 8;
  c.drawLine(const Offset(-210, 90), const Offset(210, 70), tape);
  // Planter, lounge chairs, side table with a glass, the door's lock panel.
  c.drawRect(const Rect.fromLTWH(-195, 150, 70, 80), _p(const Color(0xFF6B4A33)));
  c.drawCircle(const Offset(-160, 135), 30, _p(const Color(0xFF2E7D32)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-50, 10, 100, 60), const Radius.circular(10)), _p(const Color(0xFFDADADA)));
  // Side table with Sofia's wine glass: a red lipstick mark on the rim.
  c.drawRect(const Rect.fromLTWH(90, 92, 90, 10), _p(const Color(0xFF8C8C8C)));
  c.drawRect(const Rect.fromLTWH(132, 102, 6, 40), _p(const Color(0xFF6E6E6E)));
  final glass = Path()
    ..moveTo(115, 58)
    ..lineTo(135, 58)
    ..lineTo(131, 80)
    ..lineTo(119, 80)
    ..close();
  c.drawPath(glass, _p(const Color(0x99E8F0FF)));
  c.drawLine(const Offset(125, 80), const Offset(125, 90), Paint()
    ..color = const Color(0xCCE8F0FF)
    ..strokeWidth = 2);
  c.drawLine(const Offset(119, 91), const Offset(131, 91), Paint()
    ..color = const Color(0xCCE8F0FF)
    ..strokeWidth = 2);
  c.drawOval(const Rect.fromLTWH(116, 66, 18, 8), _p(const Color(0xAA5A0E1E)));
  c.drawLine(const Offset(117, 59), const Offset(126, 59), Paint()
    ..color = const Color(0xFFD7263D)
    ..strokeWidth = 3);
  // Black heel scuffs on the rail's top bar.
  final scuff = Paint()
    ..color = const Color(0xFF151515)
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  for (final (x, len) in [(36.0, 18.0), (52.0, 26.0), (74.0, 14.0), (86.0, 10.0)]) {
    c.drawLine(Offset(x, 110), Offset(x + len, 118), scuff);
  }
  // A smudged handprint on the glass: palm and fingers.
  final smudge = Paint()..color = const Color(0x88F5F8FF);
  c.drawOval(const Rect.fromLTWH(-62, 134, 30, 20), smudge);
  for (var i = 0; i < 4; i++) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-62 + i * 8.0, 121 - (i == 1 || i == 2 ? 3 : 0), 6, 15), const Radius.circular(3)), smudge);
  }
  // The smart-lock panel by the door: a red "locked" light and a small screen.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-208, -70, 28, 62), const Radius.circular(4)), _p(const Color(0xFF1E1E22)));
  c.drawRect(const Rect.fromLTWH(-204, -62, 20, 18), _p(const Color(0xFF16325C)));
  c.drawCircle(const Offset(-194, -30), 6, _p(const Color(0xFFE5484D)));
  c.drawCircle(const Offset(-194, -30), 10, _p(const Color(0x33E5484D)));
  // Danial's phone, face up, its screen cracked.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-30, 250, 40, 24), const Radius.circular(4)), _p(const Color(0xFF0E0E10)));
  c.drawRect(const Rect.fromLTWH(-27, 253, 34, 18), _p(const Color(0xFF22324F)));
  final crack = Paint()
    ..color = const Color(0xCCFFFFFF)
    ..strokeWidth = 1;
  c.drawLine(const Offset(-20, 253), const Offset(-8, 262), crack);
  c.drawLine(const Offset(-8, 262), const Offset(4, 255), crack);
  c.drawLine(const Offset(-8, 262), const Offset(-4, 271), crack);
  // The silver cufflink, half under the planter.
  c.drawCircle(const Offset(-157, 224), 8, _p(const Color(0xFFB8BEC8)));
  c.drawCircle(const Offset(-157, 224), 5, _p(const Color(0xFF8A919C)));
  c.drawCircle(const Offset(-159, 222), 2, _p(const Color(0xFFFFFFFF)));
  c.drawLine(const Offset(-150, 226), const Offset(-143, 230), Paint()
    ..color = const Color(0xFFB8BEC8)
    ..strokeWidth = 2);
  // Ashtray with one lipstick-stained cigarette.
  c.drawOval(const Rect.fromLTWH(140, 250, 30, 16), _p(const Color(0xFF6B6B6B)));
  c.drawLine(const Offset(146, 255), const Offset(164, 252), Paint()
    ..color = const Color(0xFFEDEDED)
    ..strokeWidth = 3);
  c.drawCircle(const Offset(146, 255), 2, _p(const Color(0xFFD7263D)));
}

void _study(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF232A2A)));
  _floor(c, v, 100, const Color(0xFF3A3028));
  c.drawRect(const Rect.fromLTWH(-205, -200, 70, 240), _p(const Color(0xFF3E2E22)));
  for (var i = 0; i < 4; i++) {
    c.drawRect(Rect.fromLTWH(-200, -190 + i * 58.0, 60, 44), _p(Color.lerp(const Color(0xFF5A1E1E), const Color(0xFF2B3A4A), i / 3)!));
  }
  // Glass door to the balcony.
  c.drawRect(const Rect.fromLTWH(150, -160, 60, 260), _p(const Color(0x445A7BB5)));
  _skyline(c, const Rect.fromLTWH(154, -156, 52, 140), t);
  // Desk, the empty charging dock, Danial's phone in an evidence bag, the shredder.
  c.drawRect(const Rect.fromLTWH(-100, 60, 200, 70), _p(const Color(0xFF4A3426)));
  c.drawRect(const Rect.fromLTWH(-80, 42, 36, 18), _p(const Color(0xFF555555)));
  c.drawRect(const Rect.fromLTWH(12, 40, 40, 22), _p(const Color(0x66FFFFFF)));
  c.drawRect(const Rect.fromLTWH(18, 44, 28, 14), _p(const Color(0xFF111111)));
  c.drawRect(const Rect.fromLTWH(120, 130, 50, 70), _p(const Color(0xFF2B2B2B)));
  c.drawRect(const Rect.fromLTWH(124, 126, 42, 8), _p(const Color(0xFF555555)));
}

void _liftLobby(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF2B2E36)));
  _floor(c, v, 120, const Color(0xFF55585F));
  for (final x in [-150.0, 30.0]) {
    c.drawRect(Rect.fromLTWH(x, -180, 120, 300), _p(const Color(0xFF9EA4AE)));
    c.drawLine(Offset(x + 60, -180), Offset(x + 60, 120), Paint()
      ..color = const Color(0xFF6B7078)
      ..strokeWidth = 2);
  }
  c.drawRect(const Rect.fromLTWH(-30, -240, 60, 24), _p(const Color(0xFF111111)));
  // The corridor camera, with its little red light off.
  c.drawRect(const Rect.fromLTWH(150, -300, 40, 24), _p(const Color(0xFF1A1A1A)));
  c.drawCircle(const Offset(185, -288), 4, _p(const Color(0xFF444444)));
}

void _security(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF1E2228)));
  _floor(c, v, 140, const Color(0xFF34373D));
  for (var i = 0; i < 6; i++) {
    final r = Rect.fromLTWH(-190 + (i % 3) * 130.0, -280 + (i ~/ 3) * 110.0, 120, 96);
    c.drawRect(r, _p(const Color(0xFF0E0E0E)));
    c.drawRect(r.deflate(4), _p(i == 2 ? const Color(0xFF050505) : const Color(0xFF1F3A2A)));
    for (var y = r.top + 6; y < r.bottom - 4; y += 5) {
      c.drawLine(Offset(r.left + 4, y), Offset(r.right - 4, y), _p(const Color(0x11FFFFFF)));
    }
  }
  c.drawRect(const Rect.fromLTWH(-190, 40, 380, 60), _p(const Color(0xFF3A3026)));
  c.drawRect(const Rect.fromLTWH(-160, 20, 90, 24), _p(const Color(0xFFEDEDED)));
  c.drawRect(const Rect.fromLTWH(30, 10, 120, 34), _p(const Color(0xFF222831)));
}

void _basement(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF26282C)));
  _floor(c, v, 40, const Color(0xFF3C3F44));
  final stripe = Paint()
    ..color = const Color(0xFFF2C94C)
    ..strokeWidth = 4;
  for (var x = -200.0; x < 210; x += 80) {
    c.drawLine(Offset(x, 60), Offset(x + 20, v.bottom), stripe);
  }
  // Kamal's black car and a row of staff lockers.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-190, 120, 220, 90), const Radius.circular(20)), _p(const Color(0xFF111418)));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-150, 90, 140, 50), const Radius.circular(14)), _p(const Color(0xFF1C222A)));
  for (var i = 0; i < 4; i++) {
    c.drawRect(Rect.fromLTWH(60 + i * 36.0, -160, 32, 180), _p(const Color(0xFF4A5868)));
    c.drawRect(Rect.fromLTWH(84 + i * 36.0, -80, 4, 14), _p(const Color(0xFFB0B8C0)));
  }
}

void _incident(Canvas c, Rect v, double t) {
  c.drawRect(v, _p(const Color(0xFF2A2D33)));
  _floor(c, v, 120, const Color(0xFF3C3A36));
  // The evidence board, a table with laptops and papers.
  c.drawRect(const Rect.fromLTWH(-190, -300, 380, 220), _p(const Color(0xFF8A6A45)));
  for (var i = 0; i < 8; i++) {
    c.drawRect(Rect.fromLTWH(-175 + (i % 4) * 92.0, -285 + (i ~/ 4) * 100.0, 70, 60), _p(const Color(0xFFF3EBD8)));
  }
  c.drawRect(const Rect.fromLTWH(-160, 140, 320, 80), _p(const Color(0xFF4A3B2E)));
  c.drawRect(const Rect.fromLTWH(-130, 118, 80, 30), _p(const Color(0xFF1C1F26)));
  c.drawRect(const Rect.fromLTWH(30, 124, 90, 24), _p(const Color(0xFFEDEDED)));
}

void _gate(Canvas c, Rect v, double t) {
  c.drawRect(v, Paint()..shader = Gradient.linear(v.topCenter, v.bottomCenter, const [Color(0xFF4A6FA5), Color(0xFFF2B37A)]));
  c.drawRect(Rect.fromLTRB(v.left, 60, v.right, v.bottom), _p(const Color(0xFF7A7E86)));
  // A plane at the window, and the gate sign.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-160, -120, 320, 50), const Radius.circular(25)), _p(const Color(0xFFEDEDED)));
  c.drawRect(const Rect.fromLTWH(-20, -170, 60, 60), _p(const Color(0xFFEDEDED)));
  c.drawRect(const Rect.fromLTWH(-90, -300, 180, 50), _p(const Color(0xFF1A1A1A)));
  c.drawRect(const Rect.fromLTWH(-80, -292, 30, 34), _p(const Color(0xFFF2C94C)));
}
