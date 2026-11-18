import 'dart:math';

/// A kind of fish. [strength] is how hard it pulls (0–1), [dashes] how often
/// it makes sudden runs, and [farBias] how much more likely it is on a long
/// cast.
enum Species {
  tilapia('Tilapia', 10, 0.35, 0.2, 40, -0.5),
  keli('Ikan Keli', 15, 0.45, 0.3, 30, 0),
  haruan('Ikan Haruan', 25, 0.6, 0.5, 18, 0.8),
  udangGalah('Udang Galah', 35, 0.5, 1.2, 12, 1.2),
  kelah('Ikan Kelah', 60, 0.8, 0.6, 5, 3),
  arowana('Arowana', 120, 0.95, 0.8, 1.5, 6);

  const Species(this.label, this.value, this.strength, this.dashes, this.weight, this.farBias);
  final String label;
  final int value;
  final double strength;
  final double dashes;

  /// How common it is, before the cast distance is taken into account.
  final double weight;
  final double farBias;
}

enum FishPhase { ready, charging, casting, waiting, bite, reeling }

sealed class FishEvent {
  const FishEvent();
}

class CastOut extends FishEvent {
  const CastOut(this.distance);
  final double distance;
}

class Bite extends FishEvent {
  const Bite();
}

class Hooked extends FishEvent {
  const Hooked(this.species);
  final Species species;
}

class TooEarly extends FishEvent {
  const TooEarly();
}

class MissedBite extends FishEvent {
  const MissedBite();
}

class Landed extends FishEvent {
  const Landed(this.species, this.kilos, this.points);
  final Species species;
  final double kilos;
  final int points;
}

class Snapped extends FishEvent {
  const Snapped();
}

class GotAway extends FishEvent {
  const GotAway();
}

class TimeUp extends FishEvent {
  const TimeUp();
}

/// The rules of Fishing Pond, with no drawing code.
///
///  1. Hold to charge your cast (the power swings up and down), release to
///     cast. Longer casts find rarer fish.
///  2. Wait. Little nibbles shake the float; strike on one and the fish is
///     scared off. When the float dips for real, press quickly to hook it.
///  3. Hold to reel. Holding raises the line tension, letting go lowers it,
///     and the fish tugs it about. Keep the tension in the safe zone to reel
///     fast; too high and the line snaps, too slack for too long and the
///     fish gets away.
/// Fish until the sun sets.
class FishingPond {
  FishingPond({Random? rng}) : _rng = rng ?? Random() {
    newGame();
  }

  static const double sessionLength = 90;
  static const double chargePeriod = 2.4;
  static const double castTime = 0.6;
  static const double biteWindow = 0.9;
  static const double safeLow = 0.3;
  static const double safeHigh = 0.8;
  static const double slackLimit = 1.5;
  static const double reelSpeed = 0.32;

  final Random _rng;
  FishPhase phase = FishPhase.ready;
  double timeLeft = sessionLength;
  bool holding = false;
  bool sessionOver = false;
  int caught = 0;

  double chargeTime = 0;
  double castDistance = 0;
  double _phaseTime = 0;
  double _waitFor = 0;

  /// Seconds left on the current nibble, if the float is twitching.
  double nibble = 0;
  double _nextNibble = 0;

  Species? fish;
  double tension = 0;
  double progress = 0;
  double slackTime = 0;
  double _dash = 0;
  double _swimPhase = 0;
  double _clock = 0;

  /// Charge from 0 to 1 and back while the button is held.
  double get charge {
    final t = (chargeTime % chargePeriod) / chargePeriod;
    return t < 0.5 ? t * 2 : 2 - t * 2;
  }

  bool get inSafeZone => tension >= safeLow && tension <= safeHigh;
  double get phaseTime => _phaseTime;

  /// How hard the hooked fish is pulling right now.
  double get pull {
    final f = fish;
    if (f == null) return 0;
    final tired = 1 - 0.5 * progress;
    final wave = 0.55 + 0.45 * sin(_clock * (2.2 + f.dashes) + _swimPhase);
    return f.strength * tired * wave + (_dash > 0 ? 0.7 * f.strength : 0);
  }

  void newGame() {
    phase = FishPhase.ready;
    timeLeft = sessionLength;
    holding = false;
    sessionOver = false;
    caught = 0;
    fish = null;
  }

  void _setPhase(FishPhase p) {
    phase = p;
    _phaseTime = 0;
  }

