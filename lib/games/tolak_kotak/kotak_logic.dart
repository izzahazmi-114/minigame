import 'dart:collection';
import 'dart:math';

/// The rules of Tolak Kotak, with no drawing code. A porter walks around a
/// storeroom and pushes crates onto goal spots. Crates can be pushed one at
/// a time but never pulled. Cells are numbered `row * width + col`.
enum Dir {
  up(-1, 0),
  down(1, 0),
  left(0, -1),
  right(0, 1);

  const Dir(this.dr, this.dc);

  final int dr;
  final int dc;

  Dir get opposite => switch (this) {
    Dir.up => Dir.down,
    Dir.down => Dir.up,
    Dir.left => Dir.right,
    Dir.right => Dir.left,
  };
}

enum StepResult { blocked, walked, pushed }

class KotakRoom {
  const KotakRoom({required this.width, required this.height, required this.walls, required this.goals});

  final int width;
  final int height;
  final Set<int> walls;
  final Set<int> goals;

  int get cellCount => width * height;

  bool isWall(int cell) => walls.contains(cell);

  /// The cell next to [cell] in direction [d], or null off the grid.
  int? neighbour(int cell, Dir d) {
    final r = cell ~/ width + d.dr, c = cell % width + d.dc;
    if (r < 0 || c < 0 || r >= height || c >= width) return null;
    return r * width + c;
  }
}

class KotakBoard {
  KotakBoard(this.room, Set<int> crates, int player)
    : _startCrates = Set.unmodifiable(crates),
      _startPlayer = player,
      _crates = {...crates},
      _player = player {
    _snapshots.add((Set.unmodifiable(crates), player, 0));
  }

  /// Reads a room drawn as text: `#` wall, `.` goal, `$` crate, `*` crate on
  /// a goal, `@` porter, `+` porter on a goal, space floor.
  factory KotakBoard.parse(List<String> rows) {
    final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    final walls = <int>{}, goals = <int>{}, crates = <int>{};
    var player = -1;
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < width; c++) {
        final ch = c < rows[r].length ? rows[r][c] : '#';
        final cell = r * width + c;
        switch (ch) {
          case '#':
            walls.add(cell);
          case '.':
            goals.add(cell);
          case r'$':
            crates.add(cell);
          case '*':
            crates.add(cell);
            goals.add(cell);
          case '@':
            player = cell;
          case '+':
            player = cell;
            goals.add(cell);
        }
      }
    }
    return KotakBoard(KotakRoom(width: width, height: rows.length, walls: walls, goals: goals), crates, player);
  }

  final KotakRoom room;
  final Set<int> _startCrates;
  final int _startPlayer;
  final Set<int> _crates;
  int _player;
  int _steps = 0;

  /// The position after each push, starting with the start position.
  final List<(Set<int>, int, int)> _snapshots = [];

  Set<int> get crates => UnmodifiableSetView(_crates);
  int get player => _player;
  int get steps => _steps;
  int get pushes => _snapshots.length - 1;
  bool get canUndo => pushes > 0;

  bool get isSolved => _crates.every(room.goals.contains);

  bool _free(int? cell) => cell != null && !room.isWall(cell) && !_crates.contains(cell);

  StepResult step(Dir d) {
    final next = room.neighbour(_player, d);
    if (next == null || room.isWall(next)) return StepResult.blocked;
    if (_crates.contains(next)) {
      final beyond = room.neighbour(next, d);
      if (!_free(beyond)) return StepResult.blocked;
      _crates
        ..remove(next)
        ..add(beyond!);
      _player = next;
      _steps++;
      _snapshots.add((Set.unmodifiable(_crates), _player, _steps));
      return StepResult.pushed;
    }
    _player = next;
    _steps++;
    return StepResult.walked;
  }

  /// Shortest walk to [cell] without touching any crate, or null when it
  /// can't be reached. Empty when already there.
  List<Dir>? pathTo(int cell) {
    if (cell < 0 || cell >= room.cellCount || !_free(cell)) return null;
    if (cell == _player) return [];
    final from = <int, (int, Dir)>{};
    final queue = Queue<int>()..add(_player);
    final seen = {_player};
    while (queue.isNotEmpty) {
      final at = queue.removeFirst();
      for (final d in Dir.values) {
        final n = room.neighbour(at, d);
        if (!_free(n) || !seen.add(n!)) continue;
        from[n] = (at, d);
        if (n == cell) {
          final path = <Dir>[];
          var k = n;
          while (k != _player) {
            final (prev, step) = from[k]!;
            path.add(step);
            k = prev;
          }
          return path.reversed.toList();
        }
        queue.add(n);
      }
    }
    return null;
  }

  /// Walks to [cell]. Never pushes. False when it can't get there or is
  /// already there.
  bool walkTo(int cell) {
    final path = pathTo(cell);
    if (path == null || path.isEmpty) return false;
    for (final d in path) {
      step(d);
    }
    return true;
  }

  /// Takes back the last push, along with any walking since the push before.
  void undo() {
    if (!canUndo) return;
    _snapshots.removeLast();
    _restore(_snapshots.last);
  }

  void restart() {
    _snapshots
      ..clear()
      ..add((_startCrates, _startPlayer, 0));
    _restore(_snapshots.last);
  }

  void _restore((Set<int>, int, int) s) {
    _crates
      ..clear()
      ..addAll(s.$1);
    _player = s.$2;
    _steps = s.$3;
  }

  /// A crate off its goal, wedged in a corner, can never move again.
  bool get hasStuckCrate {
    for (final c in _crates) {
      if (room.goals.contains(c)) continue;
      bool wall(Dir d) {
        final n = room.neighbour(c, d);
        return n == null || room.isWall(n);
      }

      if ((wall(Dir.up) || wall(Dir.down)) && (wall(Dir.left) || wall(Dir.right))) return true;
    }
    return false;
  }
}

