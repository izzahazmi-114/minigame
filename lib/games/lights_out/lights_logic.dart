import 'dart:math';

/// A Lights Out board: pressing a lamp flips it and the lamps beside it
/// (up, down, left, right). Turn every lamp off.
class LightsBoard {
  LightsBoard(this.size, List<bool> lights) : lights = List.of(lights), start = List.of(lights);

  /// A board made by pressing [presses] random lamps on a dark board, so it
  /// can always be solved. Retries until the fewest presses needed is at
  /// least [minPar].
  factory LightsBoard.random(int size, int presses, Random rng, {int? minPar}) {
    final need = minPar ?? max(1, presses - 2);
    while (true) {
      final lights = List.filled(size * size, false);
      final cells = List.generate(size * size, (i) => i)..shuffle(rng);
      for (final i in cells.take(presses)) {
        flip(lights, size, i ~/ size, i % size);
      }
      final best = solve(lights, size);
      if (best != null && best.length >= need) return LightsBoard(size, lights);
    }
  }

  final int size;
  final List<bool> lights;

  /// The lights at the start of the level, for Restart.
  final List<bool> start;

  int moves = 0;

  bool lit(int r, int c) => lights[r * size + c];

  int get litCount => lights.where((l) => l).length;

  bool get solved => !lights.contains(true);

  /// Fewest presses that solve the starting board.
  late final int par = solve(start, size)!.length;

  void press(int r, int c) {
    flip(lights, size, r, c);
    moves++;
  }

  void restart() {
    lights.setAll(0, start);
    moves = 0;
  }

  /// A lamp to press next on the way to the fewest-press answer.
  int? hint() {
    final presses = solve(lights, size);
    if (presses == null || presses.isEmpty) return null;
    return presses.first;
  }

  /// Flips lamp ([r], [c]) and its neighbours in [lights].
  static void flip(List<bool> lights, int size, int r, int c) {
    for (final (dr, dc) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final nr = r + dr, nc = c + dc;
      if (nr < 0 || nc < 0 || nr >= size || nc >= size) continue;
      final i = nr * size + nc;
      lights[i] = !lights[i];
    }
  }

  /// The fewest lamps (as indexes) to press to turn [lights] off, or null if
  /// it can't be done.
  ///
  /// Uses "light chasing": once the top row's presses are chosen, each lamp
  /// left on in a row can only be fixed by pressing the lamp below it. Trying
  /// every top row finds every answer.
  static List<int>? solve(List<bool> lights, int size) {
    List<int>? best;
    for (var mask = 0; mask < 1 << size; mask++) {
      final board = List.of(lights);
      final presses = <int>[];
      for (var c = 0; c < size; c++) {
        if (mask & (1 << c) != 0) {
          flip(board, size, 0, c);
          presses.add(c);
        }
      }
      for (var r = 1; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (board[(r - 1) * size + c]) {
            flip(board, size, r, c);
            presses.add(r * size + c);
          }
        }
      }
      if (board.contains(true)) continue;
      if (best == null || presses.length < best.length) best = presses;
    }
    return best;
  }
}

/// Grid size and number of scrambling presses for each level.
const lightsLevels = <(int, int)>[
  (3, 2),
  (3, 3),
  (4, 3),
  (4, 4),
  (4, 5),
  (5, 4),
  (5, 5),
  (5, 6),
  (5, 7),
  (5, 8),
  (6, 6),
  (6, 7),
  (6, 8),
  (6, 9),
  (6, 10),
];
