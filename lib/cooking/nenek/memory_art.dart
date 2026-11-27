import 'dart:math';
import 'dart:ui';

/// The old-photo scenes for each memory. Drawn in colour; the memory card
/// tints them sepia.
void paintNenekMemory(Canvas c, Size s, String sceneId) {
  final w = s.width, h = s.height;
  switch (sceneId) {
    case 'atuk_milo':
      // Sunset over the paddy field, Atuk with two glasses.
      _sky(c, s, const Color(0xFFF5A65B), const Color(0xFFFFE0A3));
      c.drawCircle(Offset(w * 0.75, h * 0.42), h * 0.12, Paint()..color = const Color(0xFFFFD36E));
      _ground(c, s, const Color(0xFF7FAE4E), h * 0.55);
      for (var x = 0.0; x < w; x += 14) {
        c.drawLine(Offset(x, h * 0.6), Offset(x + 4, h * 0.52), Paint()
          ..color = const Color(0xFF5E8C38)
          ..strokeWidth = 2);
      }
      _person(c, Offset(w * 0.35, h * 0.8), h * 0.32, const Color(0xFF3F7A57));
      _glass(c, Offset(w * 0.45, h * 0.66), h * 0.1);
      _glass(c, Offset(w * 0.5, h * 0.67), h * 0.1);
    case 'mama_onde':
      // A little girl at a pot with sugar popping out.
      _sky(c, s, const Color(0xFFE9C9A0), const Color(0xFFE9C9A0));
      _ground(c, s, const Color(0xFFC98B55), h * 0.7);
      _person(c, Offset(w * 0.3, h * 0.9), h * 0.28, const Color(0xFF5C6BC0));
      final pot = Rect.fromCenter(center: Offset(w * 0.62, h * 0.66), width: w * 0.32, height: h * 0.2);
      c.drawRRect(RRect.fromRectAndRadius(pot, const Radius.circular(10)), Paint()..color = const Color(0xFF5E6B73));
      for (var i = 0; i < 7; i++) {
        final a = -pi / 2 + (i - 3) * 0.35;
        final at = pot.topCenter + Offset(cos(a), sin(a)) * h * (0.15 + (i % 3) * 0.05);
        c.drawCircle(at, h * 0.03, Paint()..color = const Color(0xFF8B4A1C));
      }
    case 'mamak_stall':
      // The stall with its sign, a cook and a skinny customer.
      _sky(c, s, const Color(0xFF9FC7E0), const Color(0xFFDDEFF7));
      _ground(c, s, const Color(0xFFB0A28C), h * 0.75);
      final stall = Rect.fromLTWH(w * 0.1, h * 0.3, w * 0.55, h * 0.45);
      c.drawRect(stall, Paint()..color = const Color(0xFFE5C27C));
      c.drawRect(Rect.fromLTWH(stall.left - 8, stall.top - h * 0.1, stall.width + 16, h * 0.1), Paint()..color = const Color(0xFFD93B30));
      for (var i = 0; i < 6; i++) {
        c.drawRect(Rect.fromLTWH(stall.left + i * stall.width / 6, stall.top - h * 0.1, stall.width / 12, h * 0.1), Paint()..color = const Color(0xFFFFFFFF));
      }
      _person(c, Offset(w * 0.35, h * 0.75), h * 0.3, const Color(0xFFB0476B));
      _person(c, Offset(w * 0.8, h * 0.95), h * 0.42, const Color(0xFF3F7A57), thin: true);
    case 'school_gate':
      // Dawn, a school gate and a table of wrapped packets.
      _sky(c, s, const Color(0xFF7A8FC4), const Color(0xFFF7C99B));
      _ground(c, s, const Color(0xFF9C9C94), h * 0.72);
      final gate = Paint()
        ..color = const Color(0xFF3A3A3A)
        ..strokeWidth = 4;
      for (var x = w * 0.55; x < w * 0.95; x += 16) {
        c.drawLine(Offset(x, h * 0.35), Offset(x, h * 0.72), gate);
      }
      c.drawLine(Offset(w * 0.55, h * 0.35), Offset(w * 0.95, h * 0.35), gate);
      c.drawRect(Rect.fromLTWH(w * 0.08, h * 0.6, w * 0.4, h * 0.06), Paint()..color = const Color(0xFF8A5A33));
      for (var i = 0; i < 6; i++) {
        final r = Rect.fromLTWH(w * 0.1 + (i % 3) * w * 0.12, h * 0.52 - (i ~/ 3) * h * 0.07, w * 0.1, h * 0.07);
        c.drawPath(
          Path()
            ..moveTo(r.left, r.bottom)
            ..lineTo(r.center.dx, r.top)
            ..lineTo(r.right, r.bottom)
            ..close(),
          Paint()..color = const Color(0xFF3F8F3A),
        );
      }
      _person(c, Offset(w * 0.28, h * 0.98), h * 0.3, const Color(0xFFB0476B));
    case 'first_rendang':
      // A girl stirring a big pot beside her mother, steam rising.
      _sky(c, s, const Color(0xFFE9C9A0), const Color(0xFFE9C9A0));
      _ground(c, s, const Color(0xFFC98B55), h * 0.72);
      final pot = Rect.fromCenter(center: Offset(w * 0.5, h * 0.66), width: w * 0.36, height: h * 0.22);
      c.drawRRect(RRect.fromRectAndRadius(pot, const Radius.circular(14)), Paint()..color = const Color(0xFF3E474D));
      c.drawOval(Rect.fromCenter(center: pot.topCenter, width: pot.width, height: h * 0.06), Paint()..color = const Color(0xFF6E3219));
      for (var i = -1; i <= 1; i++) {
        final x = pot.center.dx + i * w * 0.08;
        c.drawPath(
          Path()
            ..moveTo(x, pot.top - 4)
            ..quadraticBezierTo(x + 10, pot.top - 30, x, pot.top - 56),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0x88FFFFFF),
        );
      }
      _person(c, Offset(w * 0.2, h * 0.98), h * 0.4, const Color(0xFF8D6E63));
      _person(c, Offset(w * 0.8, h * 0.95), h * 0.28, const Color(0xFFB0476B));
    default:
      _sky(c, s, const Color(0xFFE9C9A0), const Color(0xFFFFF4E2));
  }
}

void _sky(Canvas c, Size s, Color top, Color bottom) {
  c.drawRect(
    Offset.zero & s,
    Paint()..shader = Gradient.linear(Offset.zero, Offset(0, s.height), [top, bottom]),
  );
}

void _ground(Canvas c, Size s, Color color, double y) => c.drawRect(Rect.fromLTRB(0, y, s.width, s.height), Paint()..color = color);

/// A simple standing figure with its feet at [feet].
void _person(Canvas c, Offset feet, double height, Color clothes, {bool thin = false}) {
  final bodyW = height * (thin ? 0.22 : 0.32);
  final body = Rect.fromLTWH(feet.dx - bodyW / 2, feet.dy - height * 0.72, bodyW, height * 0.6);
  c.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(bodyW * 0.4)), Paint()..color = clothes);
  c.drawCircle(Offset(feet.dx, body.top - height * 0.12), height * 0.12, Paint()..color = const Color(0xFFD9A47A));
}

void _glass(Canvas c, Offset at, double h) {
  final r = Rect.fromCenter(center: at, width: h * 0.55, height: h);
  c.drawRect(r, Paint()..color = const Color(0xFF6B3E26));
  c.drawRect(
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFFFFFFF),
  );
}