// ---- Solving and making levels ---------------------------------------------

typedef KotakPush = ({int crate, Dir dir});

/// Every cell the porter can walk to from [from] without moving a crate.
List<bool> _reach(KotakRoom room, Set<int> crates, int from) {
  final seen = List.filled(room.cellCount, false);
  seen[from] = true;
  final stack = [from];
  while (stack.isNotEmpty) {
    final at = stack.removeLast();
    for (final d in Dir.values) {
      final n = room.neighbour(at, d);
      if (n == null || seen[n] || room.isWall(n) || crates.contains(n)) continue;
      seen[n] = true;
      stack.add(n);
    }
  }
  return seen;
}

/// One position: the crates, plus the smallest cell the porter can reach
/// (any cell in the same open area is the same position for pushing).
/// Packed base 128 with arithmetic only, so it stays exact on the web.
int _key(int playerArea, Iterable<int> crates) {
  var key = playerArea;
  for (final c in crates.toList()..sort()) {
    key = key * 128 + c;
  }
  return key;
}

(int, List<int>) _unkey(int key, int crateCount) {
  final crates = List.filled(crateCount, 0);
  for (var i = crateCount - 1; i >= 0; i--) {
    crates[i] = key % 128;
    key ~/= 128;
  }
  return (key, crates);
}

int _area(List<bool> reach) => reach.indexOf(true);

