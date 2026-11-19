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

/// A spinning bar, like a windmill blade, turning about [center].
class Spinner {
  Spinner(this.center, this.halfLength, this.speed, [this.phase = 0]);

  final Vector2 center;
  final double halfLength;

  /// Radians per second; negative spins the other way.
  final double speed;
  final double phase;

  double angleAt(double t) => phase + speed * t;

  /// The bar's two ends at time [t].
  (Vector2, Vector2) endsAt(double t) {
    final a = angleAt(t);
    final d = Vector2(cos(a), sin(a))..scale(halfLength);
    return (center - d, center + d);
  }
}

enum Ground { sand, water }

/// A patch of sand or water, as a rectangle.
class Patch {
  Patch(this.ground, this.left, this.top, this.right, this.bottom);

  final Ground ground;
  final double left, top, right, bottom;

  bool contains(Vector2 p) => p.x > left && p.x < right && p.y > top && p.y < bottom;
}

Patch sand(double l, double t, double r, double b) => Patch(Ground.sand, l, t, r, b);
Patch water(double l, double t, double r, double b) => Patch(Ground.water, l, t, r, b);

/// One hole on the course.
class Hole {
  Hole({
    required this.par,
    required this.tee,
    required this.cup,
    required this.walls,
    this.bouncers = const [],
    this.spinners = const [],
    this.patches = const [],
    this.name = '',
  });

  final int par;
  final Vector2 tee;
  final Vector2 cup;
  final List<Wall> walls;
  final List<Bouncer> bouncers;
  final List<Spinner> spinners;
  final List<Patch> patches;

  /// A nickname shown when the hole starts.
  final String name;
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
  // 7. Dogleg left, with a bunker waiting for long shots.
  Hole(
    name: 'Dogleg Left',
    par: 3,
    tee: Vector2(110, 240),
    cup: Vector2(-110, -210),
    walls: loop([
      Vector2(170, 300),
      Vector2(50, 300),
      Vector2(50, -120),
      Vector2(-170, -120),
      Vector2(-170, -300),
      Vector2(170, -300),
    ]),
    patches: [sand(60, -250, 170, -150)],
  ),
  // 8. Cross the water by the bridge on the right.
  Hole(
    name: 'The Bridge',
    par: 3,
    tee: Vector2(-60, 240),
    cup: Vector2(-60, -220),
    walls: box(-170, -300, 170, 300),
    patches: [water(-170, -40, 100, 40)],
  ),
  // 9. Time your putt past the windmill.
  Hole(
    name: 'Windmill',
    par: 3,
    tee: Vector2(0, 240),
    cup: Vector2(0, -220),
    walls: [...box(-150, -300, 150, 300), Wall(Vector2(-150, 0), Vector2(-122, 0)), Wall(Vector2(122, 0), Vector2(150, 0))],
    spinners: [Spinner(Vector2(0, 0), 110, 1.5)],
  ),
  // 10. Bumpers down both sides.
  Hole(
    name: 'Bumper Alley',
    par: 2,
    tee: Vector2(0, 260),
    cup: Vector2(0, -240),
    walls: box(-120, -300, 120, 300),
    bouncers: [Bouncer(Vector2(-55, 150), 18), Bouncer(Vector2(55, 50), 18), Bouncer(Vector2(-55, -50), 18), Bouncer(Vector2(55, -150), 18)],
  ),
  // 11. The cup sits on an island with one way in.
  Hole(
    name: 'Island Green',
    par: 3,
    tee: Vector2(0, 250),
    cup: Vector2(0, -175),
    walls: box(-170, -300, 170, 300),
    patches: [
      water(-125, -265, 125, -228),
      water(-125, -265, -88, -85),
      water(88, -265, 125, -85),
      water(-125, -122, -30, -85),
      water(30, -122, 125, -85),
    ],
  ),
  // 12. A wide bunker across the middle.
  Hole(
    name: 'Desert',
    par: 3,
    tee: Vector2(0, 250),
    cup: Vector2(0, -230),
    walls: box(-170, -300, 170, 300),
    bouncers: [Bouncer(Vector2(-90, -150), 16), Bouncer(Vector2(90, -150), 16)],
    patches: [sand(-170, -80, 170, 60)],
  ),
  // 13. Two windmills turning opposite ways.
  Hole(
    name: 'Twin Mills',
    par: 3,
    tee: Vector2(0, 260),
    cup: Vector2(0, -250),
    walls: box(-130, -300, 130, 300),
    spinners: [Spinner(Vector2(0, 110), 100, 1.6), Spinner(Vector2(0, -110), 100, -1.3, pi / 2)],
  ),
  // 14. An S-bend through three gaps.
  Hole(
    name: 'S-Bend',
    par: 3,
    tee: Vector2(-110, 245),
    cup: Vector2(-110, -250),
    walls: [
      ...box(-170, -300, 170, 300),
      Wall(Vector2(-170, 150), Vector2(80, 150)),
      Wall(Vector2(-80, -30), Vector2(170, -30)),
      Wall(Vector2(-170, -190), Vector2(80, -190)),
    ],
  ),
  // 15. A field of bumpers, pinball style.
  Hole(
    name: 'Pinball',
    par: 3,
    tee: Vector2(0, 255),
    cup: Vector2(0, -245),
    walls: box(-170, -300, 170, 300),
    bouncers: [
      Bouncer(Vector2(0, 120), 16),
      Bouncer(Vector2(-85, 40), 16),
      Bouncer(Vector2(85, 40), 16),
      Bouncer(Vector2(0, -40), 16),
      Bouncer(Vector2(-85, -120), 16),
      Bouncer(Vector2(85, -120), 16),
    ],
  ),
  // 16. Over the moat, then past the mill.
  Hole(
    name: 'Moat & Mill',
    par: 4,
    tee: Vector2(0, 250),
    cup: Vector2(0, -250),
    walls: box(-170, -300, 170, 300),
    spinners: [Spinner(Vector2(0, -130), 95, 1.4)],
    patches: [water(-170, -10, -35, 40), water(35, -10, 170, 40)],
  ),
  // 17. An hourglass with a narrow waist.
  Hole(
    name: 'Hourglass',
    par: 3,
    tee: Vector2(0, 250),
    cup: Vector2(0, -245),
    walls: loop([
      Vector2(-170, 300),
      Vector2(170, 300),
      Vector2(35, 0),
      Vector2(170, -300),
      Vector2(-170, -300),
      Vector2(-35, 0),
    ]),
    patches: [sand(-120, -290, -40, -230), sand(40, -290, 120, -230)],
  ),
  // 18. Everything at once.
  Hole(
    name: 'Grand Finale',
    par: 4,
    tee: Vector2(120, 250),
    cup: Vector2(0, -235),
    walls: box(-170, -300, 170, 300),
    bouncers: [Bouncer(Vector2(-105, -175), 16), Bouncer(Vector2(105, -175), 16)],
    spinners: [Spinner(Vector2(0, -50), 100, 1.3)],
    patches: [water(-110, 110, 170, 160), sand(-55, -300, 55, -275)],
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

  /// Sand slows the ball this many times harder.
  static const double sandFactor = 3.2;

  /// Strokes added when the ball lands in water.
  static const int waterPenalty = 1;

  /// How far a spinning bar reaches beyond its centre line.
  static const double barThickness = 4;

  /// The ball drops in only if it is going slower than this over the cup.
  static const double sinkSpeed = 450;

  final List<Hole> course;
  int holeIndex = 0;
  int strokes = 0;
  bool sunk = false;
  final Vector2 ball = Vector2.zero();
  final Vector2 velocity = Vector2.zero();

  /// Where the last shot was taken from: water sends the ball back here.
  final Vector2 shotFrom = Vector2.zero();

  /// Seconds since the hole started; spinners turn with it.
  double time = 0;

  /// Splashes so far on this hole.
  int splashes = 0;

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
    shotFrom.setFrom(ball);
    velocity.setZero();
    time = 0;
    splashes = 0;
  }

