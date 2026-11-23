import 'dart:math';

enum SprintOp { add, sub, mul, div }

extension SprintOpSymbol on SprintOp {
  String get symbol => switch (this) { SprintOp.add => '+', SprintOp.sub => '−', SprintOp.mul => '×', SprintOp.div => '÷' };
}

/// One sum, like 7 × 8. Answers are never negative and divisions are exact.
class SprintQuestion {
  const SprintQuestion(this.a, this.op, this.b);
  final int a;
  final SprintOp op;
  final int b;

  int get answer => switch (op) {
    SprintOp.add => a + b,
    SprintOp.sub => a - b,
    SprintOp.mul => a * b,
    SprintOp.div => a ~/ b,
  };

  String get text => '$a ${op.symbol} $b';

  @override
  String toString() => '$text = $answer';
}

/// What happened when a digit was typed.
enum SprintResult { typing, correct, wrong }

/// The rules of Math Sprint, with no drawing code.
///
/// Answer as many sums as you can. Every 5 right answers the level goes up
/// and the sums get harder. Your answer is checked as soon as it has as many
/// digits as the real answer.
class MathSprint {
  MathSprint({Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perLevel = 5;
  static const int maxLevel = 8;

  final Random _rng;
  int correct = 0;
  int wrong = 0;
  int streak = 0;
  int bestStreak = 0;
  String typed = '';
  late SprintQuestion question;

  int get level => min(maxLevel, 1 + correct ~/ perLevel);

  /// Points for a right answer right now: more for harder levels and streaks.
  int get points => 10 * level + 2 * min(streak, 10);

  int _r(int lo, int hi) => lo + _rng.nextInt(hi - lo + 1);

  /// Makes a question for [level].
  SprintQuestion make(int level) {
    final ops = switch (level) {
      1 => [SprintOp.add],
      2 => [SprintOp.add, SprintOp.sub],
      3 => [SprintOp.add, SprintOp.sub, SprintOp.mul],
      4 => [SprintOp.add, SprintOp.sub, SprintOp.mul],
      _ => SprintOp.values,
    };
    final op = ops[_rng.nextInt(ops.length)];
    // Biggest number for + and −, and the biggest times table.
    final addMax = const [9, 20, 30, 50, 60, 100, 150, 200][level - 1];
    final table = const [0, 0, 5, 9, 9, 10, 12, 12][level - 1];
    switch (op) {
      case SprintOp.add:
        return SprintQuestion(_r(1, addMax), op, _r(1, addMax));
      case SprintOp.sub:
        final a = _r(2, addMax);
        return SprintQuestion(a, op, _r(1, a));
      case SprintOp.mul:
        return SprintQuestion(_r(2, table), op, _r(2, table));
      case SprintOp.div:
        final b = _r(2, table);
        return SprintQuestion(b * _r(1, table), op, b);
    }
  }

  void next() {
    var q = make(level);
    // Don't ask the exact same sum twice in a row.
    for (var i = 0; i < 5 && _sameAsLast(q); i++) {
      q = make(level);
    }
    _last = q;
    question = q;
    typed = '';
  }

  SprintQuestion? _last;
  bool _sameAsLast(SprintQuestion q) => _last != null && _last!.text == q.text;

  /// Types one digit. Returns whether the answer is now right, wrong, or
  /// still being typed. Call [next] after a result to move on.
  SprintResult type(int digit) {
    if (typed.length >= question.answer.toString().length) return SprintResult.typing;
    if (typed == '0') typed = ''; // No leading zeros.
    typed += '$digit';
    final want = question.answer.toString();
    if (typed.length < want.length) return SprintResult.typing;
    if (typed == want) {
      correct++;
      streak++;
      bestStreak = max(bestStreak, streak);
      return SprintResult.correct;
    }
    wrong++;
    streak = 0;
    return SprintResult.wrong;
  }

  void backspace() {
    if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
  }

  void clear() => typed = '';
}
