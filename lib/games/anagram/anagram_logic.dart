import 'dart:math';

import '../../shared/common_words.dart';

enum AnagramResult { placed, wrong, solved, ignored }

/// The rules of Anagram Scramble, with no drawing code.
///
/// A word's letters come jumbled up. Put them back in order. Any real word
/// that uses every letter counts (so ACT is fine when the word was CAT).
/// Words get one letter longer every few solves.
class Anagram {
  Anagram({required this.isWord, Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perLength = 3;
  static const int minLength = 3;
  static const int maxLength = 8;

  final bool Function(String) isWord;
  final Random _rng;
  final Set<String> _used = {};

  /// The word picked (one right answer; others may also be fine).
  late String word;

  /// The jumbled letters on the table.
  List<String> tiles = [];

  /// Which tiles have been placed, in order.
  final List<int> placed = [];

  /// Letters at the start that were given by hints (can't be taken back).
  int hinted = 0;
  int solved = 0;
  int mistakes = 0;

  int get length => min(maxLength, minLength + solved ~/ perLength);

  String get guess => placed.map((i) => tiles[i]).join();
  bool isPlaced(int tile) => placed.contains(tile);

  void next() {
    final pool = commonWordsOfLength(length).where((w) => !_used.contains(w)).toList();
    if (pool.isEmpty) _used.clear();
    final from = pool.isEmpty ? commonWordsOfLength(length) : pool;
    word = from[_rng.nextInt(from.length)];
    _used.add(word);
    tiles = scramble(word);
    placed.clear();
    hinted = 0;
  }

  /// Jumbles [w] so it doesn't read as itself, or as any other real word.
  List<String> scramble(String w) {
    final letters = w.split('');
    for (var i = 0; i < 40; i++) {
      letters.shuffle(_rng);
      final s = letters.join();
      if (s != w && !isWord(s)) return letters;
    }
    // Every order is a word (rare, with all-same letters): just reverse it.
    return w.split('').reversed.toList();
  }

  /// Taps tile [i]: places it, or takes it back if already placed.
  AnagramResult tap(int i) {
    if (i < 0 || i >= tiles.length) return AnagramResult.ignored;
    final at = placed.indexOf(i);
    if (at >= 0) {
      // Take back this tile and everything after it (not hinted ones).
      if (at < hinted) return AnagramResult.ignored;
      placed.removeRange(at, placed.length);
      return AnagramResult.placed;
    }
    placed.add(i);
    if (placed.length < tiles.length) return AnagramResult.placed;
    final g = guess;
    if (g == word || isWord(g)) {
      solved++;
      return AnagramResult.solved;
    }
    mistakes++;
    return AnagramResult.wrong;
  }

  /// Places the first free tile showing [letter] (for a real keyboard).
  AnagramResult typeLetter(String letter) {
    for (var i = 0; i < tiles.length; i++) {
      if (!isPlaced(i) && tiles[i] == letter) return tap(i);
    }
    return AnagramResult.ignored;
  }

  /// Takes back the last placed tile.
  void backspace() {
    if (placed.length > hinted) placed.removeLast();
  }

  /// Clears everything except hinted letters.
  void clear() => placed.removeRange(hinted, placed.length);

  void shuffle() {
    if (placed.isNotEmpty) return;
    tiles = scramble(word);
  }

  /// Puts the next letter of [word] in place. Returns true if that solved it.
  bool hint() {
    // Undo anything that doesn't match the word so far.
    var keep = 0;
    while (keep < placed.length && tiles[placed[keep]] == word[keep]) {
      keep++;
    }
    placed.removeRange(keep, placed.length);
    if (keep >= word.length) return true;
    final want = word[keep];
    for (var i = 0; i < tiles.length; i++) {
      if (!isPlaced(i) && tiles[i] == want) {
        placed.add(i);
        break;
      }
    }
    hinted = placed.length;
    if (placed.length == word.length) {
      solved++;
      return true;
    }
    return false;
  }

  /// Points for a solve: 10 per letter, less 10 per hinted letter.
  int get points => max(5, 10 * word.length - 10 * hinted);
}
