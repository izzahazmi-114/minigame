import 'dart:math';

import 'package:flame/components.dart' show Vector2;

/// A rooftop. Y grows downward, so [top] is the y of the roof surface.
class Roof {
  Roof(this.left, this.width, this.top);

  double left;
  double width;
  double top;

  double get right => left + width;
}

enum PickupKind { kuih, umbrella }

class Pickup {
  Pickup(this.pos, this.kind);

  final Vector2 pos;
  final PickupKind kind;
}

enum MonsoonEvent { jump, land, kuih, umbrella, saved, drowned }

/// The rules of Monsoon Run, with no drawing code. Run across the rooftops
/// while the flood rises. Tap to jump, hold for a higher jump.
class MonsoonRun {
  MonsoonRun({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  static const double gravity = 2200;
  static const double jumpSpeed = 900;
  static const double releaseCap = 350;
  static const double startSpeed = 260;
  static const double maxSpeed = 560;
  static const double speedGain = 6;
  static const double waterStart = 320;
  static const double waterRise = 4;
  static const double radius = 14;
  static const double maxRise = 120;
  static const double maxDrop = 170;

  /// How close to a pickup counts as touching it.
  static const double pickupReach = radius + 16;

  final Random _rng;
  final List<Roof> roofs = [];
  final List<Pickup> pickups = [];
  final Vector2 position = Vector2.zero();
  double vy = 0;
  bool onGround = true;
  double waterY = waterStart;
  double speed = startSpeed;
  bool hasUmbrella = false;
  bool dead = false;
  int kuihEaten = 0;
  int _sinceUmbrella = 0;

  void reset() {
    roofs
      ..clear()
      ..add(Roof(-200, 420, 150));
    pickups.clear();
    position.setValues(0, 150 - radius);
    vy = 0;
    onGround = true;
    waterY = waterStart;
    speed = startSpeed;
    hasUmbrella = false;
    dead = false;
    kuihEaten = 0;
    _sinceUmbrella = 0;
    _extend();
  }

  int get meters => max(0, (position.x / 100).floor());

  bool _flooded(Roof r) => r.top >= waterY;

  /// The roof under x, if any (flooded or not).
  Roof? roofAt(double x) {
    for (final r in roofs) {
      if (x >= r.left && x <= r.right) return r;
    }
    return null;
  }

  /// Jumps if standing on a roof. Returns true if a jump started.
  bool press() {
    if (dead || !onGround) return false;
    vy = -jumpSpeed;
    onGround = false;
    return true;
  }

  /// Letting go early cuts the jump short.
  void release() {
    if (!onGround) vy = max(vy, -releaseCap);
  }

  List<MonsoonEvent> step(double dt) {
    final events = <MonsoonEvent>[];
    if (dead) return events;

    speed = min(maxSpeed, speed + speedGain * dt);
    waterY -= waterRise * dt;
    _extend();

    final oldBottom = position.y + radius;
    position.x += speed * dt;

    if (onGround) {
      final r = roofAt(position.x);
      if (r == null || _flooded(r)) onGround = false;
    }
    if (!onGround) {
      vy += gravity * dt;
      position.y += vy * dt;
      final r = roofAt(position.x);
      if (r != null && !_flooded(r)) {
        final bottom = position.y + radius;
        if (vy >= 0 && oldBottom <= r.top + 0.5 && bottom >= r.top) {
          position.y = r.top - radius;
          vy = 0;
          onGround = true;
          events.add(MonsoonEvent.land);
        } else if (bottom > r.top + 6 && position.x - speed * dt < r.left) {
          // Hit the wall of a roof that was too high: slide down it.
          position.x = r.left - 0.5;
        }
      }
    }

    for (final p in pickups.toList()) {
      if (p.pos.distanceTo(position) <= pickupReach) {
        pickups.remove(p);
        if (p.kind == PickupKind.kuih) {
          kuihEaten++;
          events.add(MonsoonEvent.kuih);
        } else {
          hasUmbrella = true;
          events.add(MonsoonEvent.umbrella);
        }
      }
    }
    pickups.removeWhere((p) => p.pos.x < position.x - 600);

    if (position.y + radius * 0.5 >= waterY) {
      if (hasUmbrella) {
        hasUmbrella = false;
        _rescue();
        events.add(MonsoonEvent.saved);
      } else {
        dead = true;
        events.add(MonsoonEvent.drowned);
      }
    }
    return events;
  }

  /// Floats the player up onto the next dry roof ahead.
  void _rescue() {
    _extend();
    final r = roofs.firstWhere(
      (r) => r.right > position.x + 60 && r.top < waterY - 20,
      orElse: () => roofs.last,
    );
    position.setValues(max(position.x, r.left + 20), r.top - radius);
    vy = 0;
    onGround = true;
  }

  void _extend() {
    while (roofs.last.right < position.x + 1200) {
      final last = roofs.last;
      final gap = 60 + _rng.nextDouble() * min(40 + meters / 5, 130);
      // Roofs get a little wider as the run speeds up, so landings stay fair.
      final minWidth = 140 + (speed - startSpeed) / (maxSpeed - startSpeed) * 60;
      final width = minWidth + _rng.nextDouble() * (320 - minWidth);
      final lo = max(last.top - maxRise, waterY - 420);
      final hi = min(last.top + maxDrop, waterY - 60);
      final top = hi < lo ? lo : lo + _rng.nextDouble() * (hi - lo);
      final next = Roof(last.right + gap, width, top);

      _sinceUmbrella++;
      if (_sinceUmbrella >= 15 && !hasUmbrella) {
        _sinceUmbrella = 0;
        pickups.add(Pickup(Vector2(next.left + width / 2, top - 40), PickupKind.umbrella));
      } else if (_rng.nextDouble() < 0.5) {
        pickups.add(Pickup(Vector2(last.right + gap / 2, min(last.top, top) - 70), PickupKind.kuih));
      }
      roofs.add(next);
    }
    if (roofs.length > 600) roofs.removeRange(0, roofs.length - 600);
  }
}
