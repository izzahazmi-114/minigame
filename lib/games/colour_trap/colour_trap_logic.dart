import 'dart:math';

/// The colours Colour Trap uses, easiest first.
enum TrapColour { red, blue, green, yellow, purple, orange }

extension TrapColourName on TrapColour {
  String get word => name.toUpperCase();
}

/// Which part of the card the player must answer.
enum TrapRule { ink, word }

/// One card: [word] written in [ink].
class TrapCard {
  const TrapCard(this.word, this.ink, this.rule);

  final TrapColour word;
  final TrapColour ink;
  final TrapRule rule;

  TrapColour get answer => rule == TrapRule.ink ? ink : word;
}

/// What happened to a card: answered right, answered wrong, or too slow.
enum TrapResult { correct, wrong, timeout }

/// The rules of Colour Trap, with no drawing code.
///
/// A colour word is written in a different ink. Tap the ink colour, or the
/// word when the rule card says WORD, before the card's time runs out. A
/// wrong tap or running out of time costs one of three lives. Every 5 right
/// answers the level goes up: each card's time gets shorter, the rule
/// starts to flip at level 3, six colours come in at 5, and from 7 the
/// answer buttons are shuffled each card.
class ColourTrap {
  ColourTrap({Random? rng}) : _rng = rng ?? Random() {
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
  late TrapCard card;

  /// The answer buttons, in the order they are shown.
  List<TrapColour> buttons = [];

  int get level => min(maxLevel, 1 + correct ~/ perLevel);

  bool get over => lives <= 0;

  /// Seconds to answer a card at [level]: 3 at level 1, 1.6 at level 8.
  static double cardTime(int level) => 3.0 - 0.2 * (level - 1);

  /// Points for a right answer right now: more for harder levels and streaks.
  int get points => 10 * level + 2 * min(streak, 10);

  /// The colours in play at [level].
  static List<TrapColour> coloursFor(int level) => TrapColour.values.take(level >= 5 ? 6 : 4).toList();

  /// Makes a card for [level]. The word and ink differ about 3 times in 4.
  TrapCard make(int level) {
    final colours = coloursFor(level);
    final ink = colours[_rng.nextInt(colours.length)];
    var word = ink;
    if (_rng.nextInt(4) > 0) {
      final others = colours.where((c) => c != ink).toList();
      word = others[_rng.nextInt(others.length)];
    }
    final rule = level >= 3 && _rng.nextBool() ? TrapRule.word : TrapRule.ink;
    return TrapCard(word, ink, rule);
  }

  void next() {
    final last = _hasCard ? card : null;
    var c = make(level);
    // Don't show the exact same card twice in a row.
    for (var i = 0; i < 5 && last != null && c.word == last.word && c.ink == last.ink; i++) {
      c = make(level);
    }
    card = c;
    _hasCard = true;
    final colours = coloursFor(level);
    buttons = level >= 7 ? (colours..shuffle(_rng)) : colours;
  }

  bool _hasCard = false;

  /// Answers the card with [colour]. Call [next] afterwards to move on.
  TrapResult answer(TrapColour colour) {
    if (colour == card.answer) {
      correct++;
      streak++;
      bestStreak = max(bestStreak, streak);
      return TrapResult.correct;
    }
    _lose();
    return TrapResult.wrong;
  }

  /// The card's time ran out without an answer.
  TrapResult timeout() {
    _lose();
    return TrapResult.timeout;
  }

  void _lose() {
    wrong++;
    streak = 0;
    if (lives > 0) lives--;
  }
}
