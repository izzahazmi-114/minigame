import 'dart:collection';
import 'dart:math';

import '../tolak_kotak/kotak_logic.dart' show Dir;

export '../tolak_kotak/kotak_logic.dart' show Dir;

/// The rules of Robot Pantul, with no drawing code. Robots slide until
/// something stops them; the target robot (index 0) must stop on the goal.
/// Cells are numbered `row * size + col` on a square board.
class PantulGrid {
  PantulGrid({required this.size, required this.blocks, required Map<int, Set<Dir>> walls, required this.goal})
    : _walls = {for (final e in walls.entries) e.key: Set.unmodifiable(e.value)};

  final int size;
  final Set<int> blocks;
  final int goal;
  final Map<int, Set<Dir>> _walls;

  /// The edge walls around [cell].
  Set<Dir> wallsAt(int cell) => _walls[cell] ?? const {};

  /// The cell next to [cell] in direction [d], or null off the board.
  int? neighbour(int cell, Dir d) {
    final r = cell ~/ size + d.dr, c = cell % size + d.dc;
    if (r < 0 || c < 0 || r >= size || c >= size) return null;
    return r * size + c;
  }

  /// True when an edge wall or the board edge is on side [d] of [cell].
  bool blocked(int cell, Dir d) => wallsAt(cell).contains(d) || neighbour(cell, d) == null;
}

typedef PantulMove = ({int robot, Dir dir});

/// Where [robot] stops when it slides in direction [d]. Equals its start
/// cell when it can't move.
int slideEnd(PantulGrid grid, List<int> robots, int robot, Dir d) {
  var at = robots[robot];
  while (true) {
    if (grid.blocked(at, d)) return at;
    final next = grid.neighbour(at, d)!;
    if (grid.blocks.contains(next) || robots.contains(next)) return at;
    at = next;
  }
}

/// A position's key: robot cells in base 64 (boards are at most 8×8).
/// Arithmetic only, so it stays exact on the web.
int pantulKey(List<int> robots) {
  var key = 0, mul = 1;
  for (final r in robots) {
    key += r * mul;
    mul *= 64;
  }
  return key;
}

/// Fewest moves = 3 stars, up to 2 extra = 2, more = 1. A hint caps it at 1.
int pantulStars(int moves, int fewest, {required bool hintUsed}) {
  if (hintUsed) return 1;
  if (moves <= fewest) return 3;
  if (moves <= fewest + 2) return 2;
  return 1;
}

class PantulBoard {
  PantulBoard(this.grid, List<int> robots) : _start = List.unmodifiable(robots), _robots = [...robots];

  /// Reads a board drawn as text: `.` floor, `#` block, `*` goal, `0` the
  /// target robot, `1`–`3` helpers, `@` the target robot on the goal. Each
  /// `(cell, dir)` in [walls] is an edge wall, added on both sides.
  factory PantulBoard.parse(List<String> rows, {Set<(int, Dir)> walls = const {}}) {
    final size = rows.length;
    final blocks = <int>{};
    final robots = <int, int>{};
    var goal = -1;
    for (var r = 0; r < size; r++) {
      if (rows[r].length != size) throw ArgumentError('Board must be square');
      for (var c = 0; c < size; c++) {
        final cell = r * size + c, ch = rows[r][c];
        switch (ch) {
          case '#':
            blocks.add(cell);
          case '*':
            goal = cell;
          case '@':
            goal = cell;
            robots[0] = cell;
          case '.':
            break;
          default:
            robots[int.parse(ch)] = cell;
        }
      }
    }
    final wallMap = <int, Set<Dir>>{};
    for (final (cell, d) in walls) {
      wallMap.putIfAbsent(cell, () => {}).add(d);
      final r = cell ~/ size + d.dr, c = cell % size + d.dc;
      if (r >= 0 && c >= 0 && r < size && c < size) {
        wallMap.putIfAbsent(r * size + c, () => {}).add(d.opposite);
      }
    }
    final grid = PantulGrid(size: size, blocks: blocks, walls: wallMap, goal: goal);
    return PantulBoard(grid, [for (var i = 0; i < robots.length; i++) robots[i]!]);
  }

  final PantulGrid grid;
  final List<int> _start;
  List<int> _robots;
  final List<List<int>> _history = [];
  final List<PantulMove> _log = [];

