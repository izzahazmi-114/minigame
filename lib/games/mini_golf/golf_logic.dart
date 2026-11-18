import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// A straight wall from [a] to [b].
class Wall {
  Wall(this.a, this.b);
  final Vector2 a;
  final Vector2 b;
}

/// A round bumper that kicks the ball away.
class Bouncer {
  Bouncer(this.center, [this.radius = 20]);
  final Vector2 center;
  final double radius;

  /// Seconds since it was last hit, for the "boing" animation.
  double sinceHit = 99;
}

/// One hole on the course.
class Hole {
  Hole({
    required this.par,
    required this.tee,
    required this.cup,
    required this.walls,
    this.bouncers = const [],
  });

  final int par;
  final Vector2 tee;
  final Vector2 cup;
  final List<Wall> walls;
  final List<Bouncer> bouncers;
}

/// Walls joining [points] in a closed loop.
List<Wall> loop(List<Vector2> points) => [
  for (var i = 0; i < points.length; i++) Wall(points[i], points[(i + 1) % points.length]),
];

/// A solid box, as four walls.
List<Wall> box(double left, double top, double right, double bottom) => loop([
  Vector2(left, top),
  Vector2(right, top),
  Vector2(right, bottom),
  Vector2(left, bottom),
]);

/// The course. Everything fits inside a 360×640 area around the origin.
List<Hole> buildCourse() => [
  // 1. Straight warm-up.
  Hole(par: 2, tee: Vector2(0, 240), cup: Vector2(0, -220), walls: box(-120, -300, 120, 300)),
  // 2. A block in the middle.
  Hole(
    par: 2,
    tee: Vector2(0, 240),
    cup: Vector2(0, -220),
    walls: [...box(-170, -300, 170, 300), ...box(-70, -20, 70, 20)],
  ),
  // 3. Round the corner.
  Hole(
    par: 3,
    tee: Vector2(-110, 240),
    cup: Vector2(110, -210),
    walls: loop([
      Vector2(-170, 300),
      Vector2(-50, 300),
      Vector2(-50, -120),
      Vector2(170, -120),
      Vector2(170, -300),
      Vector2(-170, -300),
    ]),
  ),
  // 4. The bouncer triangle.
  Hole(
    par: 2,
    tee: Vector2(0, 250),
    cup: Vector2(0, -230),
    walls: box(-170, -300, 170, 300),
    bouncers: [Bouncer(Vector2(-60, -40)), Bouncer(Vector2(60, -40)), Bouncer(Vector2(0, 60))],
  ),
  // 5. Zigzag.
  Hole(
    par: 3,
    tee: Vector2(-120, 250),
    cup: Vector2(-110, -230),
    walls: [
      ...box(-170, -300, 170, 300),
      Wall(Vector2(-170, 120), Vector2(70, 120)),
      Wall(Vector2(-70, -90), Vector2(170, -90)),
    ],
    bouncers: [Bouncer(Vector2(130, 20), 16)],
  ),
  // 6. The guarded cup.
  Hole(
    par: 3,
    tee: Vector2(0, 250),
    cup: Vector2(0, -190),
    walls: [
      ...loop([
        Vector2(-80, 300),
        Vector2(80, 300),
        Vector2(170, 180),
        Vector2(170, -220),
        Vector2(80, -300),
        Vector2(-80, -300),
        Vector2(-170, -220),
        Vector2(-170, 180),
      ]),
      Wall(Vector2(-40, -120), Vector2(40, -120)),
    ],
    bouncers: [Bouncer(Vector2(-90, -150), 18), Bouncer(Vector2(90, -150), 18), Bouncer(Vector2(0, 40), 24)],
  ),
];

/// The physics and rules of Mini Golf Doodle, with no drawing code.
class MiniGolf {
  MiniGolf({List<Hole>? course}) : course = course ?? buildCourse() {
    startHole(0);
  }

  static const double ballRadius = 8;
  static const double cupRadius = 13;
  static const double maxDrag = 160;
  static const double maxShotSpeed = 1000;
  static const int maxStrokes = 8;

  /// Rolling resistance: a fixed slow-down plus one that grows with speed.
  static const double rollDecel = 180;
  static const double drag = 0.6;
  static const double wallBounce = 0.78;
  static const double bouncerKick = 520;

