import 'package:flame/components.dart' show Vector2;

/// A string from a fixed pin to the snack.
class Rope {
  Rope(this.anchor, this.length);
  final Vector2 anchor;
  final double length;
  bool cut = false;
}

/// A pin that grabs the snack with a new string when it swings close.
class Hook {
  Hook(this.pos, this.reach);
  final Vector2 pos;
  final double reach;
  bool used = false;
}

/// A bubble that carries the snack upward until it's popped.
class Bubble {
  Bubble(this.pos, [this.radius = 28]);
  final Vector2 pos;
  final double radius;
  bool holding = false;
  bool popped = false;
}

/// A row of spikes from [a] to [b].
class Spikes {
  const Spikes(this.a, this.b);
  final Vector2 a;
  final Vector2 b;
}

/// A step of a known answer: at [time], cut rope [rope] or pop the bubble.
class SnackAction {
  const SnackAction.cut(this.time, this.rope) : pop = false;
  const SnackAction.popBubble(this.time)
    : pop = true,
      rope = -1;
  final double time;
  final int rope;
  final bool pop;
}

class SnackLevel {
  const SnackLevel({
    required this.snack,
    required this.ropes,
    required this.cat,
    required this.stars,
    required this.solution,
    this.hooks = const [],
    this.bubbles = const [],
    this.spikes = const [],
    this.hint = '',
  });

  final Vector2 snack;

  /// Each rope as (anchor, length).
  final List<(Vector2, double)> ropes;
  final Vector2 cat;
  final List<Vector2> stars;
  final List<(Vector2, double)> hooks;
  final List<Vector2> bubbles;
  final List<Spikes> spikes;
  final String hint;
  final List<SnackAction> solution;
}

/// The physics and rules of Kucing Snack, with no drawing code.
///
/// The snack is a point that swings on its strings (each string can go
/// slack but never stretch). Swipe across a string to cut it.
class SnackPuzzle {
  SnackPuzzle(this.level) {
    reset();
  }

  final SnackLevel level;

  static const double gravity = 900;
  static const double snackRadius = 15;
  static const double catReach = 34;
  static const double starReach = 26;
  static const double floatGravity = -520;

  final Vector2 pos = Vector2.zero();
  final Vector2 prev = Vector2.zero();
  final List<Rope> ropes = [];
  final List<Hook> hooks = [];
  final List<Bubble> bubbles = [];
  final Set<int> starsTaken = {};
  double time = 0;
  bool eaten = false;
  bool lost = false;

  void reset() {
    pos.setFrom(level.snack);
    prev.setFrom(level.snack);
    ropes
      ..clear()
      ..addAll([for (final (a, l) in level.ropes) Rope(a.clone(), l)]);
    hooks
      ..clear()
      ..addAll([for (final (p, r) in level.hooks) Hook(p.clone(), r)]);
    bubbles
      ..clear()
      ..addAll([for (final p in level.bubbles) Bubble(p.clone())]);
    starsTaken.clear();
    time = 0;
    eaten = false;
    lost = false;
  }

  bool get done => eaten || lost;
  Bubble? get carrying => bubbles.where((b) => b.holding && !b.popped).firstOrNull;
  Vector2 get velocity => (pos - prev) * 60;

  /// Cuts any rope crossed by a swipe from [a] to [b]. Returns how many.
  int swipe(Vector2 a, Vector2 b) {
    var count = 0;
    for (final r in ropes) {
      if (r.cut) continue;
      if (_segmentsCross(a, b, r.anchor, pos)) {
        r.cut = true;
        count++;
      }
    }
    return count;
  }

  /// Pops the bubble carrying the snack, if [at] is on it.
  bool tap(Vector2 at) {
    final b = carrying;
    if (b == null || (at - pos).length > b.radius + 14) return false;
    b.popped = true;
    return true;
  }

  void cutRope(int i) => ropes[i].cut = true;

  void popBubble() => carrying?.popped = true;

  /// Advances by [dt] (best called with 1/60).
  void step(double dt) {
    if (done) return;
    time += dt;
    final carrier = carrying;
    final g = carrier != null ? floatGravity : gravity;
    // Bubbles soak up up-and-down speed but let the snack keep drifting.
    final raw = pos - prev;
    final v = carrier != null ? Vector2(raw.x * 0.99, raw.y * 0.94) : raw * 0.995;
    prev.setFrom(pos);
    pos.add(v + Vector2(0, g * dt * dt));

    // Strings pull the snack back when stretched.
    for (var k = 0; k < 4; k++) {
      for (final r in ropes) {
        if (r.cut) continue;
        final d = pos - r.anchor;
        final len = d.length;
        if (len > r.length) pos.setFrom(r.anchor + d * (r.length / len));
      }
    }
    if (carrier != null) carrier.pos.setFrom(pos);

    for (final h in hooks) {
      if (!h.used && (pos - h.pos).length < h.reach) {
        h.used = true;
        ropes.add(Rope(h.pos.clone(), (pos - h.pos).length));
      }
    }
    for (final b in bubbles) {
      if (!b.holding && !b.popped && (pos - b.pos).length < b.radius) b.holding = true;
    }
    for (var i = 0; i < level.stars.length; i++) {
      if ((pos - level.stars[i]).length < starReach) starsTaken.add(i);
    }
    for (final s in level.spikes) {
      if (_distToSegment(pos, s.a, s.b) < snackRadius + 4) lost = true;
    }
    if ((pos - level.cat).length < catReach) eaten = true;
    if (pos.y > 420 || pos.y < -470 || pos.x.abs() > 260) lost = true;
  }

  static double _distToSegment(Vector2 p, Vector2 a, Vector2 b) {
    final ab = b - a;
    final t = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
    return (p - (a + ab * t)).length;
  }

  static bool _segmentsCross(Vector2 p1, Vector2 p2, Vector2 q1, Vector2 q2) {
    double cross(Vector2 o, Vector2 a, Vector2 b) => (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
    final d1 = cross(q1, q2, p1), d2 = cross(q1, q2, p2), d3 = cross(p1, p2, q1), d4 = cross(p1, p2, q2);
    return ((d1 > 0) != (d2 > 0)) && ((d3 > 0) != (d4 > 0));
  }

  /// Runs the level's known answer (for tests).
  void playSolution({double maxTime = 10}) {
    final actions = [...level.solution];
    while (time < maxTime && !done) {
      while (actions.isNotEmpty && actions.first.time <= time) {
        final a = actions.removeAt(0);
        a.pop ? popBubble() : cutRope(a.rope);
      }
      step(1 / 60);
    }
  }

  int get stars => starsTaken.length;
}