  bool get inSand => hole.patches.any((p) => p.ground == Ground.sand && p.contains(ball));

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
    shotFrom.setFrom(ball);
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
    final start = time;
    time += dt;
    if (sunk) return hit;
    if (!moving) {
      // A turning bar can still sweep into a resting ball.
      for (final s in hole.spinners) {
        _collideSpinner(s, time);
      }
      if (!moving) return hit;
    }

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
      for (final s in hole.spinners) {
        _collideSpinner(s, start + h * (i + 1));
      }
      if (_inWater()) {
        _splash();
        return hit;
      }
      _checkCup(h);
    }
    if (sunk) return hit;

    final speed = velocity.length;
    final grip = inSand ? sandFactor : 1.0;
    final slowed = speed - (rollDecel + speed * drag) * grip * dt;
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

  bool _inWater() => hole.patches.any((p) => p.ground == Ground.water && p.contains(ball));

  /// The ball goes back to where it was hit from, with a penalty stroke.
  void _splash() {
    splashes++;
    strokes += waterPenalty;
    ball.setFrom(shotFrom);
    velocity.setZero();
  }

  /// Like a wall, but the bar is moving: bounce off it relative to its
  /// own motion, so a fast blade really whacks the ball.
  void _collideSpinner(Spinner s, double t) {
    final (a, b) = s.endsAt(t);
    final ab = b - a;
    final u = ((ball - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
    final closest = a + ab * u;
    final d = ball - closest;
    final dist = d.length;
    final reach = ballRadius + barThickness;
    if (dist >= reach || dist == 0) return;
    final n = d / dist;
    ball.setFrom(closest + n * reach);
    final r = closest - s.center;
    final wallV = Vector2(-r.y, r.x)..scale(s.speed);
    final rel = (velocity - wallV).dot(n);
    if (rel < 0) velocity.addScaled(n, -(1 + wallBounce) * rel);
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
