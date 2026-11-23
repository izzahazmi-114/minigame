/// Something on screen with a word you type to hit it.
mixin Typeable {
  String get word;

  /// How many letters of [word] have been typed.
  int typed = 0;

  bool get finished => typed >= word.length;
}

enum TypeHit { miss, progress, done }

/// Typing-shooter targeting: the first letter you type locks onto a target
/// whose word starts with it (the most urgent one), then the rest of your
/// letters go to that target until it's done.
class TargetTyper<T extends Typeable> {
  TargetTyper({required this.urgency});

  /// Bigger is more urgent (for example, closer to the bottom).
  final double Function(T target) urgency;

  T? locked;
  int misses = 0;
  int letters = 0;

  /// Types [letter] at [targets]. Returns what happened and the target hit.
  (TypeHit, T?) type(Iterable<T> targets, String letter) {
    final c = letter.toLowerCase();
    var t = locked;
    if (t != null && !targets.contains(t)) t = locked = null;
    if (t == null) {
      final options = targets.where((x) => !x.finished && x.typed == 0 && x.word.startsWith(c)).toList()
        ..sort((a, b) => urgency(b).compareTo(urgency(a)));
      if (options.isEmpty) {
        misses++;
        return (TypeHit.miss, null);
      }
      t = locked = options.first;
    }
    if (t.word[t.typed] != c) {
      misses++;
      return (TypeHit.miss, t);
    }
    t.typed++;
    letters++;
    if (t.finished) {
      locked = null;
      return (TypeHit.done, t);
    }
    return (TypeHit.progress, t);
  }

  /// Call when [target] leaves the screen.
  void forget(T target) {
    if (identical(locked, target)) locked = null;
  }

  /// Picks a word from [pool] whose first letter no target on screen uses,
  /// so every first letter points at just one target.
  static String pickWord(List<String> pool, Iterable<Typeable> onScreen, int Function(int max) rand) {
    final taken = {for (final t in onScreen) t.word[0]};
    final free = pool.where((w) => !taken.contains(w[0])).toList();
    final from = free.isEmpty ? pool : free;
    return from[rand(from.length)];
  }
}
