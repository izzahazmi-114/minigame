import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'orbit_hop_game.dart';
import 'planet.dart';

enum PlayerState { orbiting, flying, dead }

/// The little comet the player controls.
class Player extends PositionComponent with HasGameReference<OrbitHopGame> {
  Player()
    : super(size: Vector2.all(radius * 2), anchor: Anchor.center, priority: 10);

  static const double radius = 11;
  static const double launchSpeed = 560;

  /// Longest time a jump may take before the comet is lost in space.
  static const double maxFlightTime = 2.6;

  PlayerState state = PlayerState.orbiting;
  Planet? planet;
  Planet? _leftPlanet;
  double _surfaceAngle = 0;
  final Vector2 velocity = Vector2.zero();
  double _flightTime = 0;

  final List<Vector2> _trail = [];
  static const int _trailLength = 22;

  final Paint _glow = Paint()
    ..color = const Color(0xFF7CF7FF)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
  final Paint _core = Paint()..color = const Color(0xFFFFFFFF);
  final Paint _trailPaint = Paint();
  final Paint _aim = Paint()
    ..color = const Color(0x55FFFFFF)
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;

  /// Puts the comet on [target] at [worldAngle] (radians, world space).
  void landOn(Planet target, double worldAngle) {
    planet = target;
    _surfaceAngle = worldAngle - target.angle;
    state = PlayerState.orbiting;
    _snapToPlanet();
  }

  void launch() {
    final p = planet;
    if (state != PlayerState.orbiting || p == null) return;
    final dir = (position - p.position)..normalize();
    velocity.setFrom(dir..scale(launchSpeed));
    _leftPlanet = p;
    planet = null;
    _flightTime = 0;
    state = PlayerState.flying;
  }

  void _snapToPlanet() {
    final p = planet!;
    final a = p.angle + _surfaceAngle;
    final d = p.radius + radius;
    position.setValues(p.position.x + cos(a) * d, p.position.y + sin(a) * d);
  }

  @override
  void update(double dt) {
    switch (state) {
      case PlayerState.orbiting:
        _snapToPlanet();
      case PlayerState.flying:
        _fly(dt);
      case PlayerState.dead:
        break;
    }
    if (state != PlayerState.dead) {
      _trail.add(position.clone());
      if (_trail.length > _trailLength) _trail.removeAt(0);
    } else if (_trail.isNotEmpty) {
      _trail.removeAt(0);
    }
  }

  void _fly(double dt) {
    position.addScaled(velocity, dt);
    _flightTime += dt;

    for (final p in game.planets) {
      // Ignore the planet we just left for a moment, so we do not re-land on it.
      if (p == _leftPlanet && _flightTime < 0.2) continue;
      final hit = p.radius + radius;
      if (position.distanceToSquared(p.position) <= hit * hit) {
        final toPlayer = position - p.position;
        landOn(p, atan2(toPlayer.y, toPlayer.x));
        game.onLanded(p);
        return;
      }
    }

    final bounds = game.camera.visibleWorldRect.inflate(radius * 3);
    if (_flightTime > maxFlightTime || !bounds.contains(position.toOffset())) {
      state = PlayerState.dead;
      game.onPlayerLost();
    }
  }

  @override
  void render(Canvas canvas) {
    // Local space has its origin at the top-left corner of the comet.
    final origin = position - Vector2.all(radius);

    for (var i = 0; i < _trail.length; i++) {
      final t = (i + 1) / _trail.length;
      _trailPaint.color = const Color(0xFF7CF7FF).withValues(alpha: t * 0.5);
      canvas.drawCircle((_trail[i] - origin).toOffset(), radius * t * 0.8, _trailPaint);
    }

    if (state == PlayerState.dead) return;

    final center = Offset(radius, radius);
    final p = planet;
    if (state == PlayerState.orbiting && p != null) {
      // Dotted aim line showing where a tap will send the comet.
      final dir = (position - p.position)..normalize();
      for (var d = 24.0; d < 150; d += 14) {
        final pt = center + Offset(dir.x * d, dir.y * d);
        canvas.drawCircle(pt, 1.6, _aim);
      }
    }
    canvas.drawCircle(center, radius * 1.3, _glow);
    canvas.drawCircle(center, radius, _core);
  }
}
