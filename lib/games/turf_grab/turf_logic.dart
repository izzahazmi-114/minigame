import 'dart:collection';
import 'dart:math';

/// Directions on the grid.
enum Dir {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const Dir(this.dx, this.dy);
  final int dx;
  final int dy;

  bool isOpposite(Dir other) => dx == -other.dx && dy == -other.dy;
}

/// One painter on the field: the player (id 1) or a computer rival.
class Painter {
  Painter(this.id, this.x, this.y, this.dir);

  final int id;
  int x;
  int y;
  Dir dir;

  /// Where the head was before the last step, for smooth drawing.
  int prevX = 0;
  int prevY = 0;
  bool alive = true;
  final List<int> trail = [];

  /// Seconds until a knocked-out rival comes back.
  double respawn = 0;

  // Computer planning.
  int outSteps = 0;
  int target = 4;
}

/// What happened during one tick, for effects and scoring.
class TurfEvents {
  final List<(int, int)> knockouts = []; // (victim, by) — by is 0 for a crash
  final Map<int, int> captured = {}; // painter id → cells gained
}

/// The rules of Turf Grab, with no drawing code.
///
/// Every painter owns some ground. Leaving it draws a trail; getting back
/// home claims the trail and everything it encloses. Crossing someone's
/// trail knocks them out. Running into your own trail or the edge knocks
/// you out.
class Turf {
  Turf({this.width = 30, this.height = 42, this.rivals = 3, Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final int width;
  final int height;
  final int rivals;
  final Random _rng;

  late final List<int> owner = List.filled(width * height, 0);
  late final List<int> trailOf = List.filled(width * height, 0);
  final List<Painter> painters = [];

  static const double respawnTime = 2.5;

  int idx(int x, int y) => y * width + x;
  bool inside(int x, int y) => x >= 0 && x < width && y >= 0 && y < height;

  Painter get player => painters.first;

  void reset() {
    owner.fillRange(0, owner.length, 0);
    trailOf.fillRange(0, trailOf.length, 0);
    painters.clear();
    final spots = [
      (width ~/ 2, height * 3 ~/ 4),
      (width ~/ 4, height ~/ 4),
      (width * 3 ~/ 4, height ~/ 4),
      (width * 3 ~/ 4, height * 3 ~/ 5),
    ];
    for (var i = 0; i <= rivals; i++) {
      final (x, y) = spots[i % spots.length];
      final p = Painter(i + 1, x, y, i == 0 ? Dir.up : Dir.values[_rng.nextInt(4)]);
      painters.add(p);
      _claimStart(p);
    }
  }

  void _claimStart(Painter p) {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final x = p.x + dx, y = p.y + dy;
        if (inside(x, y)) owner[idx(x, y)] = p.id;
      }
    }
    p
      ..prevX = p.x
      ..prevY = p.y
      ..alive = true
      ..outSteps = 0
      ..trail.clear();
  }

  int area(int id) => owner.where((o) => o == id).length;
  double share(int id) => area(id) / owner.length;

  /// Turns [p] unless that would reverse straight into its own trail.
  void steer(Painter p, Dir d) {
    if (p.trail.isNotEmpty && d.isOpposite(p.dir)) return;
    p.dir = d;
  }

  /// Moves every living painter one cell.
  TurfEvents tick() {
    final ev = TurfEvents();
    for (final p in painters) {
      if (p.alive && p.id != 1) _think(p);
    }
    for (final p in painters) {
      if (!p.alive) continue;
      p.prevX = p.x;
      p.prevY = p.y;
      final nx = p.x + p.dir.dx, ny = p.y + p.dir.dy;
      if (!inside(nx, ny)) {
        _knockOut(p, 0, ev);
        continue;
      }
      p.x = nx;
      p.y = ny;
      final i = idx(nx, ny);
      final t = trailOf[i];
      if (t == p.id) {
        _knockOut(p, 0, ev);
        continue;
      }
      if (t != 0) _knockOut(painters[t - 1], p.id, ev);

      if (owner[i] == p.id) {
        if (p.trail.isNotEmpty) {
          final gained = _capture(p, ev);
          if (gained > 0) ev.captured[p.id] = gained;
        }
        p.outSteps = 0;
      } else {
        trailOf[i] = p.id;
        p.trail.add(i);
        p.outSteps++;
      }
    }
    // Anyone left with no ground at all is out.
    for (final p in painters) {
      if (p.alive && area(p.id) == 0) _knockOut(p, 0, ev);
    }
    return ev;
  }

  /// Counts down knocked-out rivals and brings them back.
  void updateRespawns(double dt) {
    for (final p in painters.skip(1)) {
      if (p.alive) continue;
      p.respawn -= dt;
      if (p.respawn <= 0) _respawn(p);
    }
  }

