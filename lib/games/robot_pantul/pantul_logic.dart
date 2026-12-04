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
