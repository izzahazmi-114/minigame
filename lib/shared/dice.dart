import 'dart:ui';

const Map<int, List<(int, int)>> _pips = {
  1: [(0, 0)],
  2: [(-1, -1), (1, 1)],
  3: [(-1, -1), (0, 0), (1, 1)],
  4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
  5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)],
  6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)],
};

/// Draws a die showing [face] centred on [center], tilted by [angle].
void drawDie(Canvas canvas, Offset center, double size, int face, {Color border = const Color(0xFF263238), double angle = 0}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: size, height: size), Radius.circular(size * 0.2));
  canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
  canvas.drawRRect(r, Paint()..color = const Color(0xFFFFFFFF));
  canvas.drawRRect(r, Paint()
    ..color = border
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4);
  for (final (x, y) in _pips[face]!) {
    canvas.drawCircle(Offset(x * size * 0.26, y * size * 0.26), size * 0.08, Paint()..color = const Color(0xFF263238));
  }
  canvas.restore();
}
