import 'dart:math';

/// The rules of Potion Sort, with no drawing code. Each bottle holds up to
/// [capacity] layers, listed bottom to top. Pour the top color onto the same
/// color or into an empty bottle until every bottle holds one color.
class PotionBoard {
  PotionBoard(List<List<int>> bottles) : bottles = [for (final b in bottles) [...b]];

  /// Makes a level that a solver has checked can be finished.
  factory PotionBoard.generate(int level, Random rng) {
    final colors = min(2 + level, maxColors);
    while (true) {
      final pool = [for (var c = 0; c < colors; c++) ...List.filled(capacity, c)]..shuffle(rng);
      final bottles = [
        for (var b = 0; b < colors; b++) pool.sublist(b * capacity, (b + 1) * capacity),
        for (var e = 0; e < emptyBottles; e++) <int>[],
      ];
      final board = PotionBoard(bottles);
      if (!board.isSolved && board.isSolvable()) return board;
    }
  }

  static const int capacity = 4;
  static const int maxColors = 9;
  static const int emptyBottles = 2;

  final List<List<int>> bottles;
  final List<List<List<int>>> _history = [];

  bool canPour(int from, int to) {
    if (from == to) return false;
    final a = bottles[from], b = bottles[to];
    if (a.isEmpty || b.length >= capacity) return false;
    if (b.isEmpty) return !_isDone(a) || a.length < capacity;
    return b.last == a.last;
  }

  /// Pours as much of the top color as fits. Returns how many layers moved.
  int pour(int from, int to) {
    if (!canPour(from, to)) return 0;
    _history.add([for (final b in bottles) [...b]]);
    final a = bottles[from], b = bottles[to];
    final color = a.last;
    var moved = 0;
    while (a.isNotEmpty && a.last == color && b.length < capacity) {
      b.add(a.removeLast());
      moved++;
    }
    return moved;
  }

  bool get canUndo => _history.isNotEmpty;

  void undo() {
    if (_history.isEmpty) return;
    final previous = _history.removeLast();
    for (var i = 0; i < bottles.length; i++) {
      bottles[i]
        ..clear()
        ..addAll(previous[i]);
    }
  }

  static bool _isDone(List<int> b) => b.length == capacity && b.every((c) => c == b.first);

  bool get isSolved => bottles.every((b) => b.isEmpty || _isDone(b));

  /// Depth-first search over pours, skipping positions already seen.
  bool isSolvable({int limit = 40000}) {
    final seen = <String>{};
    var budget = limit;

    bool search(List<List<int>> state) {
      if (--budget < 0) return false;
      if (state.every((b) => b.isEmpty || _isDone(b))) return true;
      final key = ([for (final b in state) b.join(',')]..sort()).join('|');
      if (!seen.add(key)) return false;
      final probe = PotionBoard(state);
      for (var from = 0; from < state.length; from++) {
        for (var to = 0; to < state.length; to++) {
          if (!probe.canPour(from, to)) continue;
          // Pouring a single-color bottle into an empty one achieves nothing.
          if (state[to].isEmpty && state[from].every((c) => c == state[from].first)) continue;
          final next = PotionBoard(state)..pour(from, to);
          if (search(next.bottles)) return true;
        }
      }
      return false;
    }

    return search(bottles);
  }
}
