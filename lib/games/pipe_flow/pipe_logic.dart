import 'dart:collection';
import 'dart:math';

/// Pipe openings as bits: north, east, south, west.
const int north = 1, east = 2, south = 4, west = 8;

const List<(int, int, int, int)> _sides = [
  // (bit, dx, dy, opposite bit)
  (north, 0, -1, south),
  (east, 1, 0, west),
  (south, 0, 1, north),
  (west, -1, 0, east),
];

/// Turns a pipe a quarter turn clockwise.
int rotateClockwise(int mask) => ((mask << 1) | (mask >> 3)) & 15;

/// The rules of Pipe Flow, with no drawing code. Every level is made from a
/// tree that reaches every tile, then each tile is spun at random, so there is
/// always a solution.
class PipeBoard {
  PipeBoard({required this.size, required this.pipes, required this.source});

  factory PipeBoard.generate(int size, Random rng) {
    final pipes = List.filled(size * size, 0);
    final source = (size ~/ 2) * size + size ~/ 2;

    // Random depth-first search builds a tree that covers the whole grid.
    final seen = <int>{source};
    final stack = <int>[source];
    while (stack.isNotEmpty) {
      final cell = stack.last;
      final x = cell % size, y = cell ~/ size;
      final options = [
        for (final (bit, dx, dy, opposite) in _sides)
          if (x + dx >= 0 && x + dx < size && y + dy >= 0 && y + dy < size && !seen.contains((y + dy) * size + x + dx))
            (bit, (y + dy) * size + x + dx, opposite),
      ];
      if (options.isEmpty) {
        stack.removeLast();
        continue;
      }
      final (bit, next, opposite) = options[rng.nextInt(options.length)];
      pipes[cell] |= bit;
      pipes[next] |= opposite;
      seen.add(next);
      stack.add(next);
    }

    final board = PipeBoard(size: size, pipes: pipes, source: source);
    board._scramble(rng);
    return board;
  }

  final int size;
  final List<int> pipes;
  final int source;

  /// Tiles at the end of a pipe (one opening) get a flower to water.
  bool isFlower(int cell) => cell != source && _openings(pipes[cell]) == 1;

  Iterable<int> get flowers => Iterable<int>.generate(pipes.length).where(isFlower);

  static int _openings(int mask) => [north, east, south, west].where((b) => mask & b != 0).length;

  void rotate(int cell) {
    if (cell == source) return;
    pipes[cell] = rotateClockwise(pipes[cell]);
  }

  /// Every tile water reaches from the source, through pipes that line up.
  Set<int> watered() {
    final reached = <int>{source};
    final queue = Queue<int>()..add(source);
    while (queue.isNotEmpty) {
      final cell = queue.removeFirst();
      final x = cell % size, y = cell ~/ size;
      for (final (bit, dx, dy, opposite) in _sides) {
        if (pipes[cell] & bit == 0) continue;
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= size || ny >= size) continue;
        final next = ny * size + nx;
        if (pipes[next] & opposite != 0 && reached.add(next)) queue.add(next);
      }
    }
    return reached;
  }

  bool get isSolved {
    final w = watered();
    return flowers.every(w.contains);
  }

  void _scramble(Random rng) {
    for (var i = 0; i < pipes.length; i++) {
      if (i == source) continue;
      for (var r = rng.nextInt(4); r > 0; r--) {
        pipes[i] = rotateClockwise(pipes[i]);
      }
    }
    // Never hand out a level that is already solved.
    var guard = 0;
    while (isSolved && guard++ < 50) {
      final i = rng.nextInt(pipes.length);
      if (i != source) pipes[i] = rotateClockwise(pipes[i]);
    }
  }
}
