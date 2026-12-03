import 'dart:math';

/// The rules of Pattern Recall, with no drawing code. Something flashes for
/// a moment; then you either type how many boxes there were (Count) or tap
/// the squares that lit up, in any order (Pattern). Three lives.
enum RecallMode { count, pattern }

enum TapResult { right, done, wrong, ignored }

enum AnswerResult { right, wrong, ignored }

/// How long the flash stays up in round [round]: 3 s at first, 0.1 s less
/// each round, never under 1 s.
double flashSeconds(int round) => max(1.0, 3.0 - 0.1 * (round - 1));

/// How many boxes a Count round can show (lowest, highest).
(int, int) countRange(int round) => (min(round + 2, 30), min(round + 4, 30));

/// Grid side for a Pattern round: 3×3 at first, growing as the pattern grows
/// so no more than half the grid is lit, up to 6×6.
int gridSide(int round) {
  final want = round + 2;
  if (want <= 4) return 3;
  for (final side in [4, 5, 6]) {
    if (side * side ~/ 2 >= want) return side;
  }
  return 6;
}

/// How many squares light up in a Pattern round.
int litCount(int round) {
  final side = gridSide(round);
  return min(round + 2, side * side ~/ 2);
}

class RecallRun {
  RecallRun(this.mode, {Random? rng}) : _rng = rng ?? Random();

  static const int startLives = 3;
  static const int countSide = 6;

  final RecallMode mode;
  final Random _rng;

  int round = 1;
  int lives = startLives;
  int score = 0;

  /// The boxes (Count) or lit squares (Pattern) of this round.
  Set<int> shown = {};
  final Set<int> _tapped = {};

  Set<int> get tapped => Set.unmodifiable(_tapped);
  bool get over => lives <= 0;

  /// Side of the square area: the grid in Pattern mode, a 6×6 area in Count.
  int get side => mode == RecallMode.count ? countSide : gridSide(round);

  /// Picks this round's boxes or squares.
  void newRound() {
    _tapped.clear();
    final int n;
    if (mode == RecallMode.count) {
      final (lo, hi) = countRange(round);
      n = lo + _rng.nextInt(hi - lo + 1);
    } else {
      n = litCount(round);
    }
    final cells = List.generate(side * side, (i) => i)..shuffle(_rng);
    shown = cells.take(n).toSet();
  }

  /// Count mode: the player's answer. Null (nothing typed) is ignored.
  AnswerResult answer(int? number) {
    if (over || mode != RecallMode.count || number == null) return AnswerResult.ignored;
    if (number == shown.length) {
      score += shown.length;
      round++;
      return AnswerResult.right;
    }
    lives--;
    return AnswerResult.wrong;
  }

  /// Pattern mode: one tapped square, in any order.
  TapResult tap(int cell) {
    if (over || mode != RecallMode.pattern) return TapResult.ignored;
    if (cell < 0 || cell >= side * side || _tapped.contains(cell)) return TapResult.ignored;
    if (!shown.contains(cell)) {
      lives--;
      return TapResult.wrong;
    }
    _tapped.add(cell);
    if (_tapped.length < shown.length) return TapResult.right;
    score += shown.length;
    round++;
    return TapResult.done;
  }
}