  void _startWaiting() {
    _setPhase(FishPhase.waiting);
    // Fish take a little longer to find a far float.
    _waitFor = 1.5 + _rng.nextDouble() * 2.5 + castDistance * 0.8;
    _nextNibble = 0.6 + _rng.nextDouble();
    nibble = 0;
  }

  /// Picks which fish bites, favouring rare ones on long casts.
  Species pickSpecies(double distance) {
    final weights = [for (final s in Species.values) max(0.1, s.weight * (1 + distance * s.farBias))];
    var roll = _rng.nextDouble() * weights.reduce((a, b) => a + b);
    for (var i = 0; i < weights.length; i++) {
      roll -= weights[i];
      if (roll <= 0) return Species.values[i];
    }
    return Species.values.first;
  }

  List<FishEvent> press() {
    holding = true;
    final events = <FishEvent>[];
    switch (phase) {
      case FishPhase.ready:
        if (sessionOver) break;
        chargeTime = 0;
        _setPhase(FishPhase.charging);
      case FishPhase.waiting:
        events.add(const TooEarly());
        _startWaiting();
        _waitFor += 1;
      case FishPhase.bite:
        fish = pickSpecies(castDistance);
        tension = 0.45;
        progress = 0;
        slackTime = 0;
        _dash = 0;
        _swimPhase = _rng.nextDouble() * pi * 2;
        _setPhase(FishPhase.reeling);
        events.add(Hooked(fish!));
      case FishPhase.charging || FishPhase.casting || FishPhase.reeling:
        break;
    }
    return events;
  }

  List<FishEvent> release() {
    holding = false;
    if (phase == FishPhase.charging) {
      castDistance = 0.15 + charge * 0.85;
      _setPhase(FishPhase.casting);
      return [CastOut(castDistance)];
    }
    return const [];
  }

  List<FishEvent> step(double dt) {
    final events = <FishEvent>[];
    if (sessionOver) return events;
    _phaseTime += dt;
    _clock += dt;
    timeLeft = max(0, timeLeft - dt);

    switch (phase) {
      case FishPhase.ready:
        break;
      case FishPhase.charging:
        chargeTime += dt;
      case FishPhase.casting:
        if (_phaseTime >= castTime) _startWaiting();
      case FishPhase.waiting:
        nibble = max(0, nibble - dt);
        _nextNibble -= dt;
        if (_nextNibble <= 0 && _phaseTime < _waitFor - 0.5) {
          nibble = 0.25;
          _nextNibble = 0.7 + _rng.nextDouble() * 1.2;
        }
        if (_phaseTime >= _waitFor) {
          nibble = 0;
          _setPhase(FishPhase.bite);
          events.add(const Bite());
        }
      case FishPhase.bite:
        if (_phaseTime >= biteWindow) {
          events.add(const MissedBite());
          _startWaiting();
        }
      case FishPhase.reeling:
        _reel(dt, events);
    }

    // The session ends at sunset, but a fish on the line can still be landed.
    final busy = phase == FishPhase.reeling || phase == FishPhase.bite;
    if (timeLeft <= 0 && !busy) {
      sessionOver = true;
      holding = false;
      _setPhase(FishPhase.ready);
      events.add(const TimeUp());
    }
    return events;
  }

  void _reel(double dt, List<FishEvent> events) {
    final f = fish!;
    if (_dash > 0) {
      _dash -= dt;
    } else if (_rng.nextDouble() < f.dashes * 0.35 * dt) {
      _dash = 0.4 + _rng.nextDouble() * 0.4;
    }
    final p = pull;
    if (holding) {
      tension += (0.4 + p * 0.7) * dt;
      progress += reelSpeed * dt * (inSafeZone ? 1 : 0.35);
    } else {
      tension -= (1.0 - p * 0.4) * dt;
      progress -= p * 0.03 * dt;
    }
    tension = max(0, tension);
    progress = progress.clamp(0, 1);

    if (tension >= 1) {
      fish = null;
      events.add(const Snapped());
      _setPhase(FishPhase.ready);
      return;
    }
    slackTime = tension < 0.05 ? slackTime + dt : 0;
    if (slackTime >= slackLimit) {
      fish = null;
      events.add(const GotAway());
      _setPhase(FishPhase.ready);
      return;
    }
    if (progress >= 1) {
      final kilos = (0.4 + _rng.nextDouble() * 0.8) * (1 + f.index * 0.8);
      final points = (f.value * (0.8 + _rng.nextDouble() * 0.6)).round();
      caught++;
      fish = null;
      events.add(Landed(f, double.parse(kilos.toStringAsFixed(1)), points));
      _setPhase(FishPhase.ready);
    }
  }
}