  /// The moves made since the start, oldest first.
  List<PantulMove> get history => List.unmodifiable(_log);

  List<int> get robots => List.unmodifiable(_robots);
  int get moves => _history.length;
  bool get solved => _robots[0] == grid.goal;

  /// Slides [robot] in direction [d]. False (and nothing changes) when it
  /// can't move.
  bool move(int robot, Dir d) {
    final end = slideEnd(grid, _robots, robot, d);
    if (end == _robots[robot]) return false;
    _history.add([..._robots]);
    _log.add((robot: robot, dir: d));
    _robots = [..._robots]..[robot] = end;
    return true;
  }

  bool undo() {
    if (_history.isEmpty) return false;
    _robots = _history.removeLast();
    _log.removeLast();
    return true;
  }

  void restart() {
    _history.clear();
    _log.clear();
    _robots = [..._start];
  }
}

/// One shortest solution from [robots], as moves; empty when already solved,
/// null when there is none within [maxDepth] moves or [maxStates] positions.
/// Ties prefer moving the same robot again, so robot switches aren't
/// inflated.
List<PantulMove>? solvePantul(PantulGrid grid, List<int> robots, {int maxStates = 300000, int maxDepth = 14}) {
  if (robots[0] == grid.goal) return const [];
  final n = robots.length, size = grid.size;
  final stops = _stopTable(grid);
  // Parent links packed into one int: parentKey * 16 + robot * 4 + dir.
  // Arithmetic only (no bit shifts), so it stays exact on the web.
  final startKey = pantulKey(robots);
  final parent = HashMap<int, int>()..[startKey] = -1;
  final state = List<int>.filled(n, 0);
  var frontier = <int>[startKey];
  var lastOf = <int>[0];
  for (var depth = 1; depth <= maxDepth && frontier.isNotEmpty; depth++) {
    final next = <int>[], nextLast = <int>[];
    for (var f = 0; f < frontier.length; f++) {
      final key = frontier[f], last = lastOf[f];
      var rest = key;
      for (var i = 0; i < n; i++) {
        state[i] = rest % 64;
        rest ~/= 64;
      }
      for (var i = 0; i < n; i++) {
        final robot = (last + i) % n;
        final from = state[robot];
        var weight = 1;
        for (var w = 0; w < robot; w++) {
          weight *= 64;
        }
        for (var di = 0; di < 4; di++) {
          final end = _slide(stops, size, state, robot, from, di);
          if (end == from) continue;
          final k = key + (end - from) * weight;
          if (parent.containsKey(k)) continue;
          parent[k] = key * 16 + robot * 4 + di;
          if (robot == 0 && end == grid.goal) return _path(parent, k);
          if (parent.length >= maxStates) return null;
          next.add(k);
          nextLast.add(robot);
        }
      }
    }
    frontier = next;
    lastOf = nextLast;
  }
  return null;
}

/// For each cell and direction (index `cell * 4 + dir`), where a robot
/// sliding from there stops if no other robot is in the way.
List<int> _stopTable(PantulGrid grid) {
  final cells = grid.size * grid.size;
  final table = List<int>.filled(cells * 4, 0);
  for (var c = 0; c < cells; c++) {
    for (var di = 0; di < 4; di++) {
      final d = Dir.values[di];
      var at = c;
      while (!grid.blocked(at, d)) {
        final next = grid.neighbour(at, d)!;
        if (grid.blocks.contains(next)) break;
        at = next;
      }
      table[c * 4 + di] = at;
    }
  }
  return table;
}

/// Where [robot] at [from] stops sliding in direction [di], given the stop
/// table and the other robots in [state].
int _slide(List<int> stops, int size, List<int> state, int robot, int from, int di) {
  var end = stops[from * 4 + di];
  if (end == from) return from;
  final d = Dir.values[di];
  final step = d.dr * size + d.dc;
  final fr = from ~/ size, fc = from % size;
  for (var o = 0; o < state.length; o++) {
    if (o == robot) continue;
    final x = state[o];
    // Is robot o on the path, between from (exclusive) and end (inclusive)?
    final onLine = d.dr == 0 ? x ~/ size == fr : x % size == fc;
    if (!onLine) continue;
    final along = (x - from) * step, reach = (end - from) * step;
    if (along > 0 && along <= reach) end = x - step;
  }
  return end;
}

