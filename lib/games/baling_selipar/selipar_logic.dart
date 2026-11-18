import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// A place in the tower. Row 0 sits on the crate; each slot above rests on
/// the two slots below it ([slot] and [slot] + 1 in the row under).
class Slot {
  Slot(this.row, this.slot, this.home);

  final int row;
  final int slot;
  final Vector2 home;

  /// The can standing here, if any.
  Can? can;

  /// A can flying back to fill this slot.
  Can? incoming;

  bool get filled => can != null;
}

enum CanState { standing, flying, resting, returning }

/// One tin can body.
class Can {
  Can(Vector2 at) : position = at.clone();

  final Vector2 position;
  final Vector2 velocity = Vector2.zero();
  double angle = 0;
  double spin = 0;
  CanState state = CanState.standing;

  /// The slot it stands in or is flying back to.
  Slot? slot;
  double returnT = 0;
  Vector2 returnFrom = Vector2.zero();
  double returnAngle = 0;
}

enum Phase { throwing, rebuilding, roundClear, caught, missed }

/// The rules and arcade physics of Baling Selipar, seen from the side.
///
/// Throw slippers to knock down the tin-can tower, then tap the fallen cans
/// to stack them back up before the chaser reaches you.
class Selipar {
  Selipar({Random? rng}) : _rng = rng ?? Random() {
    newGame();
  }

  static const double groundY = 190;
  static const double gravity = 900;
  static const double canW = 26;
  static const double canH = 34;
  static const double crateX = 120;
  static const double crateTop = 130;
  static final Vector2 hand = Vector2(-150, 120);
  static const double maxDrag = 150;
  static const double maxThrow = 900;
  static const double slipperRadius = 11;
  static const double leftWall = -205;
  static const double rightWall = 205;
  static const double returnDuration = 0.22;

  final Random _rng;
  int round = 1;
  Phase phase = Phase.throwing;
  final List<Slot> slots = [];
  final List<Can> cans = [];
  int slippersLeft = 0;

  /// The slipper in the air or sliding, if any.
  Vector2? slipper;
  final Vector2 slipperVelocity = Vector2.zero();
  double slipperAngle = 0;

  double rebuildTime = 0;
  double rebuildLeft = 0;

  int get rows => round == 1 ? 3 : 4;
  int get slippersPerRound => round < 4 ? 3 : 2;
  double get crateWidth => rows * (canW + 2) + 14;
  int get standing => slots.where((s) => s.filled).length;
  int get knocked => slots.length - standing;
  bool get allDown => standing == 0;
  bool get settled => slipper == null && cans.every((c) => c.state == CanState.standing || c.state == CanState.resting);
  bool get canThrow => phase == Phase.throwing && slippersLeft > 0 && settled;

  void newGame() {
    round = 1;
    startRound();
  }

  void startRound() {
    phase = Phase.throwing;
    slippersLeft = slippersPerRound;
    slipper = null;
    slots.clear();
    cans.clear();
    for (var r = 0; r < rows; r++) {
      final count = rows - r;
      for (var s = 0; s < count; s++) {
        final x = crateX + (s - (count - 1) / 2) * (canW + 2);
        final y = crateTop - canH / 2 - r * canH;
        final slot = Slot(r, s, Vector2(x, y));
        final can = Can(slot.home)..slot = slot;
        slot.can = can;
        slots.add(slot);
        cans.add(can);
      }
    }
  }

  void nextRound() {
    round++;
    startRound();
  }

  /// Throw velocity for a drag pulled back by [pull].
  static Vector2 throwFor(Vector2 pull) {
    final len = pull.length;
    if (len < 1) return Vector2.zero();
    return -pull.normalized()
      ..scale(min(len, maxDrag) / maxDrag * maxThrow);
  }

  bool throwSlipper(Vector2 pull) {
    if (!canThrow || pull.length < 10) return false;
    slipper = hand.clone();
    slipperVelocity.setFrom(throwFor(pull));
    slipperAngle = 0;
    slippersLeft--;
    return true;
  }

  /// Advances the simulation. Returns cans knocked over this step.
  List<Can> step(double dt) {
    final hits = <Can>[];
    switch (phase) {
      case Phase.rebuilding:
        rebuildLeft = max(0, rebuildLeft - dt);
        _stepReturning(dt);
        if (standing == slots.length) {
          phase = Phase.roundClear;
        } else if (rebuildLeft <= 0) {
          phase = Phase.caught;
        }
      case Phase.throwing:
        const substeps = 4;
        final h = dt / substeps;
        for (var i = 0; i < substeps; i++) {
          _stepSlipper(h, hits);
          _stepCans(h, hits);
          _dropUnsupported(hits);
        }
        if (settled) {
          if (allDown) {
            _startRebuild();
          } else if (slippersLeft == 0) {
            knocked > 0 ? _startRebuild() : phase = Phase.missed;
          }
        }
      case Phase.roundClear || Phase.caught || Phase.missed:
        break;
    }
    return hits;
  }

  void _startRebuild() {
    phase = Phase.rebuilding;
    final perCan = max(0.55, 1.0 - 0.06 * (round - 1));
    rebuildTime = rebuildLeft = knocked * perCan + 1.5;
  }

