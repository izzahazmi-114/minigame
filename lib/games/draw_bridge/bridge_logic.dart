import 'dart:math';

import 'package:flame_forge2d/flame_forge2d.dart';

// The physics and rules of Draw the Bridge, with no drawing code.
//
// Meters, y grows downward (gravity is +y). The page is about x -5.2..5.2,
// y -6..9. Lines you draw are fixed in place, like real bridges. Press Go
// and the car drives right; get it to the flag.

Vector2 bv(double x, double y) => Vector2(x, y);

/// A piece of ground. [fill] shades everything below it, for cliffs.
class Ground {
  const Ground(this.points, {this.fill = true, this.danger = false});
  final List<Vector2> points;
  final bool fill;

  /// Spikes: touching them wrecks the car.
  final bool danger;
}

/// A box where ink can't go.
class NoInk {
  const NoInk(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;
  bool contains(Vector2 p, [double pad = 0]) => p.x > left - pad && p.x < right + pad && p.y > top - pad && p.y < bottom + pad;
}

class BridgeLevel {
  const BridgeLevel({
    required this.name,
    required this.ground,
    required this.start,
    required this.flagX,
    required this.solution,
    this.noInk = const [],
    this.inkLimit = 12,
    this.starInk = 4,
    this.speed = 9,
  });

  final String name;
  final List<Ground> ground;

  /// Where the car's body starts.
  final Vector2 start;

  /// The car wins when its body passes this x on solid ground.
  final double flagX;
  final List<NoInk> noInk;
  final double inkLimit;

  /// Three stars for using at most this much ink.
  final double starInk;

  /// Wheel motor speed, radians per second.
  final double speed;

  /// A known answer, used for hints and tests.
  final List<List<Vector2>> solution;
}

enum BridgeState { drawing, driving, won, crashed }

class BridgePuzzle {
  BridgePuzzle(this.level) {
    reset(keepInk: false);
  }

  final BridgeLevel level;

  static const double inkRadius = 0.08;
  static const double minStep = 0.12;
  static const double wheelR = 0.26;
  static const double fallY = 9.5;
  static const double timeLimit = 14;

  late World world;
  bool _alive = false;
  late Body car;
  late Body wheelA;
  late Body wheelB;

  /// Finished strokes, as point lists (they are rebuilt on retry).
  final List<List<Vector2>> strokes = [];
  final List<Vector2> drawing = [];
  BridgeState state = BridgeState.drawing;
  double time = 0;
  bool _hitDanger = false;

  double get inkUsed => strokes.fold(0.0, (a, s) => a + _length(s));
  double get inkLeft => max(0, level.inkLimit - inkUsed - _length(drawing));

  static double _length(List<Vector2> s) {
    var l = 0.0;
    for (var i = 1; i < s.length; i++) {
      l += s[i].distanceTo(s[i - 1]);
    }
    return l;
  }

  int get stars {
    if (state != BridgeState.won) return 0;
    if (inkUsed <= level.starInk) return 3;
    return inkUsed <= level.starInk * 1.5 ? 2 : 1;
  }

  /// Builds the world: ground, ink and a parked car. Keeps the ink unless
  /// [keepInk] is false.
  void reset({bool keepInk = true}) {
    if (_alive) world.destroy();
    world = World(gravity: Vector2(0, 10));
    _alive = true;
    if (!keepInk) strokes.clear();
    drawing.clear();
    state = BridgeState.drawing;
    time = 0;
    _hitDanger = false;

    for (final g in level.ground) {
      final body = world.createBody(BodyDef(userData: g.danger ? 'danger' : 'ground'));
      for (var i = 1; i < g.points.length; i++) {
        body.createShape(Capsule(center1: g.points[i - 1], center2: g.points[i], radius: 0.06), _def(friction: 0.9));
      }
    }
    for (final s in strokes) {
      _buildInk(s);
    }
    _buildCar();
  }

  ShapeDef _def({double density = 1, double friction = 0.8, double restitution = 0.05}) => ShapeDef(
        density: density,
        enableContactEvents: true,
        material: SurfaceMaterial(friction: friction, restitution: restitution),
      );

  void _buildInk(List<Vector2> pts) {
    final body = world.createBody(BodyDef(userData: 'ink'));
    for (var i = 1; i < pts.length; i++) {
      body.createShape(Capsule(center1: pts[i - 1], center2: pts[i], radius: inkRadius), _def(friction: 0.9));
    }
  }

  void _buildCar() {
    final p = level.start;
    car = world.createBody(BodyDef(type: BodyType.dynamic, position: p.clone(), userData: 'car', angularDamping: 2.0, enableSleep: false));
    car.createShape(Polygon.box(0.5, 0.14), _def(density: 1.2));
    car.createShape(Polygon([Vector2(-0.32, -0.12), Vector2(0.16, -0.12), Vector2(0.1, -0.34), Vector2(-0.26, -0.34)]), _def(density: 0.4));
    Body wheel(double dx) {
      final w = world.createBody(BodyDef(type: BodyType.dynamic, position: p + Vector2(dx, 0.2), userData: 'car', isBullet: true, enableSleep: false));
      w.createShape(Circle(radius: wheelR), _def(density: 3, friction: 1.2));
      return w;
    }

    wheelA = wheel(-0.36);
    wheelB = wheel(0.36);
    for (final w in [wheelA, wheelB]) {
      world.createRevoluteJoint(RevoluteJointDef(
        bodyA: car,
        bodyB: w,
        localAnchorA: w.position - p,
        enableMotor: false,
        maxMotorTorque: 40,
        motorSpeed: 0,
      ));
    }
  }

