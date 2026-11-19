import 'dart:math';

import 'package:flame_forge2d/flame_forge2d.dart';

// Everything here is in meters, with y growing downward (gravity is +y).
// The play area is roughly x -5..5 and y -5.5..8.

/// A static line of the level: a wall, ledge, ramp or floor. Lines that
/// share a [tag] count as one thing for goals ("red", "floor", ...).
class LevelLine {
  const LevelLine(this.points, {this.tag = 'wall'});

  final List<Vector2> points;
  final String tag;
}

enum ThingKind { ball, box, egg, plank }

/// Something that moves: a ball, box, egg or plank.
class Thing {
  const Thing(this.id, this.kind, this.position, {this.size = 0.35, this.halfHeight = 0.12, this.angle = 0, this.pivot = false, this.density = 1});

  final String id;
  final ThingKind kind;
  final Vector2 position;

  /// Radius for balls and eggs; half width for boxes and planks.
  final double size;

  /// Half height for boxes and planks.
  final double halfHeight;
  final double angle;

  /// Pinned at its centre so it can only turn (a see-saw).
  final bool pivot;
  final double density;
}

/// What the player has to make happen.
sealed class Goal {
  const Goal();
}

/// [a] touches [b] (thing ids or line tags).
class TouchGoal extends Goal {
  const TouchGoal(this.a, this.b);
  final String a;
  final String b;
}

/// [thing] rests inside the zone for a moment.
class ReachGoal extends Goal {
  const ReachGoal(this.thing, this.left, this.top, this.right, this.bottom);
  final String thing;
  final double left, top, right, bottom;
  bool contains(Vector2 p) => p.x > left && p.x < right && p.y > top && p.y < bottom;
}

/// [thing] leaves the play area.
class OffGoal extends Goal {
  const OffGoal(this.thing);
  final String thing;
}

/// [thing] avoids touching any of [dangers] for [seconds].
class ProtectGoal extends Goal {
  const ProtectGoal(this.thing, this.dangers, this.seconds);
  final String thing;
  final List<String> dangers;
  final double seconds;
}

/// [thing] (a see-saw plank) stays within [maxTilt] radians of level for
/// [seconds].
class BalanceGoal extends Goal {
  const BalanceGoal(this.thing, this.seconds, {this.maxTilt = 0.12});
  final String thing;
  final double seconds;
  final double maxTilt;
}

/// One puzzle.
class DrawLevel {
  const DrawLevel({
    required this.title,
    required this.hint,
    required this.goal,
    required this.lines,
    required this.things,
    required this.solution,
    this.pins = const [],
    this.inkLimit = 14,
    this.maxStrokes,
    this.starStrokes = 1,
    this.starInk = 4,
  });

  /// The instruction on the sticky note.
  final String title;

  /// A short tip shown with the hint.
  final String hint;
  final Goal goal;
  final List<LevelLine> lines;
  final List<Thing> things;

  /// Points where a stroke started nearby hangs and swings.
  final List<Vector2> pins;

  /// Meters of ink available.
  final double inkLimit;

  /// Some levels allow only this many strokes.
  final int? maxStrokes;

  /// Two stars for solving with at most this many strokes.
  final int starStrokes;

  /// Three stars for also using at most this much ink.
  final double starInk;

  /// A known answer: strokes as lists of points. Used for hints and tests.
  final List<List<Vector2>> solution;
}

/// A finished stroke: the body it became and its shape in local space.
class InkStroke {
  InkStroke(this.body, this.local, this.pinned);
  final Body body;
  final List<Vector2> local;
  final bool pinned;
}

/// The physics and rules of Draw It Out, with no drawing code.
///
/// Nothing moves until the first stroke is finished; after that the world
/// runs and more strokes can still be added.
class DrawPuzzle {
  DrawPuzzle(this.level) {
    reset();
  }

  final DrawLevel level;

  static const double inkRadius = 0.09;
  static const double minStep = 0.12;
  static const double pinReach = 0.4;
  static const double fallLimit = 10.5;
  static const double reachHold = 0.5;

  late World world;
  final Map<String, Body> things = {};
  final List<InkStroke> strokes = [];
  final Map<String, int> _touching = {};

  /// The stroke being drawn, in world points.
  final List<Vector2> drawing = [];
  double inkUsed = 0;
  int strokesUsed = 0;
  bool running = false;

  /// Seconds the world has been running.
  double time = 0;
  bool solved = false;

  /// Set when a protect goal is broken; the level should be retried.
  bool failed = false;
  double _hold = 0;
  bool _alive = false;

  double get inkLeft => max(0, level.inkLimit - inkUsed - _drawingLength);

  double get _drawingLength {
    var len = 0.0;
    for (var i = 1; i < drawing.length; i++) {
      len += drawing[i].distanceTo(drawing[i - 1]);
    }
    return len;
  }

  bool get strokesLeft => level.maxStrokes == null || strokesUsed < level.maxStrokes!;

  /// Stars for the solve so far: 1, 2 or 3 (0 if unsolved).
  int get stars {
    if (!solved) return 0;
    if (strokesUsed > level.starStrokes) return 1;
    return inkUsed <= level.starInk ? 3 : 2;
  }

