import 'dart:math';

import '../../shared/common_words.dart';

/// One word in the chain and who played it (0 = you, 1 = computer).
class ChainLink {
  const ChainLink(this.word, this.who);
  final String word;
  final int who;
}

enum ChainResult { ok, tooShort, wrongLetter, used, notAWord }

/// The rules of Word Chain, with no drawing code.
///
/// You and the computer take turns. Each word must start with the last
/// letter of the word before it, be a real word of 3+ letters, and not have
/// been used yet. Run out of time (or ideas) and you lose a heart. Whoever
/// still has hearts left wins.
class WordChain {
  WordChain({required this.isWord, Random? rng}) : _rng = rng ?? Random() {
    letter = freshLetter();
  }

  static const int startHearts = 3;
  static const double turnTime = 15;

  /// Letters a fresh chain can start on (no x, q, z...).
  static const String startLetters = 'abcdefghlmnprstw';

  final bool Function(String) isWord;
  final Random _rng;
  final List<ChainLink> chain = [];
  final Set<String> used = {};
  final List<int> hearts = [startHearts, startHearts];

  /// The letter the next word must start with.
  late String letter;

  /// Whose turn it is: 0 = you, 1 = computer.
  int turn = 0;

  bool get over => hearts.any((h) => h <= 0);

  /// 0 if you won, 1 if the computer did, null while playing.
  int? get winner => !over ? null : (hearts[0] > 0 ? 0 : 1);

  String freshLetter() => startLetters[_rng.nextInt(startLetters.length)];

  /// Checks [word] for the current player without playing it.
  ChainResult check(String word) {
    final w = word.toLowerCase();
    if (w.length < 3) return ChainResult.tooShort;
    if (!w.startsWith(letter)) return ChainResult.wrongLetter;
    if (used.contains(w)) return ChainResult.used;
    if (!isWord(w)) return ChainResult.notAWord;
    return ChainResult.ok;
  }

  /// Plays [word] for whoever's turn it is.
  ChainResult play(String word) {
    final r = check(word);
    if (r != ChainResult.ok) return r;
    final w = word.toLowerCase();
    chain.add(ChainLink(w, turn));
    used.add(w);
    letter = w[w.length - 1];
    turn = 1 - turn;
    return r;
  }

  /// The current player gives up (ran out of time): they lose a heart, and
  /// the other player starts a fresh chain.
  void fail() {
    hearts[turn]--;
    letter = freshLetter();
    turn = 1 - turn;
  }

  /// How likely the computer is to get stuck right now. It gets more
  /// likely as the chain grows, and on awkward letters.
  double get botStuckChance {
    final awkward = 'qxzyjkuv'.contains(letter) ? 0.2 : 0.0;
    return min(0.45, 0.05 + 0.012 * chain.length + awkward);
  }

  /// The word the computer will play, or null if it gets stuck.
  String? botPick() {
    final options = commonWordsFor(letter).where((w) => !used.contains(w)).toList();
    if (options.isEmpty || _rng.nextDouble() < botStuckChance) return null;
    // Sometimes it picks a word ending in a tricky letter to trap you.
    final tricky = options.where((w) => 'xyzkq'.contains(w[w.length - 1])).toList();
    if (tricky.isNotEmpty && _rng.nextDouble() < 0.25) return tricky[_rng.nextInt(tricky.length)];
    return options[_rng.nextInt(options.length)];
  }

  /// Points for one of your words.
  static int pointsFor(String word) => 10 * word.length + 5 * max(0, word.length - 5);
}
