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

  List<int> get robots => List.unmodifiable(_robots);
  int get moves => _history.length;
  bool get solved => _robots[0] == grid.goal;

  /// Slides [robot] in direction [d]. False (and nothing changes) when it
  /// can't move.
  bool move(int robot, Dir d) {
    final end = slideEnd(grid, _robots, robot, d);
    if (end == _robots[robot]) return false;
    _history.add([..._robots]);
    _robots = [..._robots]..[robot] = end;
    return true;
  }

  bool undo() {
    if (_history.isEmpty) return false;
    _robots = _history.removeLast();
    return true;
  }

  void restart() {
    _history.clear();
    _robots = [..._start];
  }
}

/// One shortest solution from [robots], as moves; empty when already solved,
/// null when there is none within [maxDepth] moves or [maxStates] positions.
/// Ties prefer moving the same robot again, so robot switches aren't
/// inflated.
List<PantulMove>? solvePantul(PantulGrid grid, List<int> robots, {int maxStates = 300000, int maxDepth = 14}) {
  if (robots[0] == grid.goal) return const [];
  final startKey = pantulKey(robots);
  final parent = <int, (int, PantulMove)?>{startKey: null};
  var frontier = <(List<int>, int, int)>[(robots, startKey, 0)];
  for (var depth = 1; depth <= maxDepth && frontier.isNotEmpty; depth++) {
    final next = <(List<int>, int, int)>[];
    for (final (state, key, last) in frontier) {
      for (var i = 0; i < state.length; i++) {
        final robot = (last + i) % state.length;
        for (final d in Dir.values) {
          final end = slideEnd(grid, state, robot, d);
          if (end == state[robot]) continue;
          final moved = [...state]..[robot] = end;
          final k = pantulKey(moved);
          if (parent.containsKey(k)) continue;
          parent[k] = (key, (robot: robot, dir: d));
          if (robot == 0 && end == grid.goal) return _path(parent, k);
          if (parent.length >= maxStates) return null;
          next.add((moved, k, robot));
        }
      }
    }
    frontier = next;
  }
  return null;
}

List<PantulMove> _path(Map<int, (int, PantulMove)?> parent, int key) {
  final path = <PantulMove>[];
  for (var step = parent[key]; step != null; step = parent[step.$1]) {
    path.add(step.$2);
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
Trickiness pantulTrickiness(PantulGrid grid, List<int> robots, List<PantulMove> solution) {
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
    final rest = solvePantul(grid, [...robots]..[0] = end, maxDepth: solution.length);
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
  const PantulLevel(this.grid, this.robots, this.fewest, [this.tricky = 0]);

  final PantulGrid grid;
  final List<int> robots;

  /// The fewest moves that solve it.
  final int fewest;

  /// How tricky it is (see [pantulTrickScore]).
  final int tricky;

  /// A fresh board at the start position.
  PantulBoard board() => PantulBoard(grid, robots);
}

PantulLevel generatePantulIsolate((int, int, bool) args) {
  final (level, seed, web) = args;
  return generatePantul(level, Random(seed), budget: pantulBudget(level, web: web), maxStates: web ? 20000 : 120000);
}

/// Makes a level: random boards, solved exactly, scored for trickiness. Stops
/// as soon as one reaches the level's target score; otherwise returns the
/// best found in [budget]. If nothing in the band (with a helper needed, when
/// the level asks for it) was found by then, keeps looking a while longer,
/// then settles for any solvable board. [maxStates] caps each solve, so a
/// single board never takes long (the web keeps it small).
PantulLevel generatePantul(int level, Random rng, {required Duration budget, int maxStates = 120000}) {
  final spec = pantulSpec(level);
  final clock = Stopwatch()..start();
  PantulLevel? best;
  var bestValid = false;
  bool timeUp() {
    if (best == null) return false;
    final elapsed = clock.elapsed;
    return (elapsed >= budget && bestValid) || elapsed >= budget * 4;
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
      final helperNeeded = !targetAloneCanWin(grid, robots);
      final path = solvePantul(grid, robots, maxDepth: spec.maxMoves, maxStates: maxStates);
      if (path == null || path.isEmpty) continue;
      final valid = path.length >= spec.minMoves && (!spec.needHelper || helperNeeded);
      if (bestValid && !valid) continue;
      final tricky = valid ? pantulTrickScore(pantulTrickiness(grid, robots, path)) : 0;
      final candidate = PantulLevel(grid, robots, path.length, tricky);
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
