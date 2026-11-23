import 'dart:math';

import '../../shared/common_words.dart';

/// How a letter in a guess compares with the hidden word.
enum Mark { absent, present, correct }

/// Marks [guess] against [answer]: correct letters first, then letters that
/// are in the word but somewhere else, never counting a letter more times
/// than the answer has it.
List<Mark> markGuess(String guess, String answer) {
  final marks = List.filled(guess.length, Mark.absent);
  final left = <String, int>{};
  for (var i = 0; i < answer.length; i++) {
    if (guess[i] == answer[i]) {
      marks[i] = Mark.correct;
    } else {
      left[answer[i]] = (left[answer[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < guess.length; i++) {
    if (marks[i] == Mark.correct) continue;
    final n = left[guess[i]] ?? 0;
    if (n > 0) {
      marks[i] = Mark.present;
      left[guess[i]] = n - 1;
    }
  }
  return marks;
}

enum GuessResult { tooShort, notAWord, ok, solved, failed }

/// The rules of Word Guess, with no drawing code.
///
/// Find the hidden 5-letter word in 6 guesses. After each guess, letters in
/// the right spot turn green, letters elsewhere in the word turn orange.
class WordGuess {
  WordGuess({required this.isWord, Random? rng, String? answer}) : _rng = rng ?? Random() {
    newWord(answer);
  }

  static const int length = 5;
  static const int tries = 6;

  /// Answers are everyday words so they're fair to guess.
  static final List<String> answers = commonWordsOfLength(length);

  final bool Function(String) isWord;
  final Random _rng;
  final Set<String> _used = {};

  late String answer;
  final List<String> guesses = [];
  final List<List<Mark>> marks = [];
  String current = '';
  int solved = 0;
  int streak = 0;

  bool get finished => guesses.isNotEmpty && (guesses.last == answer || guesses.length >= tries);
  bool get won => guesses.isNotEmpty && guesses.last == answer;

  void newWord([String? fixed]) {
    if (_used.length >= answers.length) _used.clear();
    var w = fixed ?? answers[_rng.nextInt(answers.length)];
    for (var i = 0; fixed == null && i < 50 && _used.contains(w); i++) {
      w = answers[_rng.nextInt(answers.length)];
    }
    _used.add(w);
    answer = w;
    guesses.clear();
    marks.clear();
    current = '';
  }

  void typeLetter(String c) {
    if (finished || current.length >= length) return;
    current += c.toLowerCase();
  }

  void backspace() {
    if (current.isNotEmpty) current = current.substring(0, current.length - 1);
  }

  GuessResult submit() {
    if (finished) return GuessResult.ok;
    if (current.length < length) return GuessResult.tooShort;
    if (current != answer && !isWord(current)) return GuessResult.notAWord;
    guesses.add(current);
    marks.add(markGuess(current, answer));
    current = '';
    if (won) {
      solved++;
      streak++;
      return GuessResult.solved;
    }
    if (guesses.length >= tries) {
      streak = 0;
      return GuessResult.failed;
    }
    return GuessResult.ok;
  }

  /// Points for solving: more for fewer guesses, plus a streak bonus.
  int get points => (tries + 1 - guesses.length) * 20 + 10 * min(streak - 1, 5);

  /// The best thing known about [letter] so far, for colouring the keyboard.
  Mark? keyMark(String letter) {
    Mark? best;
    for (var g = 0; g < guesses.length; g++) {
      for (var i = 0; i < length; i++) {
        if (guesses[g][i] != letter) continue;
        final m = marks[g][i];
        if (best == null || m.index > best.index) best = m;
      }
    }
    return best;
  }
}
