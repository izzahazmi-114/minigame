import 'dart:math';

/// What ended a round.
enum RoundEnd { fastest, falseStart, trick }

/// Score keeping for a Reaction Duel match, with no drawing code.
class DuelMatch {
  DuelMatch({Random? rng}) : _rng = rng ?? Random();

  static const int target = 5;

  final Random _rng;
  final List<int> points = [0, 0];
  int round = 1;

  /// Fastest winning reaction for each player, in milliseconds.
  final List<int?> bestMs = [null, null];

  void reset() {
    points.fillRange(0, 2, 0);
    bestMs.fillRange(0, 2, null);
    round = 1;
  }

  bool get over => points.any((p) => p >= target);
  int? get winner => over ? (points[0] >= target ? 0 : 1) : null;

  /// Records a round. [player] tapped; if they jumped the gun or hit the
  /// trick, their opponent gets the point.
  int record(int player, RoundEnd how, {int? ms}) {
    final w = how == RoundEnd.fastest ? player : 1 - player;
    points[w]++;
    if (how == RoundEnd.fastest && ms != null) {
      final b = bestMs[w];
      if (b == null || ms < b) bestMs[w] = ms;
    }
    round++;
    return w;
  }

  /// Seconds to wait before the signal: never predictable.
  double nextWait() => 1.4 + _rng.nextDouble() * 3.2;

  /// From round 3, some rounds show an orange trick circle first.
  bool nextHasTrick() => round >= 3 && _rng.nextDouble() < 0.35;
}

enum DuelLevel { easy, normal, hard }

/// The computer's reflexes.
class DuelBot {
  DuelBot(this.level, {Random? rng}) : _rng = rng ?? Random();
  final DuelLevel level;
  final Random _rng;

  /// Milliseconds the computer takes to react to the green signal.
  int reactionMs() {
    final (mean, spread) = switch (level) {
      DuelLevel.easy => (430, 90),
      DuelLevel.normal => (330, 60),
      DuelLevel.hard => (255, 40),
    };
    return max(150, mean + ((_rng.nextDouble() * 2 - 1) * spread).round());
  }

  /// Whether the computer falls for the trick circle.
  bool fallsForTrick() => _rng.nextDouble() < switch (level) { DuelLevel.easy => 0.25, DuelLevel.normal => 0.12, DuelLevel.hard => 0.05 };
}
