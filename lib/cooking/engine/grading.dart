/// How one cooking step went: a grade of 1–3, or a failure that means
/// doing the step again.
sealed class MoveOutcome {
  const MoveOutcome();
}

class Graded extends MoveOutcome {
  Graded(this.grade) : assert(grade >= 1 && grade <= 3, 'grade must be 1–3');

  final int grade;

  @override
  bool operator ==(Object other) => other is Graded && other.grade == grade;

  @override
  int get hashCode => grade.hashCode;

  @override
  String toString() => 'Graded($grade)';
}

class Failed extends MoveOutcome {
  const Failed();

  @override
  String toString() => 'Failed()';
}

/// A dish's stars: the mean of its step grades, rounded half up (2.5 → 3).
int dishStars(List<int> grades) {
  if (grades.isEmpty) return 1;
  final mean = grades.reduce((a, b) => a + b) / grades.length;
  return (mean + 0.5).floor().clamp(1, 3);
}

/// Counts tries on one step, to decide when the player gets a guide.
///
/// A move that can fail turns guided after its second failure, and that
/// guided try can't fail. A move that can't fail turns guided after 3
/// unsuccessful tries or 45 seconds, so nobody gets stuck.
class AttemptTracker {
  AttemptTracker({required this.canFail});

  static const int failuresBeforeGuide = 2;
  static const int triesBeforeGuide = 3;
  static const double secondsBeforeGuide = 45;

  final bool canFail;
  int failures = 0;
  int tries = 0;
  double seconds = 0;

  bool get guided {
    if (canFail) return failures >= failuresBeforeGuide;
    return tries >= triesBeforeGuide || seconds >= secondsBeforeGuide;
  }

  void fail() => failures++;
  void tryAgain() => tries++;
  void tick(double dt) => seconds += dt;
}
