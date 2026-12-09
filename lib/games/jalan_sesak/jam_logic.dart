import 'dart:collection';
import 'dart:math';

/// The rules of Jalan Sesak, with no drawing code. A 6×6 car park full of
/// cars and lorries. Each one slides only along its own direction. Slide them
/// aside until your car (always `vehicles[0]`) reaches the exit on the right
/// wall of row [JamBoard.exitRow].
class Vehicle {
  const Vehicle({required this.row, required this.col, required this.length, required this.horizontal});

  final int row;
  final int col;
  final int length;
  final bool horizontal;

  /// The coordinate that changes when this vehicle slides.
  int get pos => horizontal ? col : row;

  Vehicle movedBy(int delta) => horizontal
      ? Vehicle(row: row, col: col + delta, length: length, horizontal: true)
      : Vehicle(row: row + delta, col: col, length: length, horizontal: false);

  Vehicle at(int newPos) => movedBy(newPos - pos);

  bool covers(int r, int c) => horizontal
      ? r == row && c >= col && c < col + length
      : c == col && r >= row && r < row + length;

  @override
  bool operator ==(Object other) =>
      other is Vehicle && other.row == row && other.col == col && other.length == length && other.horizontal == horizontal;

  @override
  int get hashCode => Object.hash(row, col, length, horizontal);

  @override
  String toString() => 'Vehicle($row,$col,len $length,${horizontal ? 'h' : 'v'})';
}

typedef JamMove = ({int vehicle, int delta});

class JamBoard {
  JamBoard(List<Vehicle> vehicles) : _vehicles = [...vehicles], _start = List.unmodifiable(vehicles);

  static const int size = 6;
  static const int exitRow = 2;

  final List<Vehicle> _vehicles;
  final List<Vehicle> _start;
  final List<List<Vehicle>> _history = [];

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Real moves made since the level started (undo takes one back).
  int get moves => _history.length;

  bool get isSolved => _vehicles.first.col == size - 2;

  bool get canUndo => _history.isNotEmpty;

  /// How far vehicle [i] can slide back (negative) and forward (positive).
  (int, int) slideRange(int i) => _slideRange(_vehicles, i);

  bool move(int i, int delta) {
    final (lo, hi) = slideRange(i);
    if (delta == 0 || delta < lo || delta > hi) return false;
    _history.add([..._vehicles]);
    _vehicles[i] = _vehicles[i].movedBy(delta);
    return true;
  }

  void undo() {
    if (_history.isEmpty) return;
    final previous = _history.removeLast();
    _vehicles
      ..clear()
      ..addAll(previous);
  }

  void restart() {
    _history.clear();
    _vehicles
      ..clear()
      ..addAll(_start);
  }

  int? vehicleAt(int row, int col) {
    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].covers(row, col)) return i;
    }
    return null;
  }

  /// A fresh board starting from this board's current position.
  JamBoard copy() => JamBoard(_vehicles);
}

(int, int) _slideRange(List<Vehicle> vs, int i) {
  final v = vs[i];
  bool free(int r, int c) {
    if (r < 0 || c < 0 || r >= JamBoard.size || c >= JamBoard.size) return false;
    for (var j = 0; j < vs.length; j++) {
      if (j != i && vs[j].covers(r, c)) return false;
    }
    return true;
  }

  var lo = 0;
  while (v.horizontal ? free(v.row, v.col + lo - 1) : free(v.row + lo - 1, v.col)) {
    lo--;
  }
  var hi = 0;
  while (v.horizontal ? free(v.row, v.col + v.length + hi) : free(v.row + v.length + hi, v.col)) {
    hi++;
  }
  return (lo, hi);
}

/// Packs every vehicle's sliding coordinate into one number, base 6.
/// Arithmetic only, so it stays exact on the web (up to 20 vehicles).
int stateKey(List<Vehicle> vs) {
  var key = 0;
  for (final v in vs) {
    key = key * JamBoard.size + v.pos;
  }
  return key;
}

/// Every position one move away from [vs], with the move that gets there.
Iterable<(JamMove, List<Vehicle>)> neighbours(List<Vehicle> vs) sync* {
  for (var i = 0; i < vs.length; i++) {
    final (lo, hi) = _slideRange(vs, i);
    for (var d = lo; d <= hi; d++) {
      if (d == 0) continue;
      final next = [...vs];
      next[i] = vs[i].movedBy(d);
      yield ((vehicle: i, delta: d), next);
    }
  }
}

bool isSolvedState(List<Vehicle> vs) => vs.first.col == JamBoard.size - 2;