  /// The ball drops in only if it is going slower than this over the cup.
  static const double sinkSpeed = 450;

  final List<Hole> course;
  int holeIndex = 0;
  int strokes = 0;
  bool sunk = false;
  final Vector2 ball = Vector2.zero();
  final Vector2 velocity = Vector2.zero();

  Hole get hole => course[holeIndex];
  bool get isLastHole => holeIndex == course.length - 1;
  bool get moving => velocity.length2 > 0;
  bool get canShoot => !sunk && !moving && strokes < maxStrokes;

  /// True once the stroke limit is used up and the ball has stopped.
  bool get outOfStrokes => !sunk && !moving && strokes >= maxStrokes;

  void startHole(int i) {
    holeIndex = i;
    strokes = 0;
    sunk = false;
    ball.setFrom(course[i].tee);
    velocity.setZero();
  }

  /// Points for finishing the current hole now: 10 per stroke under par+4.
  int get holePoints => sunk ? max(0, hole.par + 4 - strokes) * 10 : 0;

  /// Launch velocity for a drag pulled back by [pull] (from the release
  /// point to where the drag started). Shots go the opposite way of the pull.
  static Vector2 shotFor(Vector2 pull) {
    final len = pull.length;
    if (len < 1) return Vector2.zero();
    final power = min(len, maxDrag) / maxDrag;
    return pull.normalized()..scale(power * maxShotSpeed);
  }

  /// Hits the ball. [pull] is the drag vector from start to current finger.
  bool shoot(Vector2 pull) {
    if (!canShoot || pull.length < 10) return false;
    velocity.setFrom(shotFor(-pull));
    strokes++;
    return true;
  }

  /// Advances the simulation by [dt] seconds. Returns the bouncers hit.
  List<Bouncer> step(double dt) {
    final hit = <Bouncer>[];
    for (final b in hole.bouncers) {
      b.sinceHit += dt;
    }
    if (sunk || !moving) return hit;

    // Small enough steps that the ball never jumps through a wall.
    final steps = max(1, (velocity.length * dt / (ballRadius * 0.5)).ceil());
    final h = dt / steps;
    for (var i = 0; i < steps && !sunk; i++) {
      ball.addScaled(velocity, h);
      for (final w in hole.walls) {
        _collideWall(w);
      }
      for (final b in hole.bouncers) {
        if (_collideBouncer(b)) hit.add(b);
      }
      _checkCup(h);
    }

    final speed = velocity.length;
    final slowed = speed - (rollDecel + speed * drag) * dt;
    if (slowed <= 5) {
      velocity.setZero();
    } else {
      velocity.scale(slowed / speed);
    }
    return hit;
  }

  void _collideWall(Wall w) {
    final ab = w.b - w.a;
    final t = ((ball - w.a).dot(ab) / ab.length2).clamp(0.0, 1.0);
    final closest = w.a + ab * t;
    final d = ball - closest;
    final dist = d.length;
    if (dist >= ballRadius || dist == 0) return;
    final n = d / dist;
    ball.setFrom(closest + n * ballRadius);
    final vn = velocity.dot(n);
    if (vn < 0) velocity.addScaled(n, -(1 + wallBounce) * vn);
  }

  bool _collideBouncer(Bouncer b) {
    final d = ball - b.center;
    final dist = d.length;
    final reach = b.radius + ballRadius;
    if (dist >= reach || dist == 0) return false;
    final n = d / dist;
    ball.setFrom(b.center + n * reach);
    final vn = velocity.dot(n);
    if (vn < 0) velocity.addScaled(n, -2 * vn);
    // Always leave with at least the kick speed straight outward.
    final out = velocity.dot(n);
    if (out < bouncerKick) velocity.addScaled(n, bouncerKick - out);
    b.sinceHit = 0;
    return true;
  }

  void _checkCup(double h) {
    final d = hole.cup - ball;
    final dist = d.length;
    final speed = velocity.length;
    if (dist < cupRadius && speed < sinkSpeed) {
      sunk = true;
      ball.setFrom(hole.cup);
      velocity.setZero();
    } else if (dist < cupRadius + 10 && speed < 250 && dist > 0) {
      // A slow ball near the rim curls toward the hole.
      velocity.addScaled(d / dist, 900 * h);
    }
  }
}
