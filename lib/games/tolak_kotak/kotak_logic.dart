import 'dart:collection';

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
