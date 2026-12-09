import 'dart:collection';
import 'dart:math';

/// One Water Jugs puzzle: jug sizes, what they hold at the start, whether
/// there is a tap (for Fill and Empty), and the litres to measure.
class JugLevel {
  const JugLevel(this.capacities, this.start, this.target, {this.tap = true});

  final List<int> capacities;
  final List<int> start;
  final int target;
  final bool tap;
}

/// One move: fill or empty jug [from], or pour [from] into [to].
class JugMove {
  const JugMove.fill(this.from) : kind = JugMoveKind.fill, to = null;
  const JugMove.empty(this.from) : kind = JugMoveKind.empty, to = null;
  const JugMove.pour(this.from, int this.to) : kind = JugMoveKind.pour;

  final JugMoveKind kind;
  final int from;
  final int? to;

  @override
  bool operator ==(Object other) => other is JugMove && other.kind == kind && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(kind, from, to);

  @override
  String toString() => switch (kind) {
    JugMoveKind.fill => 'fill $from',
    JugMoveKind.empty => 'empty $from',
    JugMoveKind.pour => 'pour $from→$to',
  };
}

enum JugMoveKind { fill, empty, pour }

/// The 20 levels, fewest moves rising from 2 to 20. Three kinds: two jugs
/// with a tap, three jugs with a tap, three jugs with no tap and the big
/// jug full.
const List<JugLevel> jugLevels = [
  JugLevel([5, 3], [0, 0], 2),
  JugLevel([4, 3], [0, 0], 1),
  JugLevel([4, 3], [0, 0], 2),
  JugLevel([7, 4, 3], [7, 0, 0], 5, tap: false),
  JugLevel([5, 3], [0, 0], 4),
  JugLevel([8, 5, 3], [8, 0, 0], 4, tap: false),
  JugLevel([7, 5, 2], [0, 0, 0], 6),
  JugLevel([7, 3], [0, 0], 5),
  JugLevel([10, 7, 3], [10, 0, 0], 5, tap: false),
  JugLevel([9, 7, 2], [0, 0, 0], 8),
  JugLevel([11, 6, 5], [11, 0, 0], 8, tap: false),
  JugLevel([8, 3], [0, 0], 4),
  JugLevel([12, 7, 5], [12, 0, 0], 6, tap: false),
  JugLevel([10, 3], [0, 0], 5),
  JugLevel([14, 9, 5], [14, 0, 0], 7, tap: false),
  JugLevel([9, 7], [0, 0], 8),
  JugLevel([16, 9, 7], [16, 0, 0], 8, tap: false),
  JugLevel([12, 5], [0, 0], 6),
  JugLevel([14, 5], [0, 0], 7),
  JugLevel([13, 9], [0, 0], 11),
];

/// The jugs of one level being played, with undo.
class JugBoard {
  JugBoard(this.level) : water = List.of(level.start);

  final JugLevel level;
  List<int> water;
  final List<List<int>> _history = [];

  int get moves => _history.length;
  bool get canUndo => _history.isNotEmpty;
  bool get solved => water.contains(level.target);

  /// Litres a pour from [from] into [to] would move.
  int pourAmount(int from, int to) =>
      from == to ? 0 : min(water[from], level.capacities[to] - water[to]);

  /// Plays [m]. Returns false (and changes nothing) if it does nothing.
  bool play(JugMove m) {
    final next = after(level, water, m);
    if (next == null) return false;
    _history.add(water);
    water = next;
    return true;
  }

  void undo() {
    if (_history.isNotEmpty) water = _history.removeLast();
  }

  void restart() {
    _history.clear();
    water = List.of(level.start);
  }

  /// The water after [m], or null if [m] isn't allowed or changes nothing.
  static List<int>? after(JugLevel level, List<int> water, JugMove m) {
    final w = List.of(water);
    final caps = level.capacities;
    switch (m.kind) {
      case JugMoveKind.fill:
        if (!level.tap || w[m.from] == caps[m.from]) return null;
        w[m.from] = caps[m.from];
      case JugMoveKind.empty:
        if (!level.tap || w[m.from] == 0) return null;
        w[m.from] = 0;
      case JugMoveKind.pour:
        final to = m.to!;
        if (to == m.from) return null;
        final amount = min(w[m.from], caps[to] - w[to]);
        if (amount == 0) return null;
        w[m.from] -= amount;
        w[to] += amount;
    }
    return w;
  }

  /// Every move that changes something, for [level].
  static List<JugMove> allMoves(JugLevel level) {
    final n = level.capacities.length;
    return [
      for (var i = 0; i < n; i++) ...[
        if (level.tap) JugMove.fill(i),
        if (level.tap) JugMove.empty(i),
        for (var j = 0; j < n; j++)
          if (i != j) JugMove.pour(i, j),
      ],
    ];
  }

  /// The fewest moves from [water] to the goal, or null if it can't be done.
  static List<JugMove>? solve(JugLevel level, List<int> water) {
    String key(List<int> w) => w.join(',');
    if (water.contains(level.target)) return [];
    final moves = allMoves(level);
    final came = <String, (String, JugMove)>{key(water): ('', const JugMove.fill(-1))};
    final queue = Queue<List<int>>()..add(water);
    while (queue.isNotEmpty) {
      final w = queue.removeFirst();
      for (final m in moves) {
        final next = after(level, w, m);
        if (next == null) continue;
        final k = key(next);
        if (came.containsKey(k)) continue;
        came[k] = (key(w), m);
        if (next.contains(level.target)) {
          final path = <JugMove>[];
          var at = k;
          while (at != key(water)) {
            final (prev, move) = came[at]!;
            path.add(move);
            at = prev;
          }
          return path.reversed.toList();
        }
        queue.add(next);
      }
    }
    return null;
  }

  /// The next move of a shortest answer from here, or null if none.
  JugMove? hint() {
    final path = solve(level, water);
    return path == null || path.isEmpty ? null : path.first;
  }
}

/// Stars for solving in [moves] when [fewest] was possible.
int jugStars(int moves, int fewest, {required bool hintUsed}) {
  if (hintUsed) return 1;
  if (moves <= fewest) return 3;
  if (moves <= fewest + 4) return 2;
  return 1;
}