List<PantulMove> _path(Map<int, int> parent, int key) {
  final path = <PantulMove>[];
  for (var link = parent[key]!; link >= 0; link = parent[link ~/ 16]!) {
    final code = link % 16;
    path.add((robot: code ~/ 4, dir: Dir.values[code % 4]));
  }
  return path.reversed.toList();
}

/// Whether the target robot can reach the goal with every helper left where
/// it is, at any number of moves.
bool targetAloneCanWin(PantulGrid grid, List<int> robots) {
  final seen = {robots[0]};
  final queue = [robots[0]];
  final state = [...robots];
  while (queue.isNotEmpty) {
    final at = queue.removeLast();
    if (at == grid.goal) return true;
    state[0] = at;
    for (final d in Dir.values) {
      final end = slideEnd(grid, state, 0, d);
      if (seen.add(end)) queue.add(end);
    }
  }
  return false;
}

typedef Trickiness = ({int helperMoves, int switches, int nearMisses});

/// How tricky a level is, following [solution] (a shortest one).
///
/// Near misses: single moves of the target from the start that end in the
/// goal's row or column (not on it) but are not the start of a shortest
/// solution. They look close and aren't.
Trickiness pantulTrickiness(PantulGrid grid, List<int> robots, List<PantulMove> solution, {int maxStates = 300000}) {
  var helperMoves = 0, switches = 0, nearMisses = 0;
  for (var i = 0; i < solution.length; i++) {
    if (solution[i].robot != 0) helperMoves++;
    if (i > 0 && solution[i].robot != solution[i - 1].robot) switches++;
  }
  final goalRow = grid.goal ~/ grid.size, goalCol = grid.goal % grid.size;
  for (final d in Dir.values) {
    final end = slideEnd(grid, robots, 0, d);
    if (end == robots[0] || end == grid.goal) continue;
    if (end ~/ grid.size != goalRow && end % grid.size != goalCol) continue;
    final rest = solvePantul(grid, [...robots]..[0] = end, maxDepth: solution.length, maxStates: maxStates);
    if (rest == null || rest.length >= solution.length) nearMisses++;
  }
  return (helperMoves: helperMoves, switches: switches, nearMisses: nearMisses);
}

/// One number for how tricky a level is.
int pantulTrickScore(Trickiness t) => 4 * t.helperMoves + 2 * t.switches + t.nearMisses;

/// Per level: board size, robots, blocks, edge walls, the fewest-moves band,
/// the tricky score to aim for, and whether a helper must be needed.
({int size, int robots, int blocks, int walls, int minMoves, int maxMoves, int target, bool needHelper}) pantulSpec(
  int level,
) {
  final (int size, int robots, int minMoves, int maxMoves, int target, bool needHelper) = switch (level) {
    <= 3 => (6, 2, 2, 4, 0, false),
    <= 8 => (7, 3, 4, 6, 8 + 2 * (level - 4), true),
    <= 15 => (8, 3, 5, 8, 14 + 2 * (level - 9), true),
    _ => (8, 4, 6, 10, min(26 + 2 * (level - 16), 40), true),
  };
  return (
    size: size,
    robots: robots,
    blocks: size ~/ 3,
    walls: size * size ~/ 5,
    minMoves: minMoves,
    maxMoves: maxMoves,
    target: target,
    needHelper: needHelper,
  );
}

/// How long the level maker may search. On phones it runs in the background
/// while the player is busy with the level before; on the web it shares the
/// screen's thread, so it stays short.
Duration pantulBudget(int level, {required bool web}) {
  if (web) return const Duration(milliseconds: 300);
  return Duration(milliseconds: level >= 16 ? 4000 : 2000);
}

class PantulLevel {
  const PantulLevel(this.grid, this.robots, this.fewest, [this.tricky = 0, this.solution = const []]);

  final PantulGrid grid;
  final List<int> robots;

  /// The fewest moves that solve it.
  final int fewest;

  /// How tricky it is (see [pantulTrickScore]).
  final int tricky;

  /// One shortest solution from the start (empty when not kept).
  final List<PantulMove> solution;

