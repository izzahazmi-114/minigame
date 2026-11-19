import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// A tree in the background: a round canopy on a trunk.
class Tree {
  const Tree(this.x, this.canopyY, this.radius);
  final double x;
  final double canopyY;
  final double radius;
}

/// A column of rising warm air.
class Updraft {
  const Updraft(this.left, this.right, this.top, this.strength, this.name);
  final double left, right, top, strength;
  final String name;
  bool contains(Vector2 p) => p.x > left && p.x < right && p.y > 0 && p.y < top;
}

/// The school grounds, in meters. x runs away from the school; y is up.
class SchoolGrounds {
  static const double windowHeight = 6.2;

  /// Scenery only: the plane flies in front of them.
  static const List<Tree> trees = [
    Tree(26, 5.0, 2.4),
    Tree(64, 5.6, 2.8),
    Tree(104, 5.2, 2.6),
    Tree(120, 5.8, 2.9),
    Tree(166, 5.4, 2.6),
  ];

  static const List<Updraft> updrafts = [
    Updraft(40, 50, 14, 1.8, 'basketball court'),
    Updraft(80, 90, 12, 1.6, 'canteen roof'),
    Updraft(130, 140, 12, 1.6, 'car park'),
  ];
}

/// What happened during a step.
class FlightEvents {
  int stars = 0;
  bool landed = false;
}

/// The physics of one paper plane throw, with no drawing code.
///
/// The plane is a little glider: lift and drag depend on its speed through
/// the air and its angle of attack, and it noses toward the direction it
/// flies, so it swoops and settles into a glide. Holding raises the nose,
/// which stretches a glide but bleeds speed; too much and it stalls.
class PlaneFlight {
  PlaneFlight({required this.wind, this.gustSeed = 0, List<Vector2>? stars}) : stars = stars ?? [] {
    pos.setValues(0.6, SchoolGrounds.windowHeight + 0.4);
  }

  /// Steady wind along x, in m/s. Negative blows back toward the school.
  final double wind;
  final double gustSeed;
  final List<Vector2> stars;

  static const double gravity = 9.8;
  static const double liftK = 0.55;
  static const double stallAngle = 0.32;
  static const double trimAngle = 0.09;
  static const double holdAngle = 0.24;
  static const double glideSpeed = 6.5;
  static const double minPower = 4, maxPower = 14;

  final Vector2 pos = Vector2.zero();
  final Vector2 vel = Vector2.zero();
  double pitch = 0;
  bool thrown = false;
  bool flying = false;
  bool landed = false;
  bool holding = false;
  double time = 0;
  int starsTaken = 0;

  /// Highest point reached, for the results.
  double peak = 0;

  bool get done => landed;
  double get distance => max(0, pos.x);

  /// The wind right here and now: steady wind, gusts, and updrafts.
  Vector2 windAt(Vector2 p, double t) {
    final gust = 0.9 * sin(t * 1.3 + gustSeed) + 0.5 * sin(t * 3.1 + gustSeed * 2);
    var up = 0.0;
    for (final u in SchoolGrounds.updrafts) {
      if (u.contains(p)) {
        // Strongest in the middle of the column, fading at its edges.
        final mid = (u.left + u.right) / 2, half = (u.right - u.left) / 2;
        up = max(up, u.strength * (1 - pow((p.x - mid) / half, 2).toDouble()));
      }
    }
    return Vector2(wind + gust * (wind.abs() * 0.15 + 0.3), up);
  }

  /// Throws at [angle] (radians above level) with [power] from 0 to 1.
  void throwPlane(double angle, double power) {
    final a = angle.clamp(-0.5, 1.2);
    final speed = minPower + (maxPower - minPower) * power.clamp(0.0, 1.0);
    vel.setValues(cos(a) * speed, sin(a) * speed);
    pitch = a;
    thrown = true;
    flying = true;
  }

  FlightEvents step(double dt) {
    final ev = FlightEvents();
    if (!flying) return ev;
    time += dt;

    final air = vel - windAt(pos, time);
    final speed = air.length;
    if (speed > 0.01) {
      final gamma = atan2(air.y, air.x);
      var alpha = pitch - gamma;
      alpha = atan2(sin(alpha), cos(alpha));
      double cl;
      if (alpha.abs() < stallAngle) {
        cl = 5.0 * alpha;
      } else {
        // Past the stall the wing loses most of its lift.
        cl = 5.0 * stallAngle * alpha.sign * max(0.15, 1 - (alpha.abs() - stallAngle) * 3);
      }
      final cd = 0.04 + 0.09 * cl * cl + (alpha.abs() > stallAngle ? 0.4 : 0);
      final dir = air / speed;
      final up = Vector2(-dir.y, dir.x);
      final q = liftK * speed * speed;
      vel.addScaled(up, cl * q * dt);
      vel.addScaled(dir, -cd * q * dt);

      // The plane weathervanes toward its flight path, plus trim (and the
      // player's nose-up when holding).
      // Climbing fast, the plane trims to a smaller angle, so a hard throw
      // flies flat and far instead of looping straight up. Diving, it keeps
      // its normal trim so it pulls out and levels off.
      final trim = gamma > 0 ? trimAngle * pow(glideSpeed / speed, 2).clamp(0.12, 1.6) : trimAngle;
      final target = gamma + trim + (holding ? holdAngle : 0);
      var diff = target - pitch;
      diff = atan2(sin(diff), cos(diff));
      pitch += diff * min(1.0, dt * 9);
    }
    vel.y -= gravity * dt;
    pos.addScaled(vel, dt);
    peak = max(peak, pos.y);

    // Bumping the school wall behind the window.
    if (pos.x < 0.3) {
      pos.x = 0.3;
      if (vel.x < 0) vel.x = -vel.x * 0.3;
    }

    stars.removeWhere((s) {
      if ((s - pos).length < 1.1) {
        starsTaken++;
        ev.stars++;
        return true;
      }
      return false;
    });

    if (pos.y <= 0) {
      pos.y = 0;
      // Skid to a stop.
      vel.y = 0;
      vel.x *= 0.6;
      if (vel.x.abs() < 0.5) {
        vel.setZero();
        flying = false;
        landed = true;
        ev.landed = true;
      }
      pitch = 0;
    }
    return ev;
  }

  /// Stars scattered along a nice flight path for a throw.
  static List<Vector2> starsFor(Random rng) => [
    for (var i = 0; i < 6; i++) Vector2(14 + i * 16 + rng.nextDouble() * 8, 4 + rng.nextDouble() * 6),
  ];

  /// A random wind for a throw: mostly gentle, sometimes strong either way.
  static double windFor(Random rng) => ((rng.nextDouble() * 2 - 1) * 3.5 + 0.4).clamp(-3.0, 4.0);
}
