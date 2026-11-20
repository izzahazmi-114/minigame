import 'dart:math';

import 'package:flame/components.dart' show Vector2;

enum DiscKind { white, black, queen, striker }

class Disc {
  Disc(this.kind, this.pos) : vel = Vector2.zero();

  final DiscKind kind;
  final Vector2 pos;
  final Vector2 vel;
  bool pocketed = false;

  double get radius => kind == DiscKind.striker ? CarromBoard.strikerRadius : CarromBoard.coinRadius;
  double get mass => kind == DiscKind.striker ? 1.6 : 1.0;

  Disc copy() => Disc(kind, pos.clone())
    ..vel.setFrom(vel)
    ..pocketed = pocketed;
}

/// What one shot did.
class ShotOutcome {
  final List<DiscKind> pocketed = [];
  bool strikerPocketed = false;
  int count(DiscKind k) => pocketed.where((p) => p == k).length;
}

/// The physics of a carrom board, in pixels, with no drawing code.
class CarromBoard {
  CarromBoard() {
    reset();
  }

  static const double half = 180;
  static const double pocketRadius = 17;
  static const double coinRadius = 10.5;
  static const double strikerRadius = 14;
  static const double baseline = 128;
  static const double baselineHalf = 100;
  static const double friction = 190;
  static const double drag = 0.7;
  static const double maxSpeed = 1500;

  final List<Disc> discs = [];
  late Disc striker;

  /// Counts firm knocks between discs, so the game can click on each.
  int knocks = 0;

  static final List<Vector2> pockets = [
    Vector2(-half + 4, -half + 4),
    Vector2(half - 4, -half + 4),
    Vector2(-half + 4, half - 4),
    Vector2(half - 4, half - 4),
  ];

