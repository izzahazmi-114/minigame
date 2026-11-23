import '../../../games/code_breaker/code_logic.dart';

class CodeLockConfig {
  const CodeLockConfig({required this.length, required this.symbols, required this.answer, required this.feedback, required this.clue});
  final int length;

  /// How many symbols each wheel has (10 for digits).
  final int symbols;
  final List<int> answer;

  /// When true, each wrong try shows Code Breaker–style pins.
  final bool feedback;
  final String clue;
}

/// A lock of turning wheels.
class CodeLock {
  CodeLock(this.config) : digits = List.filled(config.length, 0);

  final CodeLockConfig config;
  final List<int> digits;

  /// Earlier tries and their scores (only with feedback).
  final List<(List<int>, CodeScore)> history = [];
  bool open = false;

  void set(int i, int v) => digits[i] = v % config.symbols;

  void spin(int i, int by) => digits[i] = (digits[i] + by) % config.symbols;

  /// Tries the code. With feedback, returns its score; otherwise null.
  CodeScore? submit() {
    final guess = [...digits];
    open = _same(guess, config.answer);
    if (!config.feedback) return null;
    final s = scoreGuess(guess, config.answer);
    history.add((guess, s));
    return s;
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
