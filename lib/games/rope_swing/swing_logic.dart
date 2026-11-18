import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// The physics and rules of Rope Swing, with no drawing code. Hold to grab
/// the nearest branch ahead, let go to fly. Fall in the river and it's over.
class RopeSwing {
  RopeSwing({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  static const double gravity = 1500;
  static const double grabRange = 340;
  static const double minRope = 90;
  static const double maxRope = 320;
  static const double riverY = 300;
  static const double radius = 16;
  static const double pump = 220;
  static const double maxSpeed = 950;

  final Random _rng;
  final List<Vector2> anchors = [];
  final List<Vector2> bananas = [];
  final Vector2 position = Vector2.zero();
  final Vector2 velocity = Vector2.zero();
  Vector2? attached;
  double ropeLength = 0;
  bool dead = false;
  int bananasEaten = 0;
  double furthestX = 0;

  void reset() {
    anchors
      ..clear()
      ..add(Vector2(0, -200));
    bananas.clear();
    _extend(1200);
    // Start pulled back on the first rope, ready to swing.
    ropeLength = 170;
    attached = anchors.first;
    position.setValues(-sin(1.0) * ropeLength, -200 + cos(1.0) * ropeLength);
    velocity.setZero();
    dead = false;
    bananasEaten = 0;
    furthestX = 0;
  }

  /// Distance travelled in meters (100 pixels each).
  int get meters => (furthestX / 100).floor();

  void _extend(double untilX) {
    while (anchors.last.x < untilX) {
      final last = anchors.last;
      final progress = last.x / 1000;
      final gap = 190 + _rng.nextDouble() * 70 + min(progress * 6, 60);
      final next = Vector2(last.x + gap, -280 + _rng.nextDouble() * 160);
      if (_rng.nextDouble() < 0.7) {
        bananas.add(Vector2((last.x + next.x) / 2, -100 + _rng.nextDouble() * 160));
      }
      anchors.add(next);
    }
  }

  /// The branch a grab would catch right now: the nearest one in reach that
  /// is not behind the player.
  Vector2? get grabTarget {
    Vector2? best;
    var bestDist = double.infinity;
    for (final a in anchors) {
      if (a.x < position.x - 60) continue;
      final d = a.distanceTo(position);
      if (d < grabRange && d < bestDist) {
        best = a;
        bestDist = d;
      }
    }
    return best;
  }

  bool grab() {
    if (dead || attached != null) return false;
    final target = grabTarget;
    if (target == null) return false;
    attached = target;
    ropeLength = target.distanceTo(position).clamp(minRope, maxRope);
    return true;
  }

  void release() => attached = null;

  /// Advances the simulation. Returns the number of bananas eaten this step.
  int step(double dt) {
    if (dead) return 0;
    var eaten = 0;
    const substeps = 4;
    final h = dt / substeps;
    for (var i = 0; i < substeps; i++) {
      velocity.y += gravity * h;
      velocity.scale(0.9995);
      position.addScaled(velocity, h);

      final anchor = attached;
      if (anchor != null) {
        // "Pumping" like on a playground swing: a gentle push along the
        // direction of travel, so holding on builds height over time.
        final arm = position - anchor;
        final tangent = Vector2(-arm.y, arm.x)..normalize();
        final along = velocity.dot(tangent);
        if (along.abs() > 20 && velocity.length < maxSpeed) {
          velocity.addScaled(tangent, along.sign * pump * h);
        }

        final offset = position - anchor;
        final dist = offset.length;
        if (dist > ropeLength) {
          offset.scale(1 / dist);
          position.setFrom(anchor + offset * ropeLength);
          // A taut rope stops any motion away from the branch.
          final outward = velocity.dot(offset);
          if (outward > 0) velocity.addScaled(offset, -outward);
        }
      }
    }

    furthestX = max(furthestX, position.x);
    bananas.removeWhere((b) {
      if (b.distanceTo(position) < radius + 18) {
        eaten++;
        return true;
      }
      return false;
    });
    bananasEaten += eaten;

    _extend(position.x + 1200);
    anchors.removeWhere((a) => a.x < position.x - 800 && a != attached);
    bananas.removeWhere((b) => b.x < position.x - 800);

    if (position.y > riverY) dead = true;
    return eaten;
  }
}