/// Shortest list of moves that solves [board] from where it is now.
/// Empty when already solved; null when it can't be solved or the search
/// visits more than [maxStates] positions.
List<JamMove>? solve(JamBoard board, {int maxStates = 200000}) {
  final startVs = board.vehicles;
  if (isSolvedState(startVs)) return [];
  final startKey = stateKey(startVs);
  final parent = <int, (int, JamMove)>{startKey: (startKey, (vehicle: -1, delta: 0))};
  final queue = Queue<List<Vehicle>>()..add(startVs);
  while (queue.isNotEmpty) {
    final vs = queue.removeFirst();
    final key = stateKey(vs);
    for (final (move, next) in neighbours(vs)) {
      final nk = stateKey(next);
      if (parent.containsKey(nk)) continue;
      if (parent.length >= maxStates) return null;
      parent[nk] = (key, move);
      if (isSolvedState(next)) {
        final path = <JamMove>[];
        var k = nk;
        while (k != startKey) {
          final (prev, m) = parent[k]!;
          path.add(m);
          k = prev;
        }
        return path.reversed.toList();
      }
      queue.add(next);
    }
  }
  return null;
}

/// Fewest moves = 3 stars, up to 3 extra = 2, more = 1. A hint caps it at 1.
int starsFor(int moves, int fewest, {required bool hintUsed}) {
  if (hintUsed) return 1;
  if (moves <= fewest) return 3;
  if (moves <= fewest + 3) return 2;
  return 1;
}

/// The fewest-moves range a level of this number should need.
(int, int) targetBand(int level) {
  if (level <= 3) return (3, 6);
  if (level <= 8) return (7, 11);
  if (level <= 15) return (12, 17);
  return (18, 60);
}

class JamLevel {
  const JamLevel(this.board, this.fewest);

  final JamBoard board;

  /// The fewest moves that solve [board].
  final int fewest;
}

/// Makes a level whose fewest moves fall in [targetBand], or the hardest one
/// found before [budget] runs out.
///
/// Instead of solving random starts, it explores every position reachable
/// from a layout. Moves can be undone, so each position's distance to the
/// nearest solved one is its fewest-moves count, and any position in the band
/// is a good level. Random layouts are rarely deep, so it climbs: keep the
/// hardest layout so far, tweak it (take out or add vehicles), and keep the
/// tweak when it is at least as hard. Start afresh when it stops improving.
///
/// [maxStates] caps one search. The budget is also checked inside each
/// search once a level has been found, so the maker stops close to its
/// budget instead of finishing a search that may take seconds.
JamLevel generateLevel(
  int level,
  Random rng, {
  Duration budget = const Duration(milliseconds: 1500),
  int maxStates = 100000,
}) {
  final clock = Stopwatch()..start();
  final (lo, hi) = targetBand(level);
  final count = min(6 + level ~/ 3, 13);
  JamLevel? hardest;
  List<Vehicle>? current;
  var currentDist = 0;
  var stale = 0;
  while (true) {
    final List<Vehicle> layout;
    if (current == null || stale > 40) {
      layout = _fill([_randomCar(rng)], count, rng);
      stale = 0;
      currentDist = 0;
    } else {
      final tweaked = [...current];
      final removals = rng.nextInt(3);
      for (var r = 0; r < removals && tweaked.length > 1; r++) {
        tweaked.removeAt(1 + rng.nextInt(tweaked.length - 1));
      }
      layout = _fill(tweaked, min(13, tweaked.length + 1 + rng.nextInt(2)), rng);
    }
    final found = _pickFromComponent(
      layout,
      lo,
      hi,
      rng,
      maxStates: maxStates,
      // Until something is found, finish each search: there must be a level.
      outOfTime: hardest == null ? null : () => clock.elapsed >= budget,
    );
    if (found != null) {
      final (vs, dist) = found;
      final candidate = JamLevel(JamBoard(vs), dist);
      if (dist >= lo && dist <= hi) return candidate;
      if (hardest == null || dist > hardest.fewest) hardest = candidate;
      if (dist >= currentDist) {
        stale = dist > currentDist ? 0 : stale + 1;
        current = vs;
        currentDist = dist;
      } else {
        stale++;
      }
    } else {
      stale++;
    }
    if (hardest != null && clock.elapsed >= budget) return hardest;
  }
}

/// How long the level maker may search. On phones it runs in the
/// background while the player is busy with the level before, so it can take
/// its time. On the web it shares the screen's thread, so it stays short
/// (see also [webMaxStates]).
Duration levelBudget(int level, {required bool web}) {
  if (web) return const Duration(milliseconds: 300);
  return Duration(milliseconds: level >= 16 ? 6000 : 3000);
}