  void reset() {
    discs.clear();
    discs.add(Disc(DiscKind.queen, Vector2.zero()));
    // Two rings around the queen, colours alternating.
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3;
      discs.add(Disc(i.isEven ? DiscKind.white : DiscKind.black, Vector2(cos(a), sin(a)) * (coinRadius * 2 + 0.5)));
    }
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6 + pi / 12;
      discs.add(Disc(i.isEven ? DiscKind.black : DiscKind.white, Vector2(cos(a), sin(a)) * (coinRadius * 4 + 1.5)));
    }
    striker = Disc(DiscKind.striker, Vector2(0, baseline));
    discs.add(striker);
  }

  CarromBoard copy() {
    final b = CarromBoard();
    b.discs
      ..clear()
      ..addAll(discs.map((d) => d.copy()));
    b.striker = b.discs.firstWhere((d) => d.kind == DiscKind.striker);
    return b;
  }

  bool get moving => discs.any((d) => !d.pocketed && d.vel.length2 > 0);
  int left(DiscKind k) => discs.where((d) => d.kind == k && !d.pocketed).length;

  /// Puts the striker on the baseline for the player at the bottom
  /// ([bottom] true) or the top, at [x], nudged off any coin in the way.
  void placeStriker(double x, {required bool bottom}) {
    striker
      ..pocketed = false
      ..vel.setZero();
    final y = bottom ? baseline : -baseline;
    var px = x.clamp(-baselineHalf, baselineHalf);
    for (var tries = 0; tries < 40 && _blocked(px, y); tries++) {
      px = (px + (tries.isEven ? 1 : -1) * (tries + 1) * 4.0).clamp(-baselineHalf, baselineHalf);
    }
    striker.pos.setValues(px, y);
  }

  bool _blocked(double x, double y) =>
      discs.any((d) => d != striker && !d.pocketed && (d.pos - Vector2(x, y)).length < d.radius + strikerRadius + 1);

  void shoot(Vector2 velocity) {
    final v = velocity.length > maxSpeed ? velocity.normalized() * maxSpeed : velocity;
    striker.vel.setFrom(v);
  }

  /// Advances the board by [dt]; returns anything that fell in a pocket.
  void step(double dt, ShotOutcome out) {
    final live = discs.where((d) => !d.pocketed).toList();
    final fastest = live.fold(0.0, (m, d) => max(m, d.vel.length));
    final steps = max(1, (fastest * dt / 4).ceil());
    final h = dt / steps;
    for (var s = 0; s < steps; s++) {
      for (final d in live) {
        if (d.pocketed) continue;
        d.pos.addScaled(d.vel, h);
        _walls(d);
      }
      for (var i = 0; i < live.length; i++) {
        for (var j = i + 1; j < live.length; j++) {
          _collide(live[i], live[j]);
        }
      }
      for (final d in live) {
        if (d.pocketed) continue;
        for (final p in pockets) {
          if ((d.pos - p).length < pocketRadius) {
            d.pocketed = true;
            d.vel.setZero();
            if (d.kind == DiscKind.striker) {
              out.strikerPocketed = true;
            } else {
              out.pocketed.add(d.kind);
            }
          }
        }
      }
    }
    for (final d in live) {
      final speed = d.vel.length;
      if (speed == 0) continue;
      final slowed = speed - (friction + speed * drag) * dt;
      if (slowed <= 4) {
        d.vel.setZero();
      } else {
        d.vel.scale(slowed / speed);
      }
    }
  }

  void _walls(Disc d) {
    final lim = half - d.radius;
    if (d.pos.x < -lim) {
      d.pos.x = -lim;
      d.vel.x = -d.vel.x * 0.75;
    } else if (d.pos.x > lim) {
      d.pos.x = lim;
      d.vel.x = -d.vel.x * 0.75;
    }
    if (d.pos.y < -lim) {
      d.pos.y = -lim;
      d.vel.y = -d.vel.y * 0.75;
    } else if (d.pos.y > lim) {
      d.pos.y = lim;
      d.vel.y = -d.vel.y * 0.75;
    }
  }

  void _collide(Disc a, Disc b) {
    if (a.pocketed || b.pocketed) return;
    final d = b.pos - a.pos;
    final dist = d.length;
    final reach = a.radius + b.radius;
    if (dist >= reach || dist == 0) return;
    final n = d / dist;
    final overlap = reach - dist;
    final total = a.mass + b.mass;
    a.pos.addScaled(n, -overlap * b.mass / total);
    b.pos.addScaled(n, overlap * a.mass / total);
    final rel = (b.vel - a.vel).dot(n);
    if (rel > 0) return;
    if (rel < -80) knocks++;
    final impulse = -(1 + 0.9) * rel / (1 / a.mass + 1 / b.mass);
    a.vel.addScaled(n, -impulse / a.mass);
    b.vel.addScaled(n, impulse / b.mass);
  }

  /// Runs a shot to the end (for the computer's planning and tests).
  ShotOutcome simulate({double maxTime = 6}) {
    final out = ShotOutcome();
    for (var t = 0.0; t < maxTime && moving; t += 1 / 60) {
      step(1 / 60, out);
    }
    return out;
  }

  /// Puts a pocketed coin of [kind] back near the centre.
  void returnCoin(DiscKind kind) {
    final d = discs.where((d) => d.kind == kind && d.pocketed).firstOrNull;
    if (d == null) return;
    d.pocketed = false;
    d.vel.setZero();
    for (var r = 0.0; r < 120; r += 4) {
      for (var a = 0.0; a < 2 * pi; a += 0.4) {
        final p = Vector2(cos(a), sin(a)) * r;
        if (!discs.any((o) => o != d && !o.pocketed && (o.pos - p).length < o.radius + d.radius + 1)) {
          d.pos.setFrom(p);
          return;
        }
      }
    }
  }
}

/// Turns, scoring and the queen, on top of the board physics.
///
/// You play white from the bottom; the computer plays black from the top.
/// Pocket one of your own coins to shoot again. Pocketing the striker is a
/// foul: your turn ends and one of your pocketed coins comes back. The
/// queen counts only if you "cover" it by pocketing your own coin in the
/// same or the next shot; otherwise it returns to the centre.
class CarromMatch {
  CarromMatch() : board = CarromBoard();

  final CarromBoard board;
  bool playerTurn = true;
  int playerCoins = 0;
  int computerCoins = 0;

  /// Who owns the queen once it's covered: true you, false the computer.
  bool? queenOwner;

  /// The queen was pocketed and must be covered on the next shot.
  bool queenPending = false;
  DiscKind get mine => playerTurn ? DiscKind.white : DiscKind.black;
  DiscKind get theirs => playerTurn ? DiscKind.black : DiscKind.white;