/// Fewest pushes that solve [board] from where it is now. Empty when solved;
/// null when it can't be solved or the search visits more than [maxStates]
/// positions.
List<KotakPush>? solveKotak(KotakBoard board, {int maxStates = 200000}) {
  final room = board.room;
  if (board.isSolved) return [];
  final n = board.crates.length;
  final startReach = _reach(room, board.crates, board.player);
  final startKey = _key(_area(startReach), board.crates);
  final parent = <int, (int, KotakPush)>{startKey: (startKey, (crate: -1, dir: Dir.up))};
  final queue = Queue<int>()..add(startKey);
  while (queue.isNotEmpty) {
    final key = queue.removeFirst();
    final (area, list) = _unkey(key, n);
    final crates = list.toSet();
    final reach = _reach(room, crates, area);
    for (final c in list) {
      for (final d in Dir.values) {
        final behind = room.neighbour(c, d.opposite);
        final ahead = room.neighbour(c, d);
        if (behind == null || !reach[behind]) continue;
        if (ahead == null || room.isWall(ahead) || crates.contains(ahead)) continue;
        final moved = {...crates}
          ..remove(c)
          ..add(ahead);
        final nk = _key(_area(_reach(room, moved, c)), moved);
        if (parent.containsKey(nk)) continue;
        if (parent.length >= maxStates) return null;
        parent[nk] = (key, (crate: c, dir: d));
        if (moved.every(room.goals.contains)) {
          final path = <KotakPush>[];
          var k = nk;
          while (k != startKey) {
            final (prev, push) = parent[k]!;
            path.add(push);
            k = prev;
          }
          return path.reversed.toList();
        }
        queue.add(nk);
      }
    }
  }
  return null;
}

/// Room size inside the walls, crate count and fewest-pushes band per level.
({int size, int crates, int lo, int hi}) kotakSpec(int level) {
  if (level <= 3) return (size: 6, crates: 2, lo: 4, hi: 8);
  if (level <= 8) return (size: 7, crates: level.isEven ? 3 : 2, lo: 9, hi: 15);
  if (level <= 15) return (size: 8, crates: 3, lo: 16, hi: 25);
  // Four crates in a 9×9 room is too many positions to search in time.
  return (size: 9, crates: 3, lo: 26, hi: 80);
}

/// How long the level maker may search. On phones it runs in the background
/// while the player is busy with the level before; on the web it shares the
/// screen's thread, so it stays short.
Duration kotakBudget(int level, {required bool web}) {
  if (web) return const Duration(milliseconds: 300);
  return Duration(milliseconds: level >= 16 ? 6000 : 3000);
}

class KotakLevel {
  const KotakLevel(this.board, this.fewest, [this.distances = const {}]);

  final KotakBoard board;

  /// The fewest pushes that solve [board].
  final int fewest;

  /// Fewest pushes left from positions near the solution path, found while
  /// making the level. Lets [hintFor] answer instantly.
  final Map<int, int> distances;
}

/// The key of [board]'s current position, as used in [KotakLevel.distances].
int positionKey(KotakBoard board) =>
    _key(_area(_reach(board.room, board.crates, board.player)), board.crates);

/// The next push on a shortest way to the solution, or null when there is
/// none. Uses [distances] when the position is in it, else a short search.
KotakPush? hintFor(KotakBoard board, Map<int, int> distances) {
  if (board.isSolved) return null;
  final here = distances[positionKey(board)];
  if (here != null) {
    final room = board.room;
    final crates = board.crates.toSet();
    final reach = _reach(room, crates, board.player);
    for (final c in crates) {
      for (final d in Dir.values) {
        final behind = room.neighbour(c, d.opposite);
        final ahead = room.neighbour(c, d);
        if (behind == null || !reach[behind]) continue;
        if (ahead == null || room.isWall(ahead) || crates.contains(ahead)) continue;
        final moved = {...crates}
          ..remove(c)
          ..add(ahead);
        final nk = _key(_area(_reach(room, moved, c)), moved);
        if (distances[nk] == here - 1) return (crate: c, dir: d);
      }
    }
  }
  final path = solveKotak(board, maxStates: 20000);
  return path == null || path.isEmpty ? null : path.first;
}

/// Top-level wrapper so `compute` can run [generateKotak] off the main thread.
KotakLevel generateKotakIsolate((int, int, bool) args) {
  final (level, seed, web) = args;
  return generateKotak(level, Random(seed), budget: kotakBudget(level, web: web));
}

