import 'dart:math';

import 'spell_words.dart';

/// What happened when a letter was typed.
enum SpellResult { right, wrong, done }

/// One word being spelled, letter by letter.
class SpellRound {
  SpellRound(this.word);

  final SpellWord word;

  /// Letters only: spaces in the word fill themselves in.
  String get answer => word.word.toLowerCase();

  /// How many letters (from the left) are filled in.
  int filled = 0;
  int mistakes = 0;
  int hints = 0;

  /// Which letters were given by a hint, to draw them differently.
  final Set<int> hinted = {};

  bool get done => filled >= answer.length;

  void _skipSpaces() {
    while (filled < answer.length && answer[filled] == ' ') {
      filled++;
    }
  }

  /// Types [letter]. Wrong letters don't fill in, so you can try again.
  SpellResult type(String letter) {
    if (done) return SpellResult.done;
    _skipSpaces();
    if (letter.toLowerCase() != answer[filled]) {
      mistakes++;
      return SpellResult.wrong;
    }
    filled++;
    _skipSpaces();
    return done ? SpellResult.done : SpellResult.right;
  }

  /// Fills in the next letter for you. Returns true if that finished the word.
  bool hint() {
    if (done) return true;
    _skipSpaces();
    hinted.add(filled);
    hints++;
    filled++;
    _skipSpaces();
    return done;
  }

  /// Points for finishing: 10 per letter, a bonus for no mistakes, less for
  /// each hint.
  int get points {
    final letters = answer.replaceAll(' ', '').length;
    final base = 10 * letters - 8 * hints;
    final bonus = mistakes == 0 && hints == 0 ? 5 * letters : 0;
    return max(0, base + bonus);
  }
}

/// The rules of Spell It, with no drawing code.
///
/// A picture shows a word; spell it. Words get longer as you go: every 3
/// words moves up a size.
class SpellIt {
  SpellIt(this.language, {Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perTier = 3;

  /// Word sizes: 3 letters, 4, 5, 6, then 7 or more.
  static int tierOf(String word) => (word.replaceAll(' ', '').length - 3).clamp(0, 4);

  final SpellLanguage language;
  final Random _rng;
  final Set<String> _used = {};
  int wordsDone = 0;
  int perfect = 0;
  late SpellRound round;

  List<SpellWord> get words => language == SpellLanguage.english ? englishWords : malayWords;

  int get tier => min(4, wordsDone ~/ perTier);

  /// Picks a word of the current size that hasn't come up yet, stepping to
  /// nearby sizes if they've all been used.
  void next() {
    for (var spread = 0; spread <= 4; spread++) {
      final pool = words.where((w) => !_used.contains(w.word) && (tierOf(w.word) - tier).abs() <= spread).toList();
      if (pool.isNotEmpty) {
        final w = pool[_rng.nextInt(pool.length)];
        _used.add(w.word);
        round = SpellRound(w);
        return;
      }
    }
    // Every word used: start the list over.
    _used.clear();
    next();
  }

  /// Records a finished word and returns its points.
  int finish() {
    wordsDone++;
    if (round.mistakes == 0 && round.hints == 0) perfect++;
    return round.points;
  }
}
