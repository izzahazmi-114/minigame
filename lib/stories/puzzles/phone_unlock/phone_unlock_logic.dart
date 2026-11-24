import 'dart:ui';

class PhoneUnlockConfig {
  const PhoneUnlockConfig({required this.pattern, required this.smudge, required this.tip});

  /// The dots in order, 0–8, numbered row by row from the top left.
  final List<int> pattern;

  /// Dots the greasy smudge on the screen passes through, in order.
  final List<int> smudge;
  final String tip;
}

/// A 3×3 pattern lock. Dots can't be used twice.
class PatternLock {
  PatternLock(this.config);

  final PhoneUnlockConfig config;
  final List<int> path = [];
  bool open = false;

  static const double spacing = 90;
  static const double hitRadius = 32;

  /// Where dot [i] sits in the 420×600 puzzle world.
  static Offset dotCenter(int i) => Offset(((i % 3) - 1) * spacing, 40 + ((i ~/ 3) - 1) * spacing);

  static int? dotAt(Offset p) {
    for (var i = 0; i < 9; i++) {
      if ((p - dotCenter(i)).distance <= hitRadius) return i;
    }
    return null;
  }

  bool add(int dot) {
    if (dot < 0 || dot > 8 || path.contains(dot)) return false;
    path.add(dot);
    return true;
  }

  void clear() => path.clear();

  /// True only for exactly the pattern; otherwise the path clears.
  bool submit() {
    final p = config.pattern;
    open = path.length == p.length && [for (var i = 0; i < p.length; i++) path[i] == p[i]].every((x) => x);
    if (!open) clear();
    return open;
  }
}