  void dispose() {
    if (_alive) world.destroy();
    _alive = false;
  }

  // ---- Drawing ----

  /// Distance from [p] to the segment a–b.
  static double distToSegment(Vector2 p, Vector2 a, Vector2 b) {
    final ab = b - a;
    final l2 = ab.length2;
    if (l2 == 0) return p.distanceTo(a);
    final t = ((p - a).dot(ab) / l2).clamp(0.0, 1.0);
    return p.distanceTo(a + ab * t);
  }

  static bool _segmentsCross(Vector2 a, Vector2 b, Vector2 c, Vector2 d) {
    double cross(Vector2 o, Vector2 p, Vector2 q) => (p.x - o.x) * (q.y - o.y) - (p.y - o.y) * (q.x - o.x);
    final d1 = cross(c, d, a), d2 = cross(c, d, b), d3 = cross(a, b, c), d4 = cross(a, b, d);
    return (d1 > 0) != (d2 > 0) && (d3 > 0) != (d4 > 0);
  }

  /// Ink can go at [p]: on the page, off the ground, out of no-ink boxes
  /// and clear of the car.
  bool canInkAt(Vector2 p) {
    if (p.x.abs() > 5.2 || p.y < -6 || p.y > 9) return false;
    for (final z in level.noInk) {
      if (z.contains(p, inkRadius)) return false;
    }
    for (final g in level.ground) {
      for (var i = 1; i < g.points.length; i++) {
        if (distToSegment(p, g.points[i - 1], g.points[i]) < 0.1) return false;
      }
    }
    if (p.distanceTo(level.start) < 0.9) return false;
    return true;
  }

  /// A straight piece of ink from [a] to [b] is allowed.
  bool _clear(Vector2 a, Vector2 b) {
    for (final g in level.ground) {
      for (var i = 1; i < g.points.length; i++) {
        if (_segmentsCross(a, b, g.points[i - 1], g.points[i])) return false;
      }
    }
    // Check a few points along the way for no-ink boxes.
    for (var k = 1; k <= 4; k++) {
      if (!canInkAt(a + (b - a) * (k / 4))) return false;
    }
    return true;
  }

  bool beginStroke(Vector2 p) {
    drawing.clear();
    if (state != BridgeState.drawing || inkLeft < minStep || !canInkAt(p)) return false;
    drawing.add(p.clone());
    return true;
  }

  void extendStroke(Vector2 p) {
    if (drawing.isEmpty) return;
    final last = drawing.last;
    final d = p.distanceTo(last);
    if (d < minStep || d > inkLeft) return;
    if (!_clear(last, p)) return;
    drawing.add(p.clone());
  }

  /// Finishes the stroke; returns true if it became a bridge.
  bool endStroke() {
    if (drawing.length < 2 || _length(drawing) < 0.25) {
      drawing.clear();
      return false;
    }
    addStroke([...drawing]);
    drawing.clear();
    return true;
  }

  void addStroke(List<Vector2> pts) {
    strokes.add([for (final p in pts) p.clone()]);
    _buildInk(strokes.last);
  }

  bool undo() {
    if (strokes.isEmpty || state != BridgeState.drawing) return false;
    strokes.removeLast();
    reset();
    return true;
  }

  // ---- Driving ----

  void go() {
    if (state != BridgeState.drawing) return;
    state = BridgeState.driving;
    for (final j in [...car.joints]) {
      if (j is RevoluteJoint) {
        j
          ..motorEnabled = true
          ..motorSpeed = level.speed;
      }
    }
    for (final b in [car, wheelA, wheelB]) {
      b.isAwake = true;
    }
  }

  void step(double dt) {
    if (state == BridgeState.drawing) {
      // The parked car settles but doesn't drive.
      world.step(dt);
      return;
    }
    if (state != BridgeState.driving) return;
    world.step(dt);
    time += dt;
    final events = world.contactEvents;
    for (final e in events.begin) {
      final a = '${e.shapeA.body.userData}', b = '${e.shapeB.body.userData}';
      if ((a == 'danger' && b == 'car') || (a == 'car' && b == 'danger')) _hitDanger = true;
    }
    final p = car.position;
    final upsideDown = cos(car.angle) < -0.3;
    if (_hitDanger || p.y > fallY || upsideDown || time > timeLimit) {
      state = BridgeState.crashed;
    } else if (p.x >= level.flagX && (p.y - flagY).abs() < 0.9) {
      state = BridgeState.won;
    }
  }

  /// Height of the car's body when parked on the ground at the flag.
  double get flagY {
    for (final g in level.ground) {
      if (g.danger) continue;
      for (var i = 1; i < g.points.length; i++) {
        final a = g.points[i - 1], b = g.points[i];
        final lo = min(a.x, b.x), hi = max(a.x, b.x);
        if (level.flagX >= lo && level.flagX <= hi && hi > lo) {
          final t = (level.flagX - a.x) / (b.x - a.x);
          return a.y + (b.y - a.y) * t - 0.52;
        }
      }
    }
    return level.start.y;
  }

  /// Why the car crashed, for the screen.
  String get crashReason {
    if (_hitDanger) return 'Ouch, spikes!';
    if (car.position.y > fallY) return 'The car fell!';
    if (cos(car.angle) < -0.3) return 'The car flipped over!';
    return 'The car got stuck';
  }
}
