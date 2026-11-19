import 'dart:math';

/// A car in traffic. All traffic drives at the same speed, so rows of cars
/// keep their shape and every row stays passable.
class TrafficCar {
  TrafficCar(this.lane, this.y, this.paint);

  final int lane;
  double y;

  /// Index into the game's car colours.
  final int paint;
  bool passed = false;
}

class RoadCoin {
  RoadCoin(this.lane, this.y);

  final int lane;
  double y;
}

/// The rules of Highway Dash, with no drawing code.
///
/// Positions are in screen units with y growing downward. The player's car
/// stays at [playerY]; the road and traffic scroll past.
class Highway {
  Highway({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final Random _rng;

  static const int lanes = 4;
  static const double laneWidth = 82;
  static const double playerY = 250;
  static const double carLength = 82;
  static const double carWidth = 44;
  static const double trafficSpeed = 170;
  static const double spawnY = -520;
  static const double startSpeed = 330;
  static const double maxSpeed = 900;

  final List<TrafficCar> cars = [];
  final List<RoadCoin> coins = [];

  int lane = 1;
  double x = laneX(1);
  double speed = startSpeed;
  double distance = 0;
  int coinsTaken = 0;
  int overtakes = 0;
  bool crashed = false;

  double _nextRow = 0;
  Set<int> _lastOpen = {0, 1, 2, 3};

  static double laneX(int lane) => (lane - (lanes - 1) / 2) * laneWidth;

  void reset() {
    cars.clear();
    coins.clear();
    lane = 1;
    x = laneX(1);
    speed = startSpeed;
    distance = 0;
    coinsTaken = 0;
    overtakes = 0;
    crashed = false;
    _nextRow = 300;
    _lastOpen = {0, 1, 2, 3};
  }

  void steer(int dir) {
    if (crashed) return;
    lane = (lane + dir).clamp(0, lanes - 1);
  }

  /// Distance between rows of traffic: it tightens as you speed up.
  double get rowGap => max(250.0, 520 - distance * 0.012);

  /// Advances the world by [dt] seconds. Returns coins collected this step.
  int step(double dt) {
    if (crashed) return 0;
    speed = min(maxSpeed, startSpeed + distance * 0.018);
    final travel = speed * dt;
    distance += travel;
    x += (laneX(lane) - x) * min(1.0, dt * 16);

    final relative = (speed - trafficSpeed) * dt;
    for (final c in cars) {
      c.y += relative;
      if (!c.passed && c.y - carLength / 2 > playerY + carLength / 2) {
        c.passed = true;
        overtakes++;
      }
    }
    cars.removeWhere((c) => c.y > 600);
    for (final c in coins) {
      c.y += relative;
    }
    coins.removeWhere((c) => c.y > 600);

    if (distance >= _nextRow) {
      _spawnRow();
      _nextRow = distance + rowGap * speed / (speed - trafficSpeed);
    }

    var taken = 0;
    coins.removeWhere((c) {
      if ((c.y - playerY).abs() < carLength * 0.55 && (laneX(c.lane) - x).abs() < laneWidth * 0.5) {
        taken++;
        return true;
      }
      return false;
    });
    coinsTaken += taken;

    for (final c in cars) {
      if ((c.y - playerY).abs() < carLength - 12 && (laneX(c.lane) - x).abs() < carWidth - 8) {
        crashed = true;
        break;
      }
    }
    return taken;
  }

  void _spawnRow() {
    final maxBlocked = distance < 2500 ? 1 : (distance < 8000 ? 2 : 3);
    for (var attempt = 0; attempt < 20; attempt++) {
      final blocked = <int>{};
      final n = 1 + _rng.nextInt(maxBlocked);
      while (blocked.length < n) {
        blocked.add(_rng.nextInt(lanes));
      }
      final open = {for (var l = 0; l < lanes; l++) if (!blocked.contains(l)) l};
      // Keep a free lane within one step of a free lane in the last row.
      final reachable = open.any((o) => _lastOpen.any((p) => (o - p).abs() <= 1));
      if (!reachable) continue;
      for (final l in blocked) {
        cars.add(TrafficCar(l, spawnY, _rng.nextInt(5)));
      }
      if (_rng.nextDouble() < 0.45) {
        final l = open.elementAt(_rng.nextInt(open.length));
        for (var i = 0; i < 4; i++) {
          coins.add(RoadCoin(l, spawnY + 60 - i * 50));
        }
      }
      _lastOpen = open;
      return;
    }
  }

  int get meters => (distance / 20).floor();
}
