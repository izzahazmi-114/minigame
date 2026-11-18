import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// A one-shot puff of particles. Works in any world unit, so pass sizes and
/// speeds in the same unit as the world it is added to.
class Burst extends Component {
  Burst({
    required Vector2 at,
    required this.color,
    int count = 16,
    double speed = 160,
    this.size = 4,
    this.life = 0.6,
    int? seed,
  }) {
    final rng = Random(seed);
    for (var i = 0; i < count; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final s = speed * (0.4 + rng.nextDouble() * 0.6);
      _positions.add(at.clone());
      _velocities.add(Vector2(cos(angle), sin(angle))..scale(s));
      _sizes.add(size * (0.5 + rng.nextDouble() * 0.7));
    }
  }

  final Color color;
  final double size;
  final double life;

  final List<Vector2> _positions = [];
  final List<Vector2> _velocities = [];
  final List<double> _sizes = [];
  final Paint _paint = Paint();
  double _t = 0;

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= life) {
      removeFromParent();
      return;
    }
    final drag = pow(0.05, dt).toDouble();
    for (var i = 0; i < _positions.length; i++) {
      _positions[i].addScaled(_velocities[i], dt);
      _velocities[i].scale(drag);
    }
  }

  @override
  void render(Canvas canvas) {
    final fade = (1 - _t / life).clamp(0.0, 1.0);
    _paint.color = color.withValues(alpha: fade);
    for (var i = 0; i < _positions.length; i++) {
      canvas.drawCircle(_positions[i].toOffset(), _sizes[i] * fade, _paint);
    }
  }
}