  void reset() {
    if (_alive) world.destroy();
    world = World(gravity: Vector2(0, 10));
    _alive = true;
    things.clear();
    strokes.clear();
    _touching.clear();
    drawing.clear();
    inkUsed = 0;
    strokesUsed = 0;
    running = false;
    time = 0;
    solved = false;
    failed = false;
    _hold = 0;

    final ground = world.createBody(BodyDef(userData: 'wall'));
    for (final line in level.lines) {
      final body = line.tag == 'wall' ? ground : world.createBody(BodyDef(userData: line.tag));
      for (var i = 1; i < line.points.length; i++) {
        body.createShape(Capsule(center1: line.points[i - 1], center2: line.points[i], radius: 0.06), _def(friction: 0.7));
      }
    }
    for (final pin in level.pins) {
      ground.createShape(Circle(radius: 0.08, center: pin), ShapeDef(isSensor: true));
    }
    for (final t in level.things) {
      final body = world.createBody(BodyDef(
        type: BodyType.dynamic,
        position: t.position.clone(),
        rotation: Rot.fromAngle(t.angle),
        userData: t.id,
        isBullet: t.kind == ThingKind.ball || t.kind == ThingKind.egg,
        angularDamping: 0.1,
      ));
      final geometry = switch (t.kind) {
        ThingKind.ball || ThingKind.egg => Circle(radius: t.size),
        ThingKind.box || ThingKind.plank => Polygon.box(t.size, t.halfHeight),
      };
      body.createShape(geometry, _def(density: t.density, friction: 0.5, restitution: t.kind == ThingKind.ball ? 0.2 : 0.05));
      if (t.pivot) {
        // Its own anchor, so the plank still collides with the level's lines.
        final anchor = world.createBody(BodyDef(position: t.position.clone(), userData: 'pivot'));
        world.createRevoluteJoint(RevoluteJointDef(bodyA: anchor, bodyB: body));
      }
      things[t.id] = body;
    }
  }

  ShapeDef _def({double density = 1, double friction = 0.6, double restitution = 0.05}) => ShapeDef(
    density: density,
    enableContactEvents: true,
    material: SurfaceMaterial(friction: friction, restitution: restitution),
  );

  void dispose() {
    if (_alive) world.destroy();
    _alive = false;
  }

  // ---- Drawing ----

  /// Whether ink can go at [p]: inside the page and not inside anything.
  bool canInkAt(Vector2 p) {
    if (p.x.abs() > 5 || p.y < -6 || p.y > 8.5) return false;
    const r = inkRadius + 0.02;
    final shapes = world.overlapAabb(Aabb(p - Vector2(r, r), p + Vector2(r, r)));
    for (final s in shapes) {
      if (s.isSensor) continue;
      if (_shapeNear(s, p, r)) return false;
    }
    return true;
  }

  bool _shapeNear(Shape s, Vector2 p, double r) {
    // A short ray through the point catches thin lines and solid shapes.
    for (final d in [Vector2(r * 2, 0), Vector2(0, r * 2)]) {
      if (world.castRayClosest(p - d / 2, d) != null) return true;
    }
    return s.testPoint(p);
  }

  /// Starts a stroke at [p]. Returns false if ink can't start there.
  bool beginStroke(Vector2 p) {
    drawing.clear();
    if (solved || failed || !strokesLeft || inkLeft < minStep || !canInkAt(p)) return false;
    drawing.add(p.clone());
    return true;
  }

  /// Extends the stroke toward [p]. The ink stops at anything in the way.
  void extendStroke(Vector2 p) {
    if (drawing.isEmpty) return;
    final last = drawing.last;
    final d = p - last;
    if (d.length < minStep) return;
    if (d.length > inkLeft) return;
    final hit = world.castRayClosest(last, d + d.normalized() * inkRadius);
    if (hit != null) return;
    if (!canInkAt(p)) return;
    drawing.add(p.clone());
  }

  /// Turns the stroke into a solid object. Returns it, or null if the
  /// stroke was too short (a tap).
  InkStroke? endStroke() {
    if (drawing.length < 2 || _drawingLength < 0.25) {
      drawing.clear();
      return null;
    }
    final pts = simplify(drawing, 0.04);
    final length = _drawingLength;
    drawing.clear();
    return addStroke(pts, inkCost: length);
  }

