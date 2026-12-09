import 'dart:math';

/// What a MATCH tap or the end of a step turned out to be.
enum BackResult { hit, falseAlarm, miss, ignored }

/// The rules of N-Back, with no drawing code.
///
/// One square of a 3×3 grid lights per step. Tap MATCH when it is the same
/// square as the one [n] steps back. A round is [n] + 20 steps with exactly
/// [matchesPerRound] planted matches. At most [allowedMistakes] misses and
/// false alarms pass the round and [n] goes up; otherwise a life is lost.
class NBackRun {
  NBackRun({Random? rng}) : _rng = rng ?? Random();

  static const int cells = 9;
  static const int scoredSteps = 20;
  static const int matchesPerRound = 6;
  static const int allowedMistakes = 3;
  static const int startLives = 3;

  final Random _rng;

  int n = 1;
  int lives = startLives;

  /// Highest N whose round was passed.
  int bestN = 0;
  int score = 0;
  int totalHits = 0;

  /// This round's squares, one per step.
  List<int> sequence = [];

  /// The step on screen; -1 before the round starts.
  int step = -1;

  int hits = 0;
  int misses = 0;
  int falseAlarms = 0;

  /// Whether MATCH was tapped during the current step.
  bool tapped = false;

  bool get over => lives <= 0;
  int get mistakes => misses + falseAlarms;
  int get steps => sequence.length;
  bool get roundDone => step >= steps - 1 && step >= 0;

  /// True when the current step is a match.
  bool get isMatch => isMatchAt(step);

  bool isMatchAt(int i) => i >= n && i < sequence.length && sequence[i] == sequence[i - n];

  /// Makes a sequence of [n] + 20 squares with exactly [matchesPerRound]
  /// matches, all among the scored steps.
  static List<int> makeSequence(int n, Random rng) {
    final total = n + scoredSteps;
    final scored = [for (var i = n; i < total; i++) i]..shuffle(rng);
    final matches = scored.take(matchesPerRound).toSet();
    final seq = <int>[];
    for (var i = 0; i < total; i++) {
      if (matches.contains(i)) {
        seq.add(seq[i - n]);
      } else {
        // Any square except the one n back (that would be a match) and,
        // to avoid one square lit twice in a row looking like a pause,
        // the one just before.
        final avoid = {if (i >= n) seq[i - n], if (i >= 1) seq[i - 1]};
        final options = [for (var c = 0; c < cells; c++) if (!avoid.contains(c)) c];
        seq.add(options[rng.nextInt(options.length)]);
      }
    }
    return seq;
  }

  /// Starts a fresh round at the current [n].
  void newRound() {
    sequence = makeSequence(n, _rng);
    step = -1;
    hits = 0;
    misses = 0;
    falseAlarms = 0;
    tapped = false;
  }

  /// Moves to the next step. Returns [BackResult.miss] if the step just
  /// left was a match nobody tapped.
  BackResult advance() {
    var result = BackResult.ignored;
    if (step >= 0 && isMatch && !tapped) {
      misses++;
      result = BackResult.miss;
    }
    step++;
    tapped = false;
    return result;
  }

  /// MATCH was tapped. Only the first tap in a step counts.
  BackResult tapMatch() {
    if (step < 0 || step >= steps || tapped || over) return BackResult.ignored;
    tapped = true;
    if (isMatch) {
      hits++;
      totalHits++;
      score += 10 * n;
      return BackResult.hit;
    }
    falseAlarms++;
    return BackResult.falseAlarm;
  }

  /// Ends the round after its last step. Returns true if it was passed.
  bool finishRound() {
    if (step >= 0 && step < steps && isMatch && !tapped) misses++;
    step = steps;
    final passed = mistakes <= allowedMistakes;
    if (passed) {
      bestN = max(bestN, n);
      n++;
    } else {
      lives--;
    }
    return passed;
  }
}
