import 'dart:math';

/// Malaysian money in use today, in sen: coins 5–50 sen, notes RM1–RM100.
const List<int> allMoney = [5, 10, 20, 50, 100, 500, 1000, 2000, 5000, 10000];

bool isNote(int sen) => sen >= 100;

/// Writes [sen] as ringgit: `RM 10` for whole ringgit, else `RM 3.70`.
String rm(int sen) {
  final ringgit = sen ~/ 100, cents = sen % 100;
  return cents == 0 ? 'RM $ringgit' : 'RM $ringgit.${cents.toString().padLeft(2, '0')}';
}

/// One customer: what they buy, and the note they pay with when they want
/// change. [target] is what you put on the counter.
class Customer {
  const Customer(this.prices, {this.paidWith});

  final List<int> prices;
  final int? paidWith;

  int get total => prices.fold(0, (a, b) => a + b);
  bool get wantsChange => paidWith != null;
  int get target => paidWith == null ? total : paidWith! - total;
}

/// The rules of Kira Duit, with no drawing code. Amounts are in sen.
///
/// Customers come one at a time. Levels 1–3: put the exact price on the
/// counter. Levels 4–8: the customer pays with a note; give the change.
/// Each customer has a timer; if it runs out they walk off and you lose
/// one of three lives. Every 4 customers served the level goes up.
class KiraDuit {
  KiraDuit({Random? rng}) : _rng = rng ?? Random() {
    next();
  }

  static const int perLevel = 4;
  static const int maxLevel = 8;
  static const int startLives = 3;

  /// The most pieces the counter holds.
  static const int maxCounter = 20;

  final Random _rng;
  int served = 0;
  int tepat = 0;
  int lives = startLives;
  late Customer customer;
  final List<int> counter = [];

  /// Whether the last customer served was paid with the fewest pieces.
  bool lastTepat = false;

  int get level => min(maxLevel, 1 + served ~/ perLevel);
  bool get over => lives <= 0;
  int get counterTotal => counter.fold(0, (a, b) => a + b);
  bool get tooMuch => counterTotal > customer.target;

  /// Seconds a customer waits: 25 at level 1, 14.5 at level 8.
  static double customerTime(int level) => 25 - 1.5 * (level - 1);

  /// The money in the tray at [level].
  static List<int> trayFor(int level) => switch (level) {
        1 => const [100, 500],
        2 => const [10, 20, 50, 100, 500],
        3 => const [5, 10, 20, 50, 100, 500, 1000],
        _ => allMoney,
      };

  /// The fewest pieces from [tray] that make [sen], largest first. Greedy
  /// is exact for Malaysian coins and notes.
  static List<int> fewestWay(int sen, List<int> tray) {
    final out = <int>[];
    var left = sen;
    for (final piece in [...tray]..sort((a, b) => b - a)) {
      while (left >= piece) {
        out.add(piece);
        left -= piece;
      }
    }
    return out;
  }

  static int fewestPieces(int sen, List<int> tray) => fewestWay(sen, tray).length;

  Customer make(int level) {
    int price(int lo, int hi) => 5 * (lo + _rng.nextInt(hi - lo + 1));
    int smallestAbove(int total, List<int> notes) => notes.firstWhere((n) => n > total);
    switch (level) {
      case 1:
        return Customer([100 * (1 + _rng.nextInt(9))]);
      case 2:
        return Customer([10 * (1 + _rng.nextInt(99))]);
      case 3:
        return Customer([price(1, 399)]);
      case 4 || 5:
        final p = price(1, 999);
        return Customer([p], paidWith: smallestAbove(p, const [100, 500, 1000, 2000, 5000]));
      case 6 || 7:
        final ps = [price(20, 599), price(20, 599)];
        return Customer(ps, paidWith: smallestAbove(ps[0] + ps[1], const [2000, 5000, 10000]));
      default:
        final ps = [price(20, 599), price(20, 599), price(20, 599)];
        return Customer(ps, paidWith: smallestAbove(ps.fold(0, (a, b) => a + b), const [5000, 10000]));
    }
  }

  /// Puts one [sen] piece on the counter. Returns true when the counter now
  /// equals the target. Money not in this level's tray, or past
  /// [maxCounter] pieces, is ignored.
  bool put(int sen) {
    if (!trayFor(level).contains(sen) || counter.length >= maxCounter) return false;
    counter.add(sen);
    return counterTotal == customer.target;
  }

  /// Takes piece [index] back off the counter. Returns true when the
  /// counter now equals the target (after paying too much).
  bool take(int index) {
    if (index < 0 || index >= counter.length) return false;
    counter.removeAt(index);
    return counterTotal == customer.target;
  }

  void clear() => counter.clear();

  /// The customer is served (the counter equals the target). Returns the
  /// points: 10 × level, whole seconds left, and 5 for the fewest pieces.
  int serve(double secondsLeft) {
    final points = 10 * level;
    lastTepat = counter.length == fewestPieces(customer.target, trayFor(level));
    served++;
    if (lastTepat) tepat++;
    return points + secondsLeft.floor() + (lastTepat ? 5 : 0);
  }

  /// The customer waited too long.
  void walkOff() {
    if (lives > 0) lives--;
  }

  /// The next customer, with a clear counter.
  void next() {
    customer = make(level);
    counter.clear();
  }
}
