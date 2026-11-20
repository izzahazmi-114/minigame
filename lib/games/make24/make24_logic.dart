import 'dart:math';

/// An exact fraction, so 8 / 3 * 3 really is 8.
class Frac {
  Frac(int n, [int d = 1]) : this._norm(n, d);

  Frac._norm(int n, int d)
      : num = (d < 0 ? -n : n) ~/ _gcd(n.abs(), d.abs()),
        den = d.abs() ~/ _gcd(n.abs(), d.abs());

  final int num;
  final int den;

  static int _gcd(int a, int b) => b == 0 ? (a == 0 ? 1 : a) : _gcd(b, a % b);

  Frac operator +(Frac o) => Frac(num * o.den + o.num * den, den * o.den);
  Frac operator -(Frac o) => Frac(num * o.den - o.num * den, den * o.den);
  Frac operator *(Frac o) => Frac(num * o.num, den * o.den);
  Frac? divide(Frac o) => o.num == 0 ? null : Frac(num * o.den, den * o.num);

  bool get isWhole => den == 1;
  bool equals(int v) => den == 1 && num == v;

  @override
  bool operator ==(Object other) => other is Frac && other.num == num && other.den == den;

  @override
  int get hashCode => Object.hash(num, den);

  @override
  String toString() => den == 1 ? '$num' : '$num/$den';
}

enum Op { add, sub, mul, div }

extension OpSymbol on Op {
  String get symbol => switch (this) { Op.add => '+', Op.sub => '−', Op.mul => '×', Op.div => '÷' };

  Frac? apply(Frac a, Frac b) => switch (this) {
    Op.add => a + b,
    Op.sub => a - b,
    Op.mul => a * b,
    Op.div => a.divide(b),
  };
}

/// One card on the table: its value and how it was made.
class Card24 {
  Card24(this.value, this.label);
  final Frac value;
  final String label;
}

/// The rules of Make 24, with no drawing code.
///
/// Four numbers. Pick two and an operation to combine them into one, until
/// a single number is left. Make it 24.
class Make24 {
  Make24(List<int> numbers) : start = List.unmodifiable(numbers) {
    reset();
  }

  final List<int> start;
  final List<Card24> cards = [];
  final List<List<Card24>> _history = [];

  void reset() {
    cards
      ..clear()
      ..addAll([for (final n in start) Card24(Frac(n), '$n')]);
    _history.clear();
  }

  bool get won => cards.length == 1 && cards.first.value.equals(24);
  bool get stuck => cards.length == 1 && !won;

  /// Combines cards [a] and [b] with [op]. Returns false for division by
  /// zero.
  bool combine(int a, int b, Op op) {
    if (a == b) return false;
    final v = op.apply(cards[a].value, cards[b].value);
    if (v == null) return false;
    _history.add(List.of(cards));
    final made = Card24(v, '(${cards[a].label} ${op.symbol} ${cards[b].label})');
    final keep = [for (var i = 0; i < cards.length; i++) if (i != a && i != b) cards[i]]
      ..insert(min(a, b).clamp(0, cards.length - 2), made);
    cards
      ..clear()
      ..addAll(keep);
    return true;
  }

  bool undo() {
    if (_history.isEmpty) return false;
    cards
      ..clear()
      ..addAll(_history.removeLast());
    return true;
  }

  /// One way to make 24 from [numbers], as a readable expression, or null.
  static String? solve(List<int> numbers) => _solve([for (final n in numbers) Card24(Frac(n), '$n')]);

  static String? _solve(List<Card24> cs) {
    if (cs.length == 1) return cs.first.value.equals(24) ? cs.first.label : null;
    for (var i = 0; i < cs.length; i++) {
      for (var j = 0; j < cs.length; j++) {
        if (i == j) continue;
        for (final op in Op.values) {
          // Addition and multiplication don't care about order.
          if ((op == Op.add || op == Op.mul) && j < i) continue;
          final v = op.apply(cs[i].value, cs[j].value);
          if (v == null) continue;
          final rest = [for (var k = 0; k < cs.length; k++) if (k != i && k != j) cs[k]];
          final found = _solve([...rest, Card24(v, '(${cs[i].label} ${op.symbol} ${cs[j].label})')]);
          if (found != null) return found;
        }
      }
    }
    return null;
  }

  /// Four numbers from 1 to [maxValue] that can make 24.
  static List<int> deal(Random rng, {int maxValue = 10}) {
    while (true) {
      final nums = [for (var i = 0; i < 4; i++) 1 + rng.nextInt(maxValue)];
      if (solve(nums) != null) return nums;
    }
  }
}
