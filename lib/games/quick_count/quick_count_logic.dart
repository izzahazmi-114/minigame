import 'dart:math';

enum DotColour { red, blue }

/// One dot, at ([x], [y]) in the play area (origin at its top-left).
class Dot {
  const Dot(this.x, this.y, this.colour);

  final double x, y;
  final DotColour colour;
}

/// One flash: the [dots], and what to count. [ask] is null when you count
/// every dot, or the colour to count.
class CountQuestion {
  const CountQuestion({required this.dots, required this.ask, required this.choices, required this.radius});

  final List<Dot> dots;
  final DotColour? ask;
  final List<int> choices;
  final double radius;

  int get answer => ask == null ? dots.length : dots.where((d) => d.colour == ask).length;
}

enum CountResult { correct, wrong }

/// The rules of Quick Count, with no drawing code.
///
/// Dots flash for a moment; pick how many there were from four answers. A
/// wrong answer costs one of three lives. Every 4 right answers the level
/// goes up: more dots, a shorter flash, and on levels 5, 6 and 8 two
/// colours, where you count only the one asked for.
class QuickCount {
  QuickCount({Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perLevel = 4;
  static const int maxLevel = 8;
  static const int startLives = 3;

  /// The size of the play area the dots are placed in.
  static const double areaWidth = 360;
  static const double areaHeight = 330;

  final Random _rng;
  int correct = 0;
  int wrong = 0;
  int streak = 0;
  int bestStreak = 0;
  int lives = startLives;
  late CountQuestion question;

  int get level => min(maxLevel, 1 + correct ~/ perLevel);
  bool get over => lives <= 0;
  int get points => 10 * level + 2 * min(streak, 10);

  static const List<(int, int)> _ranges = [(1, 5), (3, 7), (4, 9), (5, 12), (6, 15), (8, 18), (10, 20), (12, 25)];
  static const List<double> _flash = [1.5, 1.2, 1.0, 0.9, 0.8, 0.7, 0.6, 0.5];

  /// The fewest and most dots on screen at [level].
  static (int, int) rangeFor(int level) => _ranges[level.clamp(1, maxLevel) - 1];

  /// Seconds the dots show for at [level].
  static double flashTime(int level) => _flash[level.clamp(1, maxLevel) - 1];

  static bool twoColours(int level) => level == 5 || level == 6 || level == 8;

  /// Smaller dots when there are many, so they always fit with a gap.
  static double dotRadius(int count) => count <= 12 ? 16 : (count <= 18 ? 12 : 10);

  /// Four different answers within 3 of [answer], none below 1, shuffled.
  static List<int> choicesFor(int answer, Random rng) {
    final near = [for (var d = -3; d <= 3; d++) if (d != 0 && answer + d >= 1) answer + d]..shuffle(rng);
    return [answer, ...near.take(3)]..shuffle(rng);
  }

  /// [count] dots of [radius], inside the area, centres at least
  /// 4 × [radius] apart (a dot's width of gap between any two).
  static List<Dot> place(int count, double radius, Random rng) {
    final gap = 4 * radius;
    while (true) {
      final dots = <Dot>[];
      var stuck = false;
      while (dots.length < count && !stuck) {
        var placed = false;
        for (var tries = 0; tries < 200 && !placed; tries++) {
          final x = radius + rng.nextDouble() * (areaWidth - 2 * radius);
          final y = radius + rng.nextDouble() * (areaHeight - 2 * radius);
          if (dots.every((d) => (d.x - x) * (d.x - x) + (d.y - y) * (d.y - y) >= gap * gap)) {
            dots.add(Dot(x, y, DotColour.red));
            placed = true;
          }
        }
        stuck = !placed;
      }
      if (!stuck) return dots;
    }
  }

  CountQuestion make(int level) {
    final (lo, hi) = rangeFor(level);
    final n = lo + _rng.nextInt(hi - lo + 1);
    final radius = dotRadius(n);
    var dots = place(n, radius, _rng);
    DotColour? ask;
    if (twoColours(level)) {
      // At least one of each colour.
      final reds = 1 + _rng.nextInt(n - 1);
      final colours = [for (var i = 0; i < n; i++) i < reds ? DotColour.red : DotColour.blue]..shuffle(_rng);
      dots = [for (var i = 0; i < n; i++) Dot(dots[i].x, dots[i].y, colours[i])];
      ask = DotColour.values[_rng.nextInt(2)];
    }
    final count = ask == null ? n : dots.where((d) => d.colour == ask).length;
    return CountQuestion(dots: dots, ask: ask, choices: choicesFor(count, _rng), radius: radius);
  }

  void next() => question = make(level);

  /// Answers with the number [n]. Call [next] afterwards to move on.
  CountResult answer(int n) {
    if (n == question.answer) {
      correct++;
      streak++;
      bestStreak = max(bestStreak, streak);
      return CountResult.correct;
    }
    wrong++;
    streak = 0;
    if (lives > 0) lives--;
    return CountResult.wrong;
  }
}