  bool get over => board.left(DiscKind.white) == 0 || board.left(DiscKind.black) == 0;

  /// True if you won, false if the computer did, null while playing.
  bool? get playerWon {
    if (!over) return null;
    final whiteDone = board.left(DiscKind.white) == 0;
    return whiteDone;
  }

  /// Settles a finished shot: scores it and decides who goes next.
  /// Returns a short description for the player.
  String settle(ShotOutcome o) {
    final own = o.count(mine), other = o.count(theirs);
    if (playerTurn) {
      playerCoins += own;
      computerCoins += other;
    } else {
      computerCoins += own;
      playerCoins += other;
    }
    var note = '';
    var again = own > 0 && !o.strikerPocketed;

    if (o.count(DiscKind.queen) > 0) {
      if (own > 0 && !o.strikerPocketed) {
        queenOwner = playerTurn;
        note = 'Queen covered!';
      } else {
        queenPending = true;
        again = !o.strikerPocketed;
        note = 'Queen! Now cover it';
      }
    } else if (queenPending) {
      queenPending = false;
      if (own > 0 && !o.strikerPocketed) {
        queenOwner = playerTurn;
        note = 'Queen covered!';
      } else {
        board.returnCoin(DiscKind.queen);
        note = 'Queen goes back';
      }
    }

    if (o.strikerPocketed) {
      // Foul: give back one of your pocketed coins.
      if (playerTurn && playerCoins > 0) {
        playerCoins--;
        board.returnCoin(mine);
      } else if (!playerTurn && computerCoins > 0) {
        computerCoins--;
        board.returnCoin(mine);
      }
      note = 'Foul! Striker pocketed';
      if (queenPending) {
        queenPending = false;
        board.returnCoin(DiscKind.queen);
      }
    }
    if (!again) playerTurn = !playerTurn;
    return note;
  }
}

/// Computer player: tries many shots on a copy of the board and takes the
/// one that pockets the most of its own coins without fouling.
class CarromAi {
  CarromAi({Random? rng, this.tries = 70}) : _rng = rng ?? Random();

  final Random _rng;
  final int tries;

  /// Returns where to place the striker (x) and the velocity to shoot.
  (double, Vector2) choose(CarromMatch match) {
    final mine = match.mine;
    final bottom = match.playerTurn;
    final b = match.board;
    var bestScore = -1e9;
    var best = (0.0, Vector2(0, bottom ? -900 : 900));
    final targets = b.discs.where((d) => !d.pocketed && (d.kind == mine || d.kind == DiscKind.queen)).toList();
    for (var t = 0; t < tries; t++) {
      final x = (_rng.nextDouble() * 2 - 1) * CarromBoard.baselineHalf;
      final sim = b.copy()..placeStriker(x, bottom: bottom);
      Vector2 aim;
      if (targets.isNotEmpty && t < tries * 0.8) {
        // Ghost-ball aim: hit the coin so it heads for a pocket.
        final coin = targets[_rng.nextInt(targets.length)];
        final pocket = CarromBoard.pockets[_rng.nextInt(4)];
        final toPocket = (pocket - coin.pos).normalized();
        final ghost = coin.pos - toPocket * (coin.radius + CarromBoard.strikerRadius);
        aim = (ghost - sim.striker.pos).normalized();
      } else {
        final a = (bottom ? -pi / 2 : pi / 2) + (_rng.nextDouble() - 0.5) * 1.6;
        aim = Vector2(cos(a), sin(a));
      }
      final speed = 500 + _rng.nextDouble() * 900;
      final placedX = sim.striker.pos.x;
      sim.shoot(aim * speed);
      final o = sim.simulate();
      var score = o.count(mine) * 10.0 - o.count(mine == DiscKind.white ? DiscKind.black : DiscKind.white) * 6 + o.count(DiscKind.queen) * (o.count(mine) > 0 ? 12 : 4);
      if (o.strikerPocketed) score -= 15;
      score += _rng.nextDouble();
      if (score > bestScore) {
        bestScore = score;
        best = (placedX, aim * speed);
      }
    }
    return best;
  }
}