  void _respawn(Painter p) {
    // Find an unowned 3 × 3 patch away from the edges.
    for (var attempt = 0; attempt < 200; attempt++) {
      final x = 2 + _rng.nextInt(width - 4), y = 2 + _rng.nextInt(height - 4);
      var free = true;
      for (var dy = -2; dy <= 2 && free; dy++) {
        for (var dx = -2; dx <= 2 && free; dx++) {
          final i = idx(x + dx, y + dy);
          if (owner[i] != 0 || trailOf[i] != 0) free = false;
        }
      }
      if (!free) continue;
      p
        ..x = x
        ..y = y
        ..dir = Dir.values[_rng.nextInt(4)];
      _claimStart(p);
      return;
    }
    p.respawn = 1; // Board too full right now; try again soon.
  }

  void _knockOut(Painter p, int by, TurfEvents ev) {
    if (!p.alive) return;
    p.alive = false;
    p.respawn = respawnTime;
    for (final i in p.trail) {
      if (trailOf[i] == p.id) trailOf[i] = 0;
    }
    p.trail.clear();
    for (var i = 0; i < owner.length; i++) {
      if (owner[i] == p.id) owner[i] = 0;
    }
    ev.knockouts.add((p.id, by));
  }

  /// Claims [p]'s trail and every cell it encloses. Returns cells gained.
  int _capture(Painter p, TurfEvents ev) {
    final before = area(p.id);
    for (final i in p.trail) {
      owner[i] = p.id;
      trailOf[i] = 0;
    }
    p.trail.clear();

    // Flood from the border through cells p doesn't own; whatever the flood
    // can't reach is enclosed.
    final outside = List.filled(owner.length, false);
    final queue = Queue<int>();
    void seed(int x, int y) {
      final i = idx(x, y);
      if (!outside[i] && owner[i] != p.id) {
        outside[i] = true;
        queue.add(i);
      }
    }

    for (var x = 0; x < width; x++) {
      seed(x, 0);
      seed(x, height - 1);
    }
    for (var y = 0; y < height; y++) {
      seed(0, y);
      seed(width - 1, y);
    }
    while (queue.isNotEmpty) {
      final i = queue.removeFirst();
      final x = i % width, y = i ~/ width;
      for (final d in Dir.values) {
        final nx = x + d.dx, ny = y + d.dy;
        if (inside(nx, ny)) seed(nx, ny);
      }
    }
    final caught = <int>{};
    for (var i = 0; i < owner.length; i++) {
      if (!outside[i] && owner[i] != p.id) {
        owner[i] = p.id;
        if (trailOf[i] != 0 && trailOf[i] != p.id) caught.add(trailOf[i]);
      }
    }
    // A rival whose trail gets fenced in is knocked out.
    for (final id in caught) {
      _knockOut(painters[id - 1], p.id, ev);
    }
    return area(p.id) - before;
  }

  // ---- Computer rivals ----

  bool _safe(Painter p, Dir d) {
    final nx = p.x + d.dx, ny = p.y + d.dy;
    if (!inside(nx, ny)) return false;
    if (p.trail.isNotEmpty && d.isOpposite(p.dir)) return false;
    return trailOf[idx(nx, ny)] != p.id;
  }

  void _think(Painter p) {
    final options = Dir.values.where((d) => _safe(p, d)).toList();
    if (options.isEmpty) return;

    // Go for any trail cell right next to us.
    for (final d in options) {
      final t = trailOf[idx(p.x + d.dx, p.y + d.dy)];
      if (t != 0 && t != p.id) {
        p.dir = d;
        return;
      }
    }

    final home = owner[idx(p.x, p.y)] == p.id;
    if (home) {
      p.target = 4 + _rng.nextInt(7);
      // Wander, preferring to keep going straight.
      if (!options.contains(p.dir) || _rng.nextDouble() < 0.2) {
        p.dir = options[_rng.nextInt(options.length)];
      }
      return;
    }

    // Head home early if the player is close to our trail.
    final pl = player;
    var danger = false;
    if (pl.alive) {
      for (final i in p.trail) {
        if ((i % width - pl.x).abs() + (i ~/ width - pl.y).abs() <= 4) {
          danger = true;
          break;
        }
      }
    }

    if (p.outSteps >= p.target || danger) {
      // Step toward the nearest home cell.
      final goal = _nearestHome(p);
      if (goal != null) {
        options.sort((a, b) {
          int dist(Dir d) => (p.x + d.dx - goal.$1).abs() + (p.y + d.dy - goal.$2).abs();
          return dist(a).compareTo(dist(b));
        });
        p.dir = options.first;
        return;
      }
    }
    // Out exploring: turn now and then to sketch a loop.
    if (!options.contains(p.dir) || p.outSteps == p.target ~/ 2 || _rng.nextDouble() < 0.08) {
      final turns = options.where((d) => d != p.dir).toList();
      p.dir = (turns.isNotEmpty ? turns : options)[_rng.nextInt(turns.isNotEmpty ? turns.length : options.length)];
    }
  }

  (int, int)? _nearestHome(Painter p) {
    (int, int)? best;
    var bestD = 1 << 30;
    for (var i = 0; i < owner.length; i++) {
      if (owner[i] != p.id) continue;
      final x = i % width, y = i ~/ width;
      final d = (x - p.x).abs() + (y - p.y).abs();
      if (d < bestD) {
        bestD = d;
        best = (x, y);
      }
    }
    return best;
  }
}