/// Makes a level whose fewest pushes fall in the level's band, or the
/// hardest one found before [budget] runs out.
///
/// Works backwards: start with every crate on its goal, then search with
/// pulls (the reverse of a push). The number of pulls to reach a position is
/// the fewest pushes to solve it, and every position found can be solved.
KotakLevel generateKotak(
  int level,
  Random rng, {
  Duration budget = const Duration(milliseconds: 3000),
  Duration Function()? elapsed,
}) {
  final clock = Stopwatch()..start();
  final time = elapsed ?? () => clock.elapsed;
  final spec = kotakSpec(level);
  KotakLevel? hardest;
  while (true) {
    final found = _tryRoom(spec, rng, timeUp: () => time() >= budget);
    if (found != null) {
      if (found.fewest >= spec.lo && found.fewest <= spec.hi) return found;
      if (hardest == null || found.fewest > hardest.fewest) hardest = found;
    }
    if (hardest != null && time() >= budget) return hardest;
  }
}

KotakRoom _randomRoom(int size, Random rng, Set<int> goals) {
  final width = size + 2;
  final walls = <int>{
    for (var i = 0; i < width; i++) ...[i, (width - 1) * width + i, i * width, i * width + width - 1],
  };
  final inner = size * size ~/ 8;
  var tries = 0;
  while (walls.length < 4 * (width - 1) + inner && tries < inner * 6) {
    tries++;
    final cell = (1 + rng.nextInt(size)) * width + 1 + rng.nextInt(size);
    if (walls.contains(cell)) continue;
    walls.add(cell);
    // Keep every floor square connected.
    final floor = [for (var i = 0; i < width * width; i++) if (!walls.contains(i)) i];
    final room = KotakRoom(width: width, height: width, walls: walls, goals: goals);
    if (_reach(room, const {}, floor.first).where((x) => x).length != floor.length) walls.remove(cell);
  }
  return KotakRoom(width: width, height: width, walls: walls, goals: goals);
}

/// Fewest pushes left from every solvable position of [room] with
/// [crateCount] crates, found by searching backwards from the solved
/// positions with pulls. Breadth-first, so each distance is exact even when
/// the search stops early; [complete] says whether it searched everything,
/// which is what lets a missing position count as unsolvable.
({Map<int, int> distances, bool complete}) kotakDistances(
  KotakRoom room,
  int crateCount, {
  int maxStates = 150000,
  bool Function()? timeUp,
  int minStates = 2000,
}) {
  final goals = room.goals;
  final floor = [for (var i = 0; i < room.cellCount; i++) if (!room.isWall(i)) i];
  final dist = <int, int>{};
  final queue = Queue<int>();

  // Every solved position: crates on the goals, porter in each open area.
  final covered = <int>{...goals};
  for (final cell in floor) {
    if (covered.contains(cell)) continue;
    final reach = _reach(room, goals, cell);
    for (var i = 0; i < reach.length; i++) {
      if (reach[i]) covered.add(i);
    }
    final key = _key(_area(reach), goals);
    dist[key] = 0;
    queue.add(key);
  }

  var visited = 0;
  while (queue.isNotEmpty && dist.length < maxStates) {
    if (timeUp != null && ++visited % 256 == 0 && dist.length >= minStates && timeUp()) break;
    final key = queue.removeFirst();
    final d0 = dist[key]!;
    final (area, list) = _unkey(key, crateCount);
    final crates = list.toSet();
    final reach = _reach(room, crates, area);
    for (final c in list) {
      for (final d in Dir.values) {
        final q = room.neighbour(c, d);
        if (q == null || !reach[q]) continue;
        final q2 = room.neighbour(q, d);
        if (q2 == null || room.isWall(q2) || crates.contains(q2)) continue;
        final moved = {...crates}
          ..remove(c)
          ..add(q);
        final nk = _key(_area(_reach(room, moved, q2)), moved);
        if (dist.containsKey(nk)) continue;
        dist[nk] = d0 + 1;
        queue.add(nk);
      }
    }
  }
  return (distances: dist, complete: queue.isEmpty);
}

typedef Trickiness = ({int traps, int switches, int wrongWay});

