import 'dart:math';

import 'queens_logic.dart';
import 'queens_solver.dart';

/// Per level: board size, the band for the hardest reasoning step needed,
/// the tier to aim for, and how many steps of it to aim for. 8×8 levels need
/// what-if (tier 5) only on even levels, so it comes up sometimes; from
/// level 26 boards need more and more what-if steps, so difficulty keeps
/// growing.
({int size, int minTier, int maxTier, int target, int minHardSteps}) queensSpec(int level) => switch (level) {
  <= 3 => (size: 5, minTier: 1, maxTier: 2, target: 2, minHardSteps: 1),
  <= 8 => (size: 6, minTier: 2, maxTier: 3, target: 3, minHardSteps: 1),
  <= 15 => (size: 7, minTier: 3, maxTier: 4, target: 4, minHardSteps: 1),
  <= 25 => (size: 8, minTier: 4, maxTier: 5, target: level.isEven ? 5 : 4, minHardSteps: 1),
  _ => (size: 9, minTier: 4, maxTier: 5, target: 5, minHardSteps: min(1 + (level - 26) ~/ 5, 4)),
};

/// How long the level maker may search. On phones it runs in the background
/// while the player is busy with the level before; on the web it shares the
/// screen's thread, so it stays short.
Duration queensBudget(int level, {required bool web}) {
  if (web) return const Duration(milliseconds: 300);
  return Duration(milliseconds: level >= 16 ? 4000 : 2000);
}

/// No hints = 3 stars, one = 2, more = 1.
int queensStars(int hintsUsed) => hintsUsed == 0 ? 3 : (hintsUsed == 1 ? 2 : 1);

class QueensLevel {
  const QueensLevel(this.puzzle, this.solution, this.hardest, this.hardSteps);

  final QueensPuzzle puzzle;

  /// The answer's queen cells, ascending.
  final List<int> solution;

  /// The hardest reasoning tier needed, and how many steps of it.
  final int hardest;
  final int hardSteps;

  /// A fresh, empty board.
  QueensBoard board() => QueensBoard(puzzle);
}

QueensLevel generateQueensIsolate((int, int, bool) args) {
  final (level, seed, web) = args;
  return generateQueens(level, Random(seed), budget: queensBudget(level, web: web));
}

/// Makes a level: random one-answer boards, rated by the human-style
/// solver. Returns as soon as one needs the level's target tier; otherwise
/// the best in the band when [budget] ends; if none is in the band by four
/// times the budget, the best solvable board found. [elapsed] replaces the
/// clock in tests.
QueensLevel generateQueens(int level, Random rng, {required Duration budget, Duration Function()? elapsed}) {
  final spec = queensSpec(level);
  final clock = Stopwatch()..start();
  final now = elapsed ?? () => clock.elapsed;
  QueensLevel? best;
  var bestInBand = false;
  bool inBand(int tier) => tier >= spec.minTier && tier <= spec.maxTier;

  while (true) {
    if (best != null) {
      final spent = now();
      if ((spent >= budget && bestInBand) || spent >= budget * 4) return best;
    }
    final puzzle = _uniqueBoard(spec.size, rng);
    if (puzzle == null) continue;
    final rating = rateQueens(puzzle);
    if (!rating.solved) continue;
    final candidate = QueensLevel(puzzle, solveExact(puzzle)!, rating.hardest, rating.hardSteps);
    final ok = inBand(rating.hardest);
    if (best == null || (ok && !bestInBand) || (ok == bestInBand && _better(candidate, best, spec.target))) {
      best = candidate;
      bestInBand = ok;
      if (ok && rating.hardest == spec.target && rating.hardSteps >= spec.minHardSteps) return best;
    }
  }
}

/// Closer to the target tier wins; then the harder; then more steps of it.
bool _better(QueensLevel a, QueensLevel b, int target) {
  final da = (a.hardest - target).abs(), db = (b.hardest - target).abs();
  if (da != db) return da < db;
  return a.hardest != b.hardest ? a.hardest > b.hardest : a.hardSteps > b.hardSteps;
}

/// A random board with exactly one answer, or null when it can't be fixed.
///
/// Random regions rarely have one answer on big boards, so each other
/// answer is broken on purpose: one of its queens that isn't in the planned
/// answer has its square moved into a neighbouring region. That region then
/// holds two of the other answer's queens, while the planned answer stays
/// valid.
QueensPuzzle? _uniqueBoard(int n, Random rng) {
  final queens = _randomQueens(n, rng);
  final regions = _growRegions(n, queens, rng);
  final planned = queens.toSet();
  for (var tries = 0; tries < 4 * n; tries++) {
    final puzzle = QueensPuzzle(n, regions);
    final answers = findSolutions(puzzle);
    if (answers.length == 1) return puzzle;
    final other = answers.firstWhere((a) => !_sameSet(a, planned));
    if (!_breakAnswer(n, regions, other.where((c) => !planned.contains(c)).toList(), rng)) return null;
  }
  return null;
}

bool _sameSet(List<int> a, Set<int> b) => a.length == b.length && a.every(b.contains);

/// Moves one of [cells] into a neighbouring region, keeping its old region
/// joined up. False when none can move.
bool _breakAnswer(int n, List<int> regions, List<int> cells, Random rng) {
  cells.shuffle(rng);
  for (final c in cells) {
    final from = regions[c];
    final targets = {for (final m in _neighbours(n, c)) if (regions[m] != from) regions[m]}.toList()..shuffle(rng);
    for (final g in targets) {
      regions[c] = g;
      if (_joined(n, regions, from)) return true;
      regions[c] = from;
    }
  }
  return false;
}

/// One queen per row and column, no two touching: cells, by row.
List<int> _randomQueens(int n, Random rng) {
  while (true) {
    final cols = List.generate(n, (i) => i)..shuffle(rng);
    var ok = true;
    for (var r = 1; r < n && ok; r++) {
      ok = (cols[r] - cols[r - 1]).abs() > 1;
    }
    if (ok) return [for (var r = 0; r < n; r++) r * n + cols[r]];
  }
}

List<int> _neighbours(int n, int c) => [
  if (c >= n) c - n,
  if (c < n * (n - 1)) c + n,
  if (c % n > 0) c - 1,
  if (c % n < n - 1) c + 1,
];

/// Grows one region from each queen until every square belongs to one.
List<int> _growRegions(int n, List<int> queens, Random rng) {
  final regions = List.filled(n * n, -1);
  for (var r = 0; r < n; r++) {
    regions[queens[r]] = r;
  }
  var left = n * n - n;
  while (left > 0) {
    final c = rng.nextInt(n * n);
    if (regions[c] != -1) continue;
    final near = [for (final m in _neighbours(n, c)) if (regions[m] != -1) regions[m]];
    if (near.isEmpty) continue;
    regions[c] = near[rng.nextInt(near.length)];
    left--;
  }
  return regions;
}

bool _joined(int n, List<int> regions, int region) {
  final cells = [for (var c = 0; c < n * n; c++) if (regions[c] == region) c];
  if (cells.isEmpty) return false;
  final seen = {cells.first};
  final todo = [cells.first];
  while (todo.isNotEmpty) {
    for (final m in _neighbours(n, todo.removeLast())) {
      if (regions[m] == region && seen.add(m)) todo.add(m);
    }
  }
  return seen.length == cells.length;
}
