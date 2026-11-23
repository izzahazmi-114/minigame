import 'dart:math';
import 'dart:ui' show Offset;

enum HockeyLevel { easy, normal, hard }

/// What happened during one [AirHockey.update].
class HockeyEvents {
  bool wallHit = false;
  bool paddleHit = false;

  /// Who scored (0 = bottom player, 1 = top), or null.
  int? goal;
}

/// The rules and physics of Air Hockey, with no drawing code.
///
/// Player 0 defends the bottom goal, player 1 the top. Each paddle stays in
/// its own half. Knock the puck into the other goal; first to [winScore].
class AirHockey {
  AirHockey({this.bot, Random? rng}) : _rng = rng ?? Random() {
    resetPositions(serveTo: _rng.nextBool() ? 0 : 1);
  }

  static const double halfW = 180;
  static const double halfH = 320;
  static const double goalHalf = 62;
  static const double paddleR = 32;
  static const double puckR = 18;
  static const double maxPuck = 1500;
  static const int winScore = 7;

  /// The computer plays player 1 at this level, or null for two players.
  final HockeyLevel? bot;
  final Random _rng;

  final List<Offset> paddles = [Offset.zero, Offset.zero];
  final List<Offset> paddleVel = [Offset.zero, Offset.zero];

  /// Where each paddle is trying to go (the finger, or the computer's aim).
  final List<Offset> targets = [Offset.zero, Offset.zero];
  Offset puck = Offset.zero;
  Offset puckVel = Offset.zero;
  final List<int> score = [0, 0];

  bool get over => score.any((s) => s >= winScore);
  int? get winner => !over ? null : (score[0] >= winScore ? 0 : 1);

  static Offset home(int p) => Offset(0, p == 0 ? halfH - 80 : -halfH + 80);

  /// Puts paddles home and the puck still in [serveTo]'s half.
  void resetPositions({required int serveTo}) {
    for (var p = 0; p < 2; p++) {
      paddles[p] = targets[p] = home(p);
      paddleVel[p] = Offset.zero;
    }
    puck = Offset(0, serveTo == 0 ? 90 : -90);
    puckVel = Offset.zero;
  }

  /// Keeps [p]'s paddle on the table and in its own half.
  static Offset clampPaddle(int p, Offset o) {
    final x = o.dx.clamp(-halfW + paddleR, halfW - paddleR);
    final y = p == 0 ? o.dy.clamp(paddleR, halfH - paddleR) : o.dy.clamp(-halfH + paddleR, -paddleR);
    return Offset(x.toDouble(), y.toDouble());
  }

  void setTarget(int p, Offset o) => targets[p] = clampPaddle(p, o);

  /// How fast each paddle can move: fingers are quick; the computer is
  /// limited by its level.
  double paddleSpeed(int p) {
    if (p == 0 || bot == null) return 4000;
    return switch (bot!) { HockeyLevel.easy => 380, HockeyLevel.normal => 620, HockeyLevel.hard => 900 };
  }

  bool _backingOff = false;

  /// Picks where the computer's paddle should go.
  void _think() {
    final level = bot!;
    final inMyHalf = puck.dy < 0;
    final goal = Offset(0, -halfH);
    if (inMyHalf && (puckVel.dy < 200 || puck.dy < paddles[1].dy + 10)) {
      if (puck.dy < paddles[1].dy - 4) {
        // The puck got behind. If there's room, get around behind it;
        // if it's against the back wall, come in from the outside and
        // sweep it toward the middle.
        if (puck.dy - 50 > -halfH + paddleR) {
          setTarget(1, Offset(puck.dx + (puck.dx > 0 ? -50 : 50), puck.dy - 50));
          return;
        }
        // Against the back wall or in a corner, there's no getting behind
        // it. Back off, then hit it into the wall so it bounces out.
        final gap = (paddles[1] - puck).distance;
        if (gap < paddleR + puckR + 8) _backingOff = true;
        if (_backingOff && gap > paddleR + puckR + 70) _backingOff = false;
        setTarget(1, _backingOff ? puck + Offset(-puck.dx.sign * 30, 110) : puck);
        return;
      }
      // Strike: aim through the puck toward the bottom goal.
      final aimX = level == HockeyLevel.easy ? 0.0 : (_rng.nextDouble() - 0.5) * 2 * goalHalf;
      final dir = Offset(aimX, halfH) - puck;
      final n = dir / dir.distance;
      setTarget(1, puck - n * (paddleR + puckR - 6) + n * 40);
      return;
    }
    // Defend: stay between the puck and the goal.
    final t = level == HockeyLevel.hard ? 0.35 : 0.25;
    setTarget(1, Offset.lerp(goal, puck, t)! + const Offset(0, 40));
  }

  HockeyEvents update(double dt) {
    final ev = HockeyEvents();
    if (over) return ev;
    if (bot != null) _think();
    final steps = max(1, (dt / (1 / 240)).ceil());
    final h = dt / steps;
    for (var s = 0; s < steps && ev.goal == null; s++) {
      _step(h, ev);
    }
    return ev;
  }

  void _step(double h, HockeyEvents ev) {
    // Paddles move toward their targets, as fast as they're allowed.
    for (var p = 0; p < 2; p++) {
      final d = targets[p] - paddles[p];
      final maxMove = paddleSpeed(p) * h;
      final move = d.distance <= maxMove ? d : d / d.distance * maxMove;
      final next = clampPaddle(p, paddles[p] + move);
      paddleVel[p] = (next - paddles[p]) / h;
      paddles[p] = next;
    }

    // Puck glides with a little friction.
    puck += puckVel * h;
    puckVel *= pow(0.6, h).toDouble();
    if (puckVel.distance < 4) puckVel = Offset.zero;

    // Paddle hits.
    for (var p = 0; p < 2; p++) {
      final d = puck - paddles[p];
      final dist = d.distance;
      const minDist = paddleR + puckR;
      if (dist >= minDist || dist == 0) continue;
      final n = d / dist;
      puck = paddles[p] + n * minDist;
      final rel = puckVel - paddleVel[p];
      final along = rel.dx * n.dx + rel.dy * n.dy;
      if (along < 0) {
        puckVel = puckVel - n * (1.9 * along);
        ev.paddleHit = true;
      }
      // A moving paddle always gives the puck at least its own push.
      final push = paddleVel[p].dx * n.dx + paddleVel[p].dy * n.dy;
      final now = puckVel.dx * n.dx + puckVel.dy * n.dy;
      if (push > now) puckVel += n * (push - now);
    }
    // Side walls.
    if (puck.dx.abs() > halfW - puckR) {
      puck = Offset((halfW - puckR) * puck.dx.sign, puck.dy);
      puckVel = Offset(-puckVel.dx.abs() * puck.dx.sign * 0.9, puckVel.dy);
      ev.wallHit = true;
    }
    // End walls, except at the goal mouths.
    if (puck.dy.abs() > halfH - puckR) {
      if (puck.dx.abs() < goalHalf - puckR * 0.3) {
        if (puck.dy.abs() > halfH + puckR) {
          final scorer = puck.dy > 0 ? 1 : 0;
          score[scorer]++;
          ev.goal = scorer;
          if (!over) resetPositions(serveTo: 1 - scorer);
          return;
        }
      } else {
        puck = Offset(puck.dx, (halfH - puckR) * puck.dy.sign);
        puckVel = Offset(puckVel.dx, -puckVel.dy.abs() * puck.dy.sign * 0.9);
        ev.wallHit = true;
      }
    }

    final speed = puckVel.distance;
    if (speed > maxPuck) puckVel = puckVel / speed * maxPuck;
  }
}