/// How tricky [board]'s current position is, following one shortest solution
/// through [distances]:
/// - traps: pushes on the way that lead to a position that can never be
///   solved (only counted when [complete], so "never" is certain);
/// - switches: how often the solution changes which crate it pushes (it
///   keeps pushing the same crate whenever that is just as short);
/// - wrongWay: pushes that move a crate farther from its nearest goal.
Trickiness trickiness(KotakBoard board, Map<int, int> distances, {required bool complete}) {
  final room = board.room;
  var crates = board.crates.toSet();
  var key = positionKey(board);
  var d = distances[key];
  if (d == null) return (traps: 0, switches: 0, wrongWay: 0);

  int toGoal(int cell) {
    final w = room.width;
    var best = 1 << 30;
    for (final g in room.goals) {
      best = min(best, (g ~/ w - cell ~/ w).abs() + (g % w - cell % w).abs());
    }
    return best;
  }

  var traps = 0, switches = 0, wrongWay = 0;
  int? lastCrate;
  var player = _unkey(key, crates.length).$1;
  while (d! > 0) {
    final reach = _reach(room, crates, player);
    ({int crate, int ahead, int key})? pick;
    for (final c in crates) {
      for (final dir in Dir.values) {
        final behind = room.neighbour(c, dir.opposite);
        final ahead = room.neighbour(c, dir);
        if (behind == null || !reach[behind]) continue;
        if (ahead == null || room.isWall(ahead) || crates.contains(ahead)) continue;
        final moved = {...crates}
          ..remove(c)
          ..add(ahead);
        final nk = _key(_area(_reach(room, moved, c)), moved);
        final nd = distances[nk];
        if (nd == null) {
          if (complete) traps++;
          continue;
        }
        if (nd != d - 1) continue;
        if (pick == null || (c == lastCrate && pick.crate != lastCrate)) {
          pick = (crate: c, ahead: ahead, key: nk);
        }
      }
    }
    if (pick == null) break;
    if (lastCrate != null && pick.crate != lastCrate) switches++;
    if (toGoal(pick.ahead) > toGoal(pick.crate)) wrongWay++;
    crates = {...crates}
      ..remove(pick.crate)
      ..add(pick.ahead);
    player = pick.crate;
    lastCrate = pick.ahead;
    key = pick.key;
    d = d - 1;
  }
  return (traps: traps, switches: switches, wrongWay: wrongWay);
}

/// One number for how tricky a level is.
int trickScore(Trickiness t) => t.traps + 2 * t.switches + 3 * t.wrongWay;

/// Searches one random room. Stops early once [timeUp] says so, but only
/// after [minStates] positions, so every room still yields a real level.
KotakLevel? _tryRoom(
  ({int size, int crates, int lo, int hi}) spec,
  Random rng, {
  required bool Function() timeUp,
  int maxStates = 150000,
  int minStates = 2000,
}) {
  final goals = <int>{};
  final room = _randomRoom(spec.size, rng, goals);
  final floor = [for (var i = 0; i < room.cellCount; i++) if (!room.isWall(i)) i]..shuffle(rng);
  if (floor.length < spec.crates + 3) return null;
  goals.addAll(floor.take(spec.crates));
  final n = spec.crates;
  final dist = kotakDistances(room, n, maxStates: maxStates, timeUp: timeUp, minStates: minStates).distances;

  final inBand = [for (final e in dist.entries) if (e.value >= spec.lo && e.value <= spec.hi) e.key];
  final int key;
  if (inBand.isNotEmpty) {
    key = inBand[rng.nextInt(inBand.length)];
  } else {
    final far = dist.entries.reduce((a, b) => b.value > a.value ? b : a);
    if (far.value == 0) return null;
    key = far.key;
  }
  final (area, crates) = _unkey(key, n);
  final fewest = dist[key]!;
  // Keep only what hints can use, so the table is small to hand back.
  dist.removeWhere((_, v) => v > fewest + 4);
  return KotakLevel(KotakBoard(room, crates.toSet(), area), fewest, dist);
}