/// The most positions one search may visit on the web. A search can't stop
/// before it has found a first level, and on the web it blocks the screen,
/// so it is kept small there.
const int webMaxStates = 20000;

/// Top-level wrapper so `compute` can run [generateLevel] off the main thread.
JamLevel generateLevelIsolate((int, int, bool) args) {
  final (level, seed, web) = args;
  return generateLevel(
    level,
    Random(seed),
    budget: levelBudget(level, web: web),
    maxStates: web ? webMaxStates : 100000,
  );
}

Vehicle _randomCar(Random rng) =>
    Vehicle(row: JamBoard.exitRow, col: rng.nextInt(JamBoard.size - 2), length: 2, horizontal: true);

/// Adds random vehicles to [start] until it has [count] or no more fit.
List<Vehicle> _fill(List<Vehicle> start, int count, Random rng) {
  const n = JamBoard.size;
  final vs = [...start];
  bool fits(Vehicle v) {
    for (var k = 0; k < v.length; k++) {
      final r = v.horizontal ? v.row : v.row + k;
      final c = v.horizontal ? v.col + k : v.col;
      if (r >= n || c >= n) return false;
      if (vs.any((o) => o.covers(r, c))) return false;
    }
    // A sideways vehicle in front of your car on the exit row can never move
    // out of the way.
    if (v.horizontal && v.row == JamBoard.exitRow) return false;
    return true;
  }

  var tries = 0;
  while (vs.length < count && tries < 200) {
    tries++;
    final length = rng.nextInt(4) == 0 ? 3 : 2;
    final horizontal = rng.nextBool();
    final v = Vehicle(
      row: rng.nextInt(horizontal ? n : n - length + 1),
      col: rng.nextInt(horizontal ? n - length + 1 : n),
      length: length,
      horizontal: horizontal,
    );
    if (fits(v)) vs.add(v);
  }
  return vs;
}

/// Explores every position reachable from [layout]. Returns a random
/// position whose distance to a solved one is in [lo]..[hi], or else the
/// farthest one. Null when no solved position is reachable, the search grows
/// past [maxStates], or [outOfTime] says to stop (checked every 1024 steps).
(List<Vehicle>, int)? _pickFromComponent(
  List<Vehicle> layout,
  int lo,
  int hi,
  Random rng, {
  int maxStates = 100000,
  bool Function()? outOfTime,
}) {
  var steps = 0;
  bool stop() => outOfTime != null && (++steps & 1023) == 0 && outOfTime();

  List<Vehicle> decode(int key) {
    final pos = List.filled(layout.length, 0);
    for (var i = layout.length - 1; i >= 0; i--) {
      pos[i] = key % JamBoard.size;
      key ~/= JamBoard.size;
    }
    return [for (var i = 0; i < layout.length; i++) layout[i].at(pos[i])];
  }

  // 1. Every reachable position.
  final startKey = stateKey(layout);
  final seen = <int>{startKey};
  final solved = <int>[];
  final queue = Queue<int>()..add(startKey);
  while (queue.isNotEmpty) {
    if (stop()) return null;
    final key = queue.removeFirst();
    final vs = decode(key);
    if (isSolvedState(vs)) solved.add(key);
    for (final (_, next) in neighbours(vs)) {
      final nk = stateKey(next);
      if (seen.add(nk)) {
        if (seen.length > maxStates) return null;
        queue.add(nk);
      }
    }
  }
  if (solved.isEmpty) return null;

  // 2. Distance from the nearest solved position, outward.
  final dist = <int, int>{for (final k in solved) k: 0};
  queue.addAll(solved);
  while (queue.isNotEmpty) {
    if (stop()) return null;
    final key = queue.removeFirst();
    final d = dist[key]!;
    for (final (_, next) in neighbours(decode(key))) {
      final nk = stateKey(next);
      if (!dist.containsKey(nk)) {
        dist[nk] = d + 1;
        queue.add(nk);
      }
    }
  }

  final inBand = [for (final e in dist.entries) if (e.value >= lo && e.value <= hi) e.key];
  if (inBand.isNotEmpty) {
    final key = inBand[rng.nextInt(inBand.length)];
    return (decode(key), dist[key]!);
  }
  final far = dist.entries.reduce((a, b) => b.value > a.value ? b : a);
  if (far.value == 0) return null;
  return (decode(far.key), far.value);
}
