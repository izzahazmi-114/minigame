// The rules of Matchstick Puzzle, with no drawing code.
//
// An equation like `6+4=4` is built from matchsticks: digits use the seven
// segments of a digital clock, `+` is a flat and an upright stick, `-` is a
// flat stick, and `=` is fixed. Move the given number of sticks to make the
// sum true.

/// Seven segments, in this order: top, top right, bottom right, bottom,
/// bottom left, top left, middle.
const int segA = 1, segB = 2, segC = 4, segD = 8, segE = 16, segF = 32, segG = 64;

const Map<int, int> digitMasks = {
  0: segA | segB | segC | segD | segE | segF,
  1: segB | segC,
  2: segA | segB | segG | segE | segD,
  3: segA | segB | segG | segC | segD,
  4: segF | segG | segB | segC,
  5: segA | segF | segG | segC | segD,
  6: segA | segF | segG | segE | segD | segC,
  7: segA | segB | segC,
  8: segA | segB | segC | segD | segE | segF | segG,
  9: segA | segB | segC | segD | segF | segG,
};

final Map<int, int> _maskToDigit = {for (final e in digitMasks.entries) e.value: e.key};

/// Operator sticks: flat (minus) and upright (turns it into plus).
const int opFlat = 1, opUp = 2;

enum SlotKind { digit, op, equals }

class Slot {
  Slot(this.kind, this.mask);
  final SlotKind kind;
  int mask;

  int get segments => switch (kind) { SlotKind.digit => 7, SlotKind.op => 2, SlotKind.equals => 0 };
  bool has(int seg) => mask & (1 << seg) != 0;
  int get sticks => _bits(mask);

  Slot copy() => Slot(kind, mask);
}

int _bits(int m) {
  var n = 0;
  for (var x = m; x != 0; x &= x - 1) {
    n++;
  }
  return n;
}

/// A stick's place: which slot, which segment.
typedef StickPos = (int slot, int seg);

class MatchEquation {
  MatchEquation(this.slots);

  /// Builds an equation from text such as `6+4=4` or `12-3=9`.
  factory MatchEquation.parse(String s) {
    final slots = <Slot>[];
    for (final ch in s.split('')) {
      switch (ch) {
        case '+':
          slots.add(Slot(SlotKind.op, opFlat | opUp));
        case '-':
          slots.add(Slot(SlotKind.op, opFlat));
        case '=':
          slots.add(Slot(SlotKind.equals, 0));
        default:
          slots.add(Slot(SlotKind.digit, digitMasks[int.parse(ch)]!));
      }
    }
    return MatchEquation(slots);
  }

  final List<Slot> slots;

  MatchEquation copy() => MatchEquation([for (final s in slots) s.copy()]);

  /// The equation as text, with `?` for a symbol that isn't valid.
  String get text => slots.map(_symbol).join();

  static String _symbol(Slot s) => switch (s.kind) {
        SlotKind.equals => '=',
        SlotKind.op => s.mask == (opFlat | opUp) ? '+' : (s.mask == opFlat ? '-' : '?'),
        SlotKind.digit => '${_maskToDigit[s.mask] ?? '?'}',
      };

  bool get valid => !text.contains('?');

  /// True if every symbol is real and the sum works out.
  bool get isTrue {
    if (!valid) return false;
    final t = text;
    final m = RegExp(r'^(\d+)([+-])(\d+)=(\d+)$').firstMatch(t);
    if (m == null) return false;
    final a = int.parse(m[1]!), b = int.parse(m[3]!), c = int.parse(m[4]!);
    return (m[2] == '+' ? a + b : a - b) == c;
  }

  int get totalSticks => slots.fold(0, (n, s) => n + s.sticks);

  bool hasStick(StickPos p) => slots[p.$1].has(p.$2);

  List<StickPos> get sticks => [
        for (var i = 0; i < slots.length; i++)
          for (var s = 0; s < slots[i].segments; s++)
            if (slots[i].has(s)) (i, s),
      ];

  List<StickPos> get gaps => [
        for (var i = 0; i < slots.length; i++)
          for (var s = 0; s < slots[i].segments; s++)
            if (!slots[i].has(s)) (i, s),
      ];

  void remove(StickPos p) => slots[p.$1].mask &= ~(1 << p.$2);
  void add(StickPos p) => slots[p.$1].mask |= 1 << p.$2;

  /// Every true equation reachable by moving exactly [moves] sticks.
  Set<String> solutions(int moves) {
    final found = <String>{};
    void search(MatchEquation e, int left) {
      if (left == 0) {
        if (e.isTrue) found.add(e.text);
        return;
      }
      for (final from in e.sticks) {
        for (final to in e.gaps) {
          if (to == from) continue;
          final next = e.copy()
            ..remove(from)
            ..add(to);
          search(next, left - 1);
        }
      }
    }

    search(this, moves);
    found.remove(text); // Putting a stick back where it was isn't a solution.
    return found;
  }
}

/// One way to solve [start] in [moves] moves, as (from, to) pairs, or null.
List<(StickPos, StickPos)>? solutionPath(MatchEquation start, int moves) {
  List<(StickPos, StickPos)>? search(MatchEquation e, int left) {
    if (left == 0) return e.isTrue && e.text != start.text ? [] : null;
    for (final from in e.sticks) {
      for (final to in e.gaps) {
        if (to == from) continue;
        final next = e.copy()
          ..remove(from)
          ..add(to);
        final rest = search(next, left - 1);
        if (rest != null) return [(from, to), ...rest];
      }
    }
    return null;
  }

  return search(start, moves);
}

class MatchPuzzle {
  const MatchPuzzle(this.start, this.moves);
  final String start;
  final int moves;
}

/// The puzzles in order. Every one starts false and can be fixed by moving
/// exactly [MatchPuzzle.moves] sticks (the tests check this).
const List<MatchPuzzle> matchPuzzles = [
  // Move one stick.
  MatchPuzzle('6+4=4', 1),
  MatchPuzzle('5+7=2', 1),
  MatchPuzzle('3+3=8', 1),
  MatchPuzzle('2+3=3', 1),
  MatchPuzzle('7+1=0', 1),
  MatchPuzzle('9-1=5', 1),
  MatchPuzzle('8+2=0', 1),
  MatchPuzzle('4-1=2', 1),
  MatchPuzzle('9+3=5', 1),
  MatchPuzzle('6+5=0', 1),
  MatchPuzzle('7+5=1', 1),
  MatchPuzzle('5+8=9', 1),
  MatchPuzzle('8-3=0', 1),
  MatchPuzzle('0+8=0', 1),
  MatchPuzzle('1+8=7', 1),
  // Move two sticks.
  MatchPuzzle('2+2=6', 2),
  MatchPuzzle('2+3=2', 2),
  MatchPuzzle('9+4=6', 2),
  MatchPuzzle('8+9=2', 2),
  MatchPuzzle('2-8=6', 2),
  MatchPuzzle('5+8=2', 2),
  MatchPuzzle('4+0=9', 2),
  MatchPuzzle('9+7=2', 2),
  MatchPuzzle('4-6=6', 2),
  MatchPuzzle('2+8=8', 2),
  MatchPuzzle('9-9=2', 2),
  MatchPuzzle('2-8=0', 2),
];
