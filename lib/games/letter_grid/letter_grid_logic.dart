import 'dart:math';

import '../../shared/common_words.dart';
import '../../shared/dictionary.dart';

/// The 16 letter dice. 'Q' always comes with its 'U', shown as "Qu".
const letterDice = <String>[
  'AAEIOU',
  'AEEIOU',
  'AEIOOU',
  'EEIAOY',
  'RSTLNE',
  'RSTNDA',
  'LNRSTI',
  'TDHSRO',
  'CMPBDE',
  'GHLMNA',
  'BCFHPS',
  'KWVYFE',
  'MNPRSU',
  'DGLTCI',
  'HJKQXZ',
  'STRNEA',
];

/// A 4×4 grid of shaken letter dice. Words are made by joining touching dice
/// (sideways or diagonally), each die used once per word.
class LetterGrid {
  LetterGrid(this.faces) : size = sqrt(faces.length).round();

  /// Shakes every die into a random spot, showing a random face.
  factory LetterGrid.shake(Random rng) {
    final dice = List.of(letterDice)..shuffle(rng);
    return LetterGrid([for (final d in dice) d[rng.nextInt(d.length)]]);
  }

  /// Uppercase letters, one per die, row by row. 'Q' means "Qu".
  final List<String> faces;
  final int size;

  static const int minLength = 3;

  /// What die [i] spells: its letter, or "qu".
  String spell(int i) => faces[i] == 'Q' ? 'qu' : faces[i].toLowerCase();

  /// The label on die [i].
  String label(int i) => faces[i] == 'Q' ? 'Qu' : faces[i];

  bool touching(int a, int b) {
    if (a == b) return false;
    final (ra, ca) = (a ~/ size, a % size);
    final (rb, cb) = (b ~/ size, b % size);
    return (ra - rb).abs() <= 1 && (ca - cb).abs() <= 1;
  }

  /// True when [path] is a chain of touching, different dice.
  bool validPath(List<int> path) {
    if (path.toSet().length != path.length) return false;
    for (var i = 1; i < path.length; i++) {
      if (!touching(path[i - 1], path[i])) return false;
    }
    return path.every((i) => i >= 0 && i < faces.length);
  }

  String wordFor(List<int> path) => path.map(spell).join();

  /// Every word in [dict] the grid can make, with one path for each.
  Map<String, List<int>> findAll(Dictionary dict) {
    final out = <String, List<int>>{};
    final path = <int>[];
    void walk(int i, String sofar) {
      final word = sofar + spell(i);
      if (!dict.hasPrefix(word) && !dict.contains(word)) return;
      path.add(i);
      if (word.length >= minLength && !out.containsKey(word) && dict.contains(word)) out[word] = List.of(path);
      if (dict.hasPrefix(word)) {
        for (var j = 0; j < faces.length; j++) {
          if (!path.contains(j) && touching(i, j)) walk(j, word);
        }
      }
      path.removeLast();
    }

    for (var i = 0; i < faces.length; i++) {
      walk(i, '');
    }
    return out;
  }

  /// Points for a word of [length] letters.
  static int pointsFor(int length) => switch (length) {
    < minLength => 0,
    3 => 1,
    4 => 2,
    5 => 4,
    6 => 6,
    7 => 9,
    _ => 12,
  };
}

/// Shakes grids until one has at least [minCommon] everyday words in it, so
/// every round is playable.
(LetterGrid, Map<String, List<int>>) shakeGoodGrid(Random rng, Dictionary dict, {int minCommon = 10}) {
  final common = commonWords.toSet();
  late LetterGrid grid;
  late Map<String, List<int>> words;
  for (var tries = 0; tries < 60; tries++) {
    grid = LetterGrid.shake(rng);
    words = grid.findAll(dict);
    if (words.keys.where(common.contains).length >= minCommon) break;
  }
  return (grid, words);
}
