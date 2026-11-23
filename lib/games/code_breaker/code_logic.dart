import 'dart:math';

/// How a guess scores: [exact] pegs are the right colour in the right spot,
/// [near] are a right colour in the wrong spot.
class CodeScore {
  const CodeScore(this.exact, this.near);
  final int exact;
  final int near;

  @override
  bool operator ==(Object other) => other is CodeScore && other.exact == exact && other.near == near;

  @override
  int get hashCode => Object.hash(exact, near);

  @override
  String toString() => '($exact exact, $near near)';
}

/// Scores [guess] against [code]. Each code peg is matched at most once.
CodeScore scoreGuess(List<int> guess, List<int> code) {
  var exact = 0;
  final leftCode = <int, int>{};
  final leftGuess = <int, int>{};
  for (var i = 0; i < code.length; i++) {
    if (guess[i] == code[i]) {
      exact++;
    } else {
      leftCode[code[i]] = (leftCode[code[i]] ?? 0) + 1;
      leftGuess[guess[i]] = (leftGuess[guess[i]] ?? 0) + 1;
    }
  }
  var near = 0;
  leftGuess.forEach((c, n) => near += min(n, leftCode[c] ?? 0));
  return CodeScore(exact, near);
}

/// One level's settings.
class CodeRules {
  const CodeRules({required this.pegs, required this.colors, required this.tries, required this.repeats});
  final int pegs;
  final int colors;
  final int tries;

  /// Whether a colour can appear more than once in the code.
  final bool repeats;

  static CodeRules forLevel(int level) => switch (level) {
    1 || 2 => const CodeRules(pegs: 4, colors: 6, tries: 10, repeats: false),
    3 || 4 => const CodeRules(pegs: 4, colors: 6, tries: 10, repeats: true),
    5 || 6 => const CodeRules(pegs: 5, colors: 7, tries: 10, repeats: true),
    _ => const CodeRules(pegs: 5, colors: 7, tries: 8, repeats: true),
  };
}

enum CheckResult { notFull, ok, cracked, failed }

/// The rules of Code Breaker, with no drawing code.
///
/// The computer hides a code of coloured pegs. Guess it: after each guess
/// you learn how many pegs are exactly right and how many are the right
/// colour in the wrong spot. Crack it before you run out of tries.
class CodeBreaker {
  CodeBreaker({Random? rng}) : _rng = rng ?? Random() {
    newCode();
  }

  static const int startHearts = 3;

  final Random _rng;
  int level = 1;
  int hearts = startHearts;
  int cracked = 0;
  late CodeRules rules;
  late List<int> code;
  final List<List<int>> guesses = [];
  final List<CodeScore> scores = [];

  /// The row being filled: null for an empty slot.
  late List<int?> current;

  bool get finished => guesses.isNotEmpty && (scores.last.exact == rules.pegs || guesses.length >= rules.tries);
  bool get over => hearts <= 0;

  void newCode({List<int>? fixed}) {
    rules = CodeRules.forLevel(level);
    if (fixed != null) {
      code = fixed;
    } else if (rules.repeats) {
      code = [for (var i = 0; i < rules.pegs; i++) _rng.nextInt(rules.colors)];
    } else {
      code = ([for (var i = 0; i < rules.colors; i++) i]..shuffle(_rng)).take(rules.pegs).toList();
    }
    guesses.clear();
    scores.clear();
    current = List.filled(rules.pegs, null);
  }

  /// Puts [color] in the first empty slot.
  void addColor(int color) {
    if (finished) return;
    final i = current.indexOf(null);
    if (i >= 0) current[i] = color;
  }

  /// Empties slot [i].
  void clearSlot(int i) {
    if (!finished && i >= 0 && i < current.length) current[i] = null;
  }

  /// Empties the last filled slot.
  void backspace() {
    for (var i = current.length - 1; i >= 0; i--) {
      if (current[i] != null) {
        current[i] = null;
        return;
      }
    }
  }

  CheckResult check() {
    if (finished) return CheckResult.ok;
    if (current.contains(null)) return CheckResult.notFull;
    final guess = current.cast<int>().toList();
    final s = scoreGuess(guess, code);
    guesses.add(guess);
    scores.add(s);
    current = List.filled(rules.pegs, null);
    if (s.exact == rules.pegs) {
      cracked++;
      return CheckResult.cracked;
    }
    if (guesses.length >= rules.tries) {
      hearts--;
      return CheckResult.failed;
    }
    return CheckResult.ok;
  }

  /// Points for cracking it: more for tries left and for harder levels.
  int get points => 20 * (rules.tries - guesses.length + 1) + 50 * level;

  /// Moves on after a code is finished: up a level if it was cracked.
  void nextCode() {
    if (guesses.isNotEmpty && scores.last.exact == rules.pegs) level++;
    newCode();
  }
}
