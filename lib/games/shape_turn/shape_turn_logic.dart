import 'dart:math';

/// A flat block shape: squares joined edge to edge on a grid.
///
/// Cells are normalised (shifted so the smallest x and y are 0, then sorted
/// by y then x), so two equal shapes always have equal [cells].
class Shape {
  Shape(List<(int, int)> cells) : cells = _normalise(cells);

  final List<(int, int)> cells;

  static List<(int, int)> _normalise(List<(int, int)> cells) {
    final minX = cells.map((c) => c.$1).reduce(min);
    final minY = cells.map((c) => c.$2).reduce(min);
    final out = [for (final (x, y) in cells) (x - minX, y - minY)];
    out.sort((a, b) => a.$2 != b.$2 ? a.$2 - b.$2 : a.$1 - b.$1);
    return out;
  }

  int get width => cells.map((c) => c.$1).reduce(max) + 1;
  int get height => cells.map((c) => c.$2).reduce(max) + 1;

  /// Turned clockwise on screen (y down) by [quarterTurns] quarter turns.
  Shape turned(int quarterTurns) {
    var out = cells;
    for (var i = 0; i < quarterTurns % 4; i++) {
      out = [for (final (x, y) in out) (-y, x)];
    }
    return Shape(out);
  }

  /// Flipped left to right.
  Shape mirrored() => Shape([for (final (x, y) in cells) (-x, y)]);

  bool sameAs(Shape o) {
    if (o.cells.length != cells.length) return false;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != o.cells[i]) return false;
    }
    return true;
  }

  /// True when some turn of [o] is exactly this shape.
  bool matchesTurned(Shape o) => [0, 1, 2, 3].any((t) => o.turned(t).sameAs(this));

  /// True when no turn of the mirror image fits this shape, so SAME and
  /// MIRROR can never both be right.
  bool get isChiral => !matchesTurned(mirrored());

  /// A random joined chiral shape of [squares] squares.
  static Shape random(int squares, Random rng) {
    while (true) {
      final cells = <(int, int)>{(0, 0)};
      while (cells.length < squares) {
        final (x, y) = cells.elementAt(rng.nextInt(cells.length));
        final next = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)][rng.nextInt(4)];
        cells.add(next);
      }
      final s = Shape(cells.toList());
      if (s.isChiral) return s;
    }
  }
}

/// One card: the [original] (drawn turned by [originalTurn]) and the
/// [shown] shapes to judge. With one shown shape, choice 0 is SAME and 1 is
/// MIRROR; with three, the choice is the index of the one that matches.
class TurnQuestion {
  const TurnQuestion({
    required this.original,
    required this.originalTurn,
    required this.shown,
    required this.shownTurns,
    required this.correctChoice,
  });

  final Shape original;
  final int originalTurn;

  /// Each is `original.turned(t)` or `original.mirrored().turned(t)`, with
  /// `t` the matching [shownTurns] entry.
  final List<Shape> shown;
  final List<int> shownTurns;
  final int correctChoice;

  Shape get originalShown => original.turned(originalTurn);
}

enum TurnResult { correct, wrong, timeout }

/// The rules of Shape Turn, with no drawing code.
///
/// Is the shape the original turned, or its mirror image? Levels 1–4 ask
/// SAME or MIRROR; from level 5 you pick the one match out of three. Each
/// card has a timer; a wrong tap or running out of time costs one of three
/// lives. Every 5 right answers the level goes up: bigger shapes, any turn,
/// three choices, and from level 7 the original is turned too.
class ShapeTurn {
  ShapeTurn({Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perLevel = 5;
  static const int maxLevel = 8;
  static const int startLives = 3;

  final Random _rng;
  int correct = 0;
  int wrong = 0;
  int streak = 0;
  int bestStreak = 0;
  int lives = startLives;
  late TurnQuestion question;

  int get level => min(maxLevel, 1 + correct ~/ perLevel);
  bool get over => lives <= 0;
  int get points => 10 * level + 2 * min(streak, 10);

  /// 2 (SAME / MIRROR) or 3 (pick the match).
  int get choiceCount => question.shown.length == 1 ? 2 : 3;

  /// Seconds to answer a card: 6 at level 1, 3.2 at level 8.
  static double cardTime(int level) => 6.0 - 0.4 * (level - 1);

  static int squaresFor(int level) => const [4, 4, 5, 5, 6, 6, 7, 7][level.clamp(1, 8) - 1];

  static bool chooseMode(int level) => level >= 5;

  /// How far a shown shape may be turned from the original.
  static List<int> _deltas(int level) => level == 1 ? const [1, 3] : const [1, 2, 3];

  TurnQuestion make(int level) {
    final deltas = _deltas(level);
    while (true) {
      final original = Shape.random(squaresFor(level), _rng);
      final originalTurn = level >= 7 ? _rng.nextInt(4) : 0;
      final originalShown = original.turned(originalTurn);
      final mirror = original.mirrored();
      // Turns can make two shapes look alike (half-turn symmetry), so try a
      // few times, then pick a new shape.
      for (var tries = 0; tries < 20; tries++) {
        int pickTurn() => (originalTurn + deltas[_rng.nextInt(deltas.length)]) % 4;
        final List<bool> isMatch;
        int correctChoice;
        if (chooseMode(level)) {
          correctChoice = _rng.nextInt(3);
          isMatch = [for (var i = 0; i < 3; i++) i == correctChoice];
        } else {
          final same = _rng.nextBool();
          isMatch = [same];
          correctChoice = same ? 0 : 1;
        }
        final turns = [for (final _ in isMatch) pickTurn()];
        final shown = [for (var i = 0; i < isMatch.length; i++) (isMatch[i] ? original : mirror).turned(turns[i])];
        var ok = shown.every((s) => !s.sameAs(originalShown));
        for (var i = 0; ok && i < shown.length; i++) {
          for (var k = i + 1; k < shown.length; k++) {
            if (shown[i].sameAs(shown[k])) ok = false;
          }
        }
        if (ok) {
          return TurnQuestion(original: original, originalTurn: originalTurn, shown: shown, shownTurns: turns, correctChoice: correctChoice);
        }
      }
    }
  }

  void next() => question = make(level);

  /// Answers the card with [choice]. Call [next] afterwards to move on.
  TurnResult answer(int choice) {
    if (choice == question.correctChoice) {
      correct++;
      streak++;
      bestStreak = max(bestStreak, streak);
      return TurnResult.correct;
    }
    _lose();
    return TurnResult.wrong;
  }

  /// The card's time ran out without an answer.
  TurnResult timeout() {
    _lose();
    return TurnResult.timeout;
  }

  void _lose() {
    wrong++;
    streak = 0;
    if (lives > 0) lives--;
  }
}
