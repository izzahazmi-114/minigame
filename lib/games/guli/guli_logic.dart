import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// One marble on the sand.
class Marble {
  Marble(this.position, {this.radius = 9, this.mass = 1, this.shooter = false, this.color = 0});

  final Vector2 position;
  final Vector2 velocity = Vector2.zero();
  final double radius;
  final double mass;
  final bool shooter;

  /// Which glass colour to draw it in.
  final int color;
}

/// The physics and rules of Guli (marbles), with no drawing code.
///
/// Flick your shooter marble to knock the others out of the ring. A shot
/// that knocks nothing out costs a life; clear the ring for the next round.
class Guli {
  Guli({Random? rng}) : _rng = rng ?? Random() {
    newGame();
  }

  static const double left = -190;
  static const double right = 190;
  static const double top = -300;
  static const double bottom = 330;
  static final Vector2 ringCenter = Vector2(0, -40);
  static const double ringRadius = 130;
  static final Vector2 shootLine = Vector2(0, 250);

  static const double maxDrag = 160;
  static const double maxShotSpeed = 1100;
  static const double rollDecel = 260;
  static const double drag = 0.8;
  static const double bounce = 0.92;
  static const double wallBounce = 0.6;
  static const int maxLives = 3;

  final Random _rng;
  late Marble shooter;
  final List<Marble> targets = [];
  int round = 1;
  int lives = maxLives;
  int knockedThisShot = 0;
  int totalKnocked = 0;
  bool shotInProgress = false;

  bool get moving => shooter.velocity.length2 > 0 || targets.any((m) => m.velocity.length2 > 0);
  bool get canShoot => !shotInProgress && !moving && lives > 0 && targets.isNotEmpty;
  bool get gameOver => lives <= 0;
  bool get roundClear => targets.isEmpty;

  /// Marbles racked this round.
  int get rackSize => min(5 + 2 * (round - 1), 15);

  void newGame() {
    round = 1;
    lives = maxLives;
    totalKnocked = 0;
    startRound();
  }

  void startRound() {
    shooter = Marble(shootLine.clone(), radius: 11, mass: 1.6, shooter: true);
    targets.clear();
    shotInProgress = false;
    knockedThisShot = 0;
    var tries = 0;
    while (targets.length < rackSize && tries < 2000) {
      tries++;
      final a = _rng.nextDouble() * pi * 2;
      final d = sqrt(_rng.nextDouble()) * (40 + rackSize * 3);
      final p = ringCenter + Vector2(cos(a), sin(a)) * d;
      if (targets.every((m) => m.position.distanceTo(p) > 22)) {
        targets.add(Marble(p, color: targets.length % 5));
      }
    }
  }

  void nextRound() {
    round++;
    lives = min(maxLives, lives + 1);
    startRound();
  }

  /// Launch velocity for a drag that pulled back by [pull]; the marble
  /// flies the opposite way.
  static Vector2 shotFor(Vector2 pull) {
    final len = pull.length;
    if (len < 1) return Vector2.zero();
    return -pull.normalized()
      ..scale(min(len, maxDrag) / maxDrag * maxShotSpeed);
  }

  bool shoot(Vector2 pull) {
    if (!canShoot || pull.length < 10) return false;
    shooter.velocity.setFrom(shotFor(pull));
    shotInProgress = true;
    knockedThisShot = 0;
    return true;
  }

  /// Advances the simulation. Returns where marbles left the ring this step.
  List<Vector2> step(double dt) {
    final out = <Vector2>[];
    if (!moving) {
      _settle();
      return out;
    }
    final all = [shooter, ...targets];
    final fastest = all.map((m) => m.velocity.length).reduce(max);
    final steps = max(1, (fastest * dt / 4).ceil());
    final h = dt / steps;
    for (var s = 0; s < steps; s++) {
      for (final m in all) {
        m.position.addScaled(m.velocity, h);
        _walls(m);
      }
      for (var i = 0; i < all.length; i++) {
        for (var j = i + 1; j < all.length; j++) {
          _collide(all[i], all[j]);
        }
      }
    }
    for (final m in all) {
      final speed = m.velocity.length;
      if (speed == 0) continue;
      final slowed = speed - (rollDecel + speed * drag) * dt;
      slowed <= 4 ? m.velocity.setZero() : m.velocity.scale(slowed / speed);
    }
    targets.removeWhere((m) {
      if (m.position.distanceTo(ringCenter) > ringRadius + m.radius) {
        out.add(m.position.clone());
        return true;
      }
      return false;
    });
    knockedThisShot += out.length;
    totalKnocked += out.length;
    if (!moving) _settle();
    return out;
  }

  /// Called once everything has stopped after a shot.
  void _settle() {
    if (!shotInProgress) return;
    shotInProgress = false;
    if (knockedThisShot == 0) lives--;
  }

  void _walls(Marble m) {
    final r = m.radius;
    final p = m.position;
    final v = m.velocity;
    if (p.x < left + r) {
      p.x = left + r;
      v.x = v.x.abs() * wallBounce;
    } else if (p.x > right - r) {
      p.x = right - r;
      v.x = -v.x.abs() * wallBounce;
    }
    if (p.y < top + r) {
      p.y = top + r;
      v.y = v.y.abs() * wallBounce;
    } else if (p.y > bottom - r) {
      p.y = bottom - r;
      v.y = -v.y.abs() * wallBounce;
    }
  }

  void _collide(Marble a, Marble b) {
    final d = b.position - a.position;
    final dist = d.length;
    final reach = a.radius + b.radius;
    if (dist >= reach || dist == 0) return;
    final n = d / dist;
    // Push apart in proportion to mass.
    final overlap = reach - dist;
    final total = a.mass + b.mass;
    a.position.addScaled(n, -overlap * b.mass / total);
    b.position.addScaled(n, overlap * a.mass / total);
    final rel = (b.velocity - a.velocity).dot(n);
    if (rel >= 0) return;
    final impulse = -(1 + bounce) * rel / (1 / a.mass + 1 / b.mass);
    a.velocity.addScaled(n, -impulse / a.mass);
    b.velocity.addScaled(n, impulse / b.mass);
  }
}