  /// Adds a stroke straight from points (used by endStroke, tests and hints).
  InkStroke addStroke(List<Vector2> points, {double? inkCost}) {
    final origin = points.first.clone();
    final local = [for (final p in points) p - origin];
    final body = world.createBody(BodyDef(type: BodyType.dynamic, position: origin, userData: 'ink', angularDamping: 0.2));
    for (var i = 1; i < local.length; i++) {
      body.createShape(Capsule(center1: local[i - 1], center2: local[i], radius: inkRadius), _def(density: 1.2, friction: 0.9));
    }
    if (local.length == 1) body.createShape(Circle(radius: inkRadius), _def());

    // Starting or ending on a pin hangs the stroke there.
    Vector2? pin;
    for (final candidate in level.pins) {
      if (candidate.distanceTo(points.first) < pinReach || candidate.distanceTo(points.last) < pinReach) {
        pin = candidate;
        break;
      }
    }
    if (pin != null) {
      final anchor = world.createBody(BodyDef(position: pin.clone(), userData: 'pin'));
      world.createRevoluteJoint(RevoluteJointDef(bodyA: anchor, bodyB: body, localAnchorB: pin - origin));
    }
    final stroke = InkStroke(body, local, pin != null);
    strokes.add(stroke);
    var len = 0.0;
    for (var i = 1; i < points.length; i++) {
      len += points[i].distanceTo(points[i - 1]);
    }
    inkUsed += inkCost ?? len;
    strokesUsed++;
    running = true;
    return stroke;
  }

  /// Takes back the last stroke.
  bool undo() {
    if (strokes.isEmpty || solved) return false;
    final s = strokes.removeLast();
    for (final j in s.body.joints) {
      final other = j.bodyA == s.body ? j.bodyB : j.bodyA;
      if (other.userData == 'pin') other.destroy();
    }
    _forgetContacts(s.body);
    s.body.destroy();
    return true;
  }

  void _forgetContacts(Body b) {
    // Contacts with a destroyed body won't report an end event.
    _touching.removeWhere((key, _) => key.split('|').contains('ink'));
  }

  // ---- Simulation ----

  static String _pair(String a, String b) => a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

  bool touching(String a, String b) => (_touching[_pair(a, b)] ?? 0) > 0;

  /// Advances the world by [dt] seconds and checks the goal.
  void step(double dt) {
    if (!running || solved || failed) return;
    world.step(dt);
    time += dt;
    final events = world.contactEvents;
    for (final e in events.begin) {
      final key = _pair('${e.shapeA.body.userData}', '${e.shapeB.body.userData}');
      _touching[key] = (_touching[key] ?? 0) + 1;
    }
    for (final e in events.end) {
      if (!e.shapeA.isValid || !e.shapeB.isValid) continue;
      final key = _pair('${e.shapeA.body.userData}', '${e.shapeB.body.userData}');
      _touching[key] = max(0, (_touching[key] ?? 0) - 1);
    }
    _checkGoal(dt);
  }

  void _checkGoal(double dt) {
    final goal = level.goal;
    switch (goal) {
      case TouchGoal(:final a, :final b):
        if (touching(a, b)) solved = true;
      case ReachGoal():
        // Passing through doesn't count: the thing has to settle there.
        final body = things[goal.thing]!;
        final settled = goal.contains(body.position) && body.linearVelocity.length < 1.0;
        _hold = settled ? _hold + dt : 0;
        if (_hold >= reachHold) solved = true;
      case OffGoal(:final thing):
        final p = things[thing]!.position;
        if (p.y > fallLimit || p.x.abs() > 6.5) solved = true;
      case ProtectGoal(:final thing, :final dangers, :final seconds):
        final p = things[thing]!.position;
        if (dangers.any((d) => touching(thing, d)) || p.y > fallLimit) {
          failed = true;
        } else if (time >= seconds) {
          solved = true;
        }
      case BalanceGoal(:final thing, :final seconds, :final maxTilt):
        final angle = things[thing]!.angle;
        final tilt = atan2(sin(angle), cos(angle)).abs();
        _hold = tilt <= maxTilt ? _hold + dt : 0;
        if (_hold >= seconds) solved = true;
    }
  }

  /// How far through a hold-style goal we are (0–1), for a progress ring.
  double get progress => switch (level.goal) {
    ReachGoal() => (_hold / reachHold).clamp(0.0, 1.0),
    BalanceGoal(:final seconds) => (_hold / seconds).clamp(0.0, 1.0),
    ProtectGoal(:final seconds) => running ? (time / seconds).clamp(0.0, 1.0) : 0,
    _ => solved ? 1 : 0,
  };
}

/// Drops points that barely change the line's shape (Ramer–Douglas–Peucker).
List<Vector2> simplify(List<Vector2> pts, double epsilon) {
  if (pts.length < 3) return [for (final p in pts) p.clone()];
  var maxD = 0.0;
  var index = 0;
  final a = pts.first, b = pts.last;
  for (var i = 1; i < pts.length - 1; i++) {
    final d = _distToSegment(pts[i], a, b);
    if (d > maxD) {
      maxD = d;
      index = i;
    }
  }
  if (maxD <= epsilon) return [a.clone(), b.clone()];
  final left = simplify(pts.sublist(0, index + 1), epsilon);
  final right = simplify(pts.sublist(index), epsilon);
  return [...left.sublist(0, left.length - 1), ...right];
}

double _distToSegment(Vector2 p, Vector2 a, Vector2 b) {
  final ab = b - a;
  final len2 = ab.length2;
  if (len2 == 0) return p.distanceTo(a);
  final t = ((p - a).dot(ab) / len2).clamp(0.0, 1.0);
  return p.distanceTo(a + ab * t);
}