  void _stepSlipper(double h, List<Can> hits) {
    final s = slipper;
    if (s == null) return;
    slipperVelocity.y += gravity * h;
    s.addScaled(slipperVelocity, h);
    slipperAngle += (slipperVelocity.x.sign) * 14 * h;

    for (final c in cans) {
      if (c.state == CanState.standing && _touches(s, slipperRadius, c)) {
        _knock(c, slipperVelocity * 0.7, hits);
        slipperVelocity.scale(0.55);
      }
    }

    if (s.y > groundY - 4) {
      s.y = groundY - 4;
      slipperVelocity.y = 0;
      slipperVelocity.x *= pow(0.02, h).toDouble();
      if (slipperVelocity.x.abs() < 15) slipper = null;
    }
    if (s.x > rightWall + 40 || s.x < leftWall - 40) slipper = null;
  }

  void _stepCans(double h, List<Can> hits) {
    for (final c in cans) {
      if (c.state != CanState.flying) continue;
      c.velocity.y += gravity * h;
      c.position.addScaled(c.velocity, h);
      c.angle += c.spin * h;

      // A fast flying can knocks over standing cans it runs into.
      if (c.velocity.length > 120) {
        for (final o in cans) {
          if (o.state == CanState.standing && _touches(c.position, canW * 0.5, o)) {
            _knock(o, c.velocity * 0.6, hits);
            c.velocity.scale(0.6);
          }
        }
      }

      final floor = _floorAt(c.position.x);
      if (c.position.y > floor - canW / 2) {
        c.position.y = floor - canW / 2;
        c.velocity.y = -c.velocity.y * 0.3;
        c.velocity.x *= 0.7;
        c.spin *= 0.6;
        if (c.velocity.length < 40) {
          c.velocity.setZero();
          c.state = CanState.resting;
          // Settle lying on its side.
          final quarter = (c.angle / (pi / 2)).round();
          c.angle = (quarter.isEven ? quarter + 1 : quarter) * (pi / 2);
        }
      }
      if (c.position.x < leftWall) {
        c.position.x = leftWall;
        c.velocity.x = c.velocity.x.abs() * 0.4;
      } else if (c.position.x > rightWall) {
        c.position.x = rightWall;
        c.velocity.x = -c.velocity.x.abs() * 0.4;
      }
    }
  }

  /// The surface under [x]: the crate top or the ground.
  double _floorAt(double x) => (x - crateX).abs() < crateWidth / 2 ? crateTop : groundY;

  Slot? _slotAt(int row, int slot) {
    for (final s in slots) {
      if (s.row == row && s.slot == slot) return s;
    }
    return null;
  }

  bool _supported(Slot s) {
    if (s.row == 0) return true;
    return (_slotAt(s.row - 1, s.slot)?.filled ?? false) && (_slotAt(s.row - 1, s.slot + 1)?.filled ?? false);
  }

  /// Any standing can whose supports are gone falls off.
  void _dropUnsupported(List<Can> hits) {
    var changed = true;
    while (changed) {
      changed = false;
      for (final s in slots) {
        final c = s.can;
        if (c != null && !_supported(s)) {
          _knock(c, Vector2((_rng.nextDouble() - 0.5) * 120, -60), hits);
          changed = true;
        }
      }
    }
  }

  void _knock(Can c, Vector2 velocity, List<Can> hits) {
    c.slot?.can = null;
    c.slot = null;
    c.state = CanState.flying;
    c.velocity
      ..setFrom(velocity)
      ..y -= 120 + _rng.nextDouble() * 80;
    c.spin = (_rng.nextDouble() - 0.5) * 16;
    hits.add(c);
  }

  static bool _touches(Vector2 p, double r, Can c) {
    final dx = max((p.x - c.position.x).abs() - canW / 2, 0.0);
    final dy = max((p.y - c.position.y).abs() - canH / 2, 0.0);
    return dx * dx + dy * dy < r * r;
  }

  /// The lowest empty slot nothing is already flying to.
  Slot? get nextOpenSlot {
    for (final s in slots) {
      if (!s.filled && s.incoming == null) return s;
    }
    return null;
  }

  /// Rebuilding: tapping near a fallen can sends it to the lowest open slot.
  /// Returns the can, or null if there was nothing to pick up.
  Can? tapAt(Vector2 p) {
    if (phase != Phase.rebuilding) return null;
    final slot = nextOpenSlot;
    if (slot == null) return null;
    Can? picked;
    var best = 36.0;
    for (final c in cans) {
      if (c.state != CanState.resting) continue;
      final d = c.position.distanceTo(p);
      if (d < best) {
        best = d;
        picked = c;
      }
    }
    if (picked == null) return null;
    slot.incoming = picked;
    picked
      ..state = CanState.returning
      ..slot = slot
      ..returnFrom = picked.position.clone()
      ..returnAngle = picked.angle
      ..returnT = 0;
    return picked;
  }

  void _stepReturning(double dt) {
    for (final c in cans) {
      if (c.state != CanState.returning) continue;
      final slot = c.slot!;
      c.returnT = min(1, c.returnT + dt / returnDuration);
      final t = c.returnT;
      c.position
        ..setFrom(c.returnFrom + (slot.home - c.returnFrom) * t)
        ..y -= sin(t * pi) * 60;
      c.angle = c.returnAngle * (1 - t);
      if (t >= 1) {
        c
          ..state = CanState.standing
          ..angle = 0
          ..position.setFrom(slot.home);
        slot
          ..can = c
          ..incoming = null;
      }
    }
  }
}
