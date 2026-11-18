import 'dart:math';

/// How a finished glass went.
enum Rating { perfect, good, flat, frothy }

/// Something that happened during [TehTarik.step].
sealed class TarikEvent {
  const TarikEvent();
}

class Served extends TarikEvent {
  const Served(this.points, this.rating, this.foam);
  final int points;
  final Rating rating;
  final double foam;
}

class Overflowed extends TarikEvent {
  const Overflowed();
}

class WalkedOut extends TarikEvent {
  const WalkedOut();
}

/// One customer's order: how much foam they like and how long they'll wait.
class TarikOrder {
  TarikOrder(this.foamLow, this.foamHigh, this.patience) : patienceLeft = patience;

  final double foamLow;
  final double foamHigh;
  final double patience;
  double patienceLeft;
}

/// The rules of Teh Tarik Master, with no drawing code.
///
/// Hold to pour; holding also pulls the mug higher. A higher pull whips
/// more foam into the tea, but the stream starts to sway and can miss the
/// glass. Let go when the glass is full (90–100%) to serve. Overfill it, or
/// keep a customer waiting too long, and you get a strike. Three strikes and
/// the stall closes.
class TehTarik {
  TehTarik({Random? rng}) : _rng = rng ?? Random() {
    newGame();
  }

  static const double riseSpeed = 0.7;
  static const double dropSpeed = 2.5;
  static const double pourRate = 0.25;
  static const double serveLevel = 0.9;
  static const double mouthHalfWidth = 26;
  static const int maxStrikes = 3;

  final Random _rng;

  /// Pull height, 0 (low) to 1 (arm fully up).
  double height = 0;
  bool holding = false;
  double tea = 0;
  double foam = 0;
  double spilled = 0;
  double time = 0;
  int served = 0;
  int strikes = 0;
  late TarikOrder order;

  double get fill => tea + foam;
  double get foamFraction => fill == 0 ? 0 : foam / fill;
  bool get over => strikes >= maxStrikes;

  /// How far the stream is pushed sideways, in pixels at the glass mouth.
  double get sway {
    final amp = max(0.0, height - 0.45) * 70;
    return amp * (sin(time * 5.3) + 0.6 * sin(time * 8.7 + 1)) / 1.6;
  }

  bool get pouring => holding && !over;
  bool get spilling => pouring && sway.abs() > mouthHalfWidth;

  /// Share of each pour that turns to foam at the current height.
  double get foamRate => (0.05 + 0.8 * pow(height, 1.4)).clamp(0.0, 0.85);

  void newGame() {
    served = 0;
    strikes = 0;
    _nextOrder();
  }

  void _nextOrder() {
    tea = 0;
    foam = 0;
    spilled = 0;
    height = 0;
    final level = min(served, 12);
    final center = 0.25 + level * 0.025 + (_rng.nextDouble() - 0.5) * 0.1;
    final half = max(0.05, 0.1 - level * 0.004);
    order = TarikOrder(
      (center - half).clamp(0.05, 0.9),
      (center + half).clamp(0.1, 0.95),
      max(9.0, 16.0 - served * 0.5),
    );
  }

  void press() => holding = true;

  /// Letting go stops pouring; a full enough glass is served right away.
  TarikEvent? release() {
    holding = false;
    if (over || fill < serveLevel) return null;
    return _serve();
  }

  Served _serve() {
    final f = foamFraction;
    final o = order;
    final Rating rating;
    var points = 10;
    if (f >= o.foamLow && f <= o.foamHigh) {
      rating = Rating.perfect;
      points += 15;
    } else if (f >= o.foamLow - 0.08 && f <= o.foamHigh + 0.08) {
      rating = Rating.good;
      points += 5;
    } else {
      rating = f < o.foamLow ? Rating.flat : Rating.frothy;
    }
    points += o.patienceLeft.ceil();
    points = max(1, points - (spilled * 20).round());
    served++;
    _nextOrder();
    return Served(points, rating, f);
  }

  List<TarikEvent> step(double dt) {
    final events = <TarikEvent>[];
    if (over) return events;
    time += dt;
    height = holding ? min(1.0, height + riseSpeed * dt) : max(0.0, height - dropSpeed * dt);

    if (pouring) {
      final amount = pourRate * dt;
      if (spilling) {
        spilled += amount;
      } else {
        foam += amount * foamRate;
        tea += amount * (1 - foamRate);
      }
      if (fill > 1.0) {
        strikes++;
        holding = false;
        events.add(const Overflowed());
        if (!over) _nextOrder();
        return events;
      }
    }

    order.patienceLeft -= dt;
    if (order.patienceLeft <= 0) {
      strikes++;
      holding = false;
      events.add(const WalkedOut());
      if (!over) _nextOrder();
    }
    return events;
  }
}
