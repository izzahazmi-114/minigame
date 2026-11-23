import 'dart:math';

enum EchoResult { right, roundDone, wrong, ignored }

/// The rules of Echo Lights, with no drawing code.
///
/// Four pads light up in a pattern. Repeat it. Each round the pattern gets
/// one step longer and plays a little faster. One wrong pad ends the game.
class EchoLights {
  EchoLights({Random? rng}) : _rng = rng ?? Random() {
    sequence.add(_rng.nextInt(pads));
  }

  static const int pads = 4;

  final Random _rng;
  final List<int> sequence = [];

  /// How many pads of this round you've repeated.
  int entered = 0;
  bool dead = false;

  int get round => sequence.length;

  /// Rounds fully repeated.
  int get completed => dead ? round - 1 : (entered == round ? round : round - 1);

  /// How long each pad stays lit while the pattern plays, in seconds.
  double get flashTime => max(0.22, 0.55 - 0.025 * (round - 1));

  /// The gap between pads while the pattern plays.
  double get gapTime => flashTime * 0.45;

  /// Taps pad [p] while repeating.
  EchoResult press(int p) {
    if (dead || entered >= round) return EchoResult.ignored;
    if (sequence[entered] != p) {
      dead = true;
      return EchoResult.wrong;
    }
    entered++;
    return entered == round ? EchoResult.roundDone : EchoResult.right;
  }

  /// Adds one more pad to the pattern for the next round.
  void nextRound() {
    sequence.add(_rng.nextInt(pads));
    entered = 0;
  }

  /// Points for finishing a round: longer patterns are worth more.
  int get points => 10 * round;
}
