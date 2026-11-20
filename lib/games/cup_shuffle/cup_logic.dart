import 'dart:math';

/// The rules of Cup Shuffle, with no drawing code.
///
/// Cups stand in numbered slots, left to right. A ball hides under one cup;
/// the cups then swap places in pairs, and the player must say which slot
/// the ball ended up in.
class CupShuffle {
  CupShuffle({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;

  /// [cupAt] slot → cup id. Cup ids never change; slots do.
  List<int> cupAt = [];

  /// The id of the cup with the ball.
  int ballCup = 0;

  /// Swaps for this round, as pairs of slots.
  List<(int, int)> swaps = [];

  int level = 1;

  int get cups => cupsFor(level);
  int get swapCount => swapsFor(level);

  /// Three cups to start, four from level 5, five from level 10.
  static int cupsFor(int level) => level >= 10 ? 5 : (level >= 5 ? 4 : 3);
  static int swapsFor(int level) => min(28, 3 + level * 2);

  /// Seconds per swap: quicker every level, never a blur.
  static double swapTimeFor(int level) => max(0.2, 0.62 - level * 0.035);

  /// The slot the ball is in now.
  int get ballSlot => cupAt.indexOf(ballCup);

  /// Sets up a round: cups in order, ball under a random cup, and a fresh
  /// list of swaps (never the same pair twice in a row).
  void deal() {
    final n = cups;
    cupAt = List.generate(n, (i) => i);
    ballCup = _rng.nextInt(n);
    swaps = [];
    (int, int)? last;
    while (swaps.length < swapCount) {
      final a = _rng.nextInt(n);
      var b = _rng.nextInt(n - 1);
      if (b >= a) b++;
      final pair = a < b ? (a, b) : (b, a);
      if (pair == last) continue;
      swaps.add(pair);
      last = pair;
    }
  }

  /// Applies one swap to [cupAt].
  void applySwap((int, int) s) {
    final t = cupAt[s.$1];
    cupAt[s.$1] = cupAt[s.$2];
    cupAt[s.$2] = t;
  }

  bool guess(int slot) => slot == ballSlot;
}
