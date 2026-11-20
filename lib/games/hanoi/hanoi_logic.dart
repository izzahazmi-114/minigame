/// The rules of the Tower of Hanoi, with no drawing code.
///
/// Discs are numbered by size, 1 the smallest. All start on the first peg;
/// move them all to the last peg, one at a time, never placing a disc on a
/// smaller one.
class Hanoi {
  Hanoi(this.discs) : pegs = [List.generate(discs, (i) => discs - i), [], []];

  final int discs;

  /// Each peg's discs from bottom to top.
  final List<List<int>> pegs;
  int moves = 0;

  int get optimal => (1 << discs) - 1;
  bool get solved => pegs[2].length == discs;

  int? top(int peg) => pegs[peg].isEmpty ? null : pegs[peg].last;

  bool canMove(int from, int to) {
    if (from == to) return false;
    final d = top(from);
    if (d == null) return false;
    final under = top(to);
    return under == null || under > d;
  }

  /// Moves the top disc. Returns false if the move isn't allowed.
  bool move(int from, int to) {
    if (!canMove(from, to)) return false;
    pegs[to].add(pegs[from].removeLast());
    moves++;
    return true;
  }

  /// The best next move from here, for hints, starting from wherever the
  /// discs are now.
  (int, int)? hint() {
    if (solved) return null;
    final where = <int, int>{
      for (var p = 0; p < 3; p++)
        for (final d in pegs[p]) d: p,
    };
    return _firstMove(where, discs, 2);
  }

  /// The first move needed to gather discs 1..[d] onto peg [to]: if disc
  /// d is elsewhere, the smaller discs must first gather on the spare peg.
  static (int, int)? _firstMove(Map<int, int> where, int d, int to) {
    if (d == 0) return null;
    final from = where[d]!;
    if (from == to) return _firstMove(where, d - 1, to);
    final spare = 3 - from - to;
    return _firstMove(where, d - 1, spare) ?? (from, to);
  }

  /// Discs for [level] (1-based): 3 discs, then one more each level.
  static int discsFor(int level) => (level + 2).clamp(3, 8);
}
