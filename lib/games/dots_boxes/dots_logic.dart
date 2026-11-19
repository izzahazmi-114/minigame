import 'dart:math';

/// The rules of Dots and Boxes, with no drawing code.
///
/// Players take turns drawing one line between neighbouring dots. Closing
/// the fourth side of a box claims it and earns another turn. When every
/// line is drawn, whoever owns more boxes wins.
///
/// Lines are numbered: first the horizontal ones row by row
/// ([size] + 1 rows of [size]), then the vertical ones ([size] rows of
/// [size] + 1).
class DotsBoxes {
  DotsBoxes({this.size = 5}) {
    reset();
  }

  /// Boxes per side.
  final int size;

  late final List<bool> lines = List.filled(lineCount, false);

  /// Box owners: 1 player, -1 computer, 0 nobody yet.
  late final List<int> boxes = List.filled(size * size, 0);

  /// 1 for the player's turn, -1 for the computer.
  int turn = 1;

  int get hCount => (size + 1) * size;
  int get lineCount => hCount * 2;

  void reset() {
    lines.fillRange(0, lines.length, false);
    boxes.fillRange(0, boxes.length, 0);
    turn = 1;
  }

  DotsBoxes copy() => DotsBoxes(size: size)
    ..lines.setAll(0, lines)
    ..boxes.setAll(0, boxes)
    ..turn = turn;

  int hLine(int row, int col) => row * size + col;
  int vLine(int row, int col) => hCount + row * (size + 1) + col;
  bool isHorizontal(int line) => line < hCount;

  /// The four lines around box ([row], [col]).
  List<int> sidesOf(int row, int col) => [hLine(row, col), hLine(row + 1, col), vLine(row, col), vLine(row, col + 1)];

  /// The boxes (as row * size + col) that touch [line].
  List<int> boxesOf(int line) {
    final out = <int>[];
    if (isHorizontal(line)) {
      final r = line ~/ size, c = line % size;
      if (r > 0) out.add((r - 1) * size + c);
      if (r < size) out.add(r * size + c);
    } else {
      final v = line - hCount;
      final r = v ~/ (size + 1), c = v % (size + 1);
      if (c > 0) out.add(r * size + c - 1);
      if (c < size) out.add(r * size + c);
    }
    return out;
  }

  int sidesDrawn(int box) => sidesOf(box ~/ size, box % size).where((l) => lines[l]).length;

  List<int> get freeLines => [for (var i = 0; i < lineCount; i++) if (!lines[i]) i];

  /// Draws [line] for the side to move and returns the boxes it closed. The
  /// turn passes only if nothing was closed.
  List<int> play(int line) {
    if (lines[line]) throw ArgumentError('Line $line is already drawn');
    lines[line] = true;
    final closed = [for (final b in boxesOf(line)) if (sidesDrawn(b) == 4) b];
    for (final b in closed) {
      boxes[b] = turn;
    }
    if (closed.isEmpty) turn = -turn;
    return closed;
  }

  int score(int side) => boxes.where((b) => b == side).length;
  bool get isOver => lines.every((l) => l);
}

/// Computer opponent: takes free boxes, avoids handing any over, and when
/// forced gives away as few as it can.
class DotsAi {
  DotsAi({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;

  int choose(DotsBoxes g) {
    final free = g.freeLines..shuffle(_rng);
    // 1. Close a box if we can.
    for (final l in free) {
      if (g.boxesOf(l).any((b) => g.sidesDrawn(b) == 3)) return l;
    }
    // 2. A line that doesn't make any box three-sided.
    final safe = free.where((l) => g.boxesOf(l).every((b) => g.sidesDrawn(b) < 2)).toList();
    if (safe.isNotEmpty) return safe.first;
    // 3. Give away the smallest chain.
    var best = free.first;
    var fewest = 1 << 30;
    for (final l in free) {
      final given = _giveaway(g, l);
      if (given < fewest) {
        fewest = given;
        best = l;
      }
    }
    return best;
  }

  /// How many boxes the opponent could take in a row after we draw [line].
  static int _giveaway(DotsBoxes g, int line) {
    final sim = g.copy()..play(line);
    var taken = 0;
    while (true) {
      int? grab;
      for (final l in sim.freeLines) {
        if (sim.boxesOf(l).any((b) => sim.sidesDrawn(b) == 3)) {
          grab = l;
          break;
        }
      }
      if (grab == null) return taken;
      final before = sim.turn;
      taken += sim.play(grab).length;
      sim.turn = before; // Keep counting for the same side.
    }
  }
}
