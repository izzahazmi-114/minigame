import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

/// Twinkling stars drawn behind the world. Near stars scroll faster than far
/// ones, which gives a sense of depth as the camera climbs.
class Starfield extends Component with HasGameReference<FlameGame> {
  Starfield({int count = 140}) {
    final rng = Random(42);
    for (var i = 0; i < count; i++) {
      _stars.add(
        _Star(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          depth: 0.15 + rng.nextDouble() * 0.85,
          phase: rng.nextDouble() * pi * 2,
        ),
      );
    }
  }

  final List<_Star> _stars = [];
  final Paint _paint = Paint();
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final size = game.canvasSize;
    final cameraY = game.camera.viewfinder.position.y;
    for (final s in _stars) {
      final y = (s.y * size.y - cameraY * s.depth * 0.35) % size.y;
      final twinkle = 0.55 + 0.45 * sin(_time * 2 + s.phase);
      _paint.color = const Color(0xFFFFFFFF).withValues(alpha: s.depth * twinkle);
      canvas.drawCircle(Offset(s.x * size.x, y), 0.6 + s.depth * 1.4, _paint);
    }
  }
}

class _Star {
  _Star({required this.x, required this.y, required this.depth, required this.phase});

  final double x;
  final double y;
  final double depth;
  final double phase;
}