  /// A fresh board at the start position.
  PantulBoard board() => PantulBoard(grid, robots);
}

PantulLevel generatePantulIsolate((int, int, bool) args) {
  final (level, seed, web) = args;
  return generatePantul(level, Random(seed), budget: pantulBudget(level, web: web), maxStates: web ? 20000 : 120000);
}

/// Makes a level: random boards, solved exactly, scored for trickiness. Stops
/// as soon as one reaches the level's target score; otherwise returns the
/// best found in [budget]. If nothing in the band was found by then, keeps
/// looking a while longer, then settles for any solvable board. From level 4
/// a board the target can win alone is never used. [elapsed] replaces the
/// clock in tests. [maxStates] caps each solve, so a
/// single board never takes long (the web keeps it small).
PantulLevel generatePantul(int level, Random rng, {
  required Duration budget,
  int maxStates = 120000,
  Duration Function()? elapsed,
}) {
  final spec = pantulSpec(level);
  final clock = Stopwatch()..start();
  final now = elapsed ?? () => clock.elapsed;
  PantulLevel? best;
  var bestValid = false;
  bool timeUp() {
    if (best == null) return false;
    final spent = now();
    return (spent >= budget && bestValid) || spent >= budget * 4;
  }

  while (true) {
    if (timeUp()) return best!;
    final grid = _randomGrid(spec.size, spec.blocks, spec.walls, rng);
    final floor = [
      for (var c = 0; c < spec.size * spec.size; c++)
        if (!grid.blocks.contains(c) && c != grid.goal) c,
    ];
    // Several robot placements per board: making boards is cheap, but this
    // keeps good wall layouts around a little longer.
    for (var tries = 0; tries < 6 && !timeUp(); tries++) {
      floor.shuffle(rng);
      final robots = floor.sublist(0, spec.robots);
      // The helper rule is never relaxed, not even for a fallback.
      if (spec.needHelper && targetAloneCanWin(grid, robots)) continue;
      final path = solvePantul(grid, robots, maxDepth: spec.maxMoves, maxStates: maxStates);
      if (path == null || path.isEmpty) continue;
      final valid = path.length >= spec.minMoves;
      if (bestValid && !valid) continue;
      if (valid && bestValid && timeUp()) break;
      final tricky = valid ? pantulTrickScore(pantulTrickiness(grid, robots, path, maxStates: maxStates)) : 0;
      final candidate = PantulLevel(grid, robots, path.length, tricky, path);
      if (best == null || (valid && !bestValid) || _better(candidate, best, valid)) {
        best = candidate;
        bestValid = valid;
        if (valid && tricky >= spec.target) return best;
      }
    }
  }
}

/// Among valid levels, the trickier wins; among fallbacks, the longer.
bool _better(PantulLevel a, PantulLevel b, bool valid) =>
    valid ? (a.tricky != b.tricky ? a.tricky > b.tricky : a.fewest > b.fewest) : a.fewest > b.fewest;

PantulGrid _randomGrid(int size, int blockCount, int wallCount, Random rng) {
  final cells = size * size;
  final blocks = <int>{};
  while (blocks.length < blockCount) {
    blocks.add(rng.nextInt(cells));
  }
  int goal;
  do {
    goal = rng.nextInt(cells);
  } while (blocks.contains(goal));
  final walls = <int, Set<Dir>>{};
  var grid = PantulGrid(size: size, blocks: blocks, walls: walls, goal: goal);
  int sides(int cell) => Dir.values.where((d) => grid.blocked(cell, d)).length;
  for (var placed = 0, tries = 0; placed < wallCount && tries < wallCount * 10; tries++) {
    final cell = rng.nextInt(cells);
    final d = Dir.values[rng.nextInt(4)];
    final other = grid.neighbour(cell, d);
    if (other == null || walls[cell]?.contains(d) == true) continue;
    // Never shut a cell in on all four sides.
    if (sides(cell) >= 3 || sides(other) >= 3) continue;
    walls.putIfAbsent(cell, () => {}).add(d);
    walls.putIfAbsent(other, () => {}).add(d.opposite);
    grid = PantulGrid(size: size, blocks: blocks, walls: walls, goal: goal);
    placed++;
  }
  return grid;
}
