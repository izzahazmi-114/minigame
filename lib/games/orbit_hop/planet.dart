import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// A spinning planet. The player sits on its surface and turns with it.
class Planet extends PositionComponent {
  Planet({
    required this.index,
    required Vector2 position,
    required this.radius,
    required this.spin,
    required this.color,
    this.driftAmount = 0,
    this.driftSpeed = 1,
  }) : _baseX = position.x,
       super(
         position: position,
         size: Vector2.all(radius * 2),
         anchor: Anchor.center,
       ) {
    final rng = Random(index * 7919);
    for (var i = 0; i < 4; i++) {
      final a = rng.nextDouble() * pi * 2;
      final d = rng.nextDouble() * radius * 0.6;
      _craters.add((Offset(cos(a) * d, sin(a) * d), radius * (0.1 + rng.nextDouble() * 0.12)));
    }
    _driftPhase = rng.nextDouble() * pi * 2;
  }

  /// Order of the planet in the climb. Higher means further up.
  final int index;
  final double radius;

  /// Spin speed in radians per second. Negative spins the other way.
  final double spin;
  final Color color;

  /// How far the planet slides left and right, in pixels. 0 means it stays put.
  final double driftAmount;
  final double driftSpeed;

  final double _baseX;
  late final double _driftPhase;
  final List<(Offset, double)> _craters = [];
  double _time = 0;
  bool visited = false;

  late final Paint _glow = Paint()
    ..color = color.withValues(alpha: 0.45)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
  late final Paint _body = Paint()..color = color;
  late final Paint _ring = Paint()
    ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  late final Paint _crater = Paint()
    ..color = const Color(0xFF000000).withValues(alpha: 0.18);
  final Paint _marker = Paint()..color = const Color(0xFFFFFFFF);

  @override
  void update(double dt) {
    _time += dt;
    angle += spin * dt;
    if (driftAmount > 0) {
      position.x = _baseX + sin(_time * driftSpeed + _driftPhase) * driftAmount;
    }
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(radius, radius);
    canvas.drawCircle(c, radius * 1.15, _glow);
    canvas.drawCircle(c, radius, _body);
    for (final (offset, r) in _craters) {
      canvas.drawCircle(c + offset, r, _crater);
    }
    canvas.drawCircle(c, radius, _ring);
    // A small marker on the rim makes the spin easy to see.
    canvas.drawCircle(c + Offset(radius * 0.72, 0), 3, _marker);
    if (visited) {
      canvas.drawCircle(c, radius * 0.18, _marker);
    }
  }
}
