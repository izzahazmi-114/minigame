import 'dart:math';

/// What each slice of a ring is.
enum Slice { solid, gap, danger }

class SpiralRing {
  SpiralRing(this.slices);

  final List<Slice> slices;
  bool broken = false;
}

enum Landing { none, bounce, pass, smash, crash }

/// The rules of Spiral Drop, with no drawing code.
///
/// A ball bounces on a tower of rings. Spin the tower so the ball drops
/// through the gaps. Red slices end the run, unless you're falling fast:
/// after [smashStreak] rings in a row without a bounce, the ball smashes
/// through whatever it lands on.
///
/// Heights are in pixels growing downward; ring n sits at n * [ringGap],
/// and the ball starts just above ring 0.
/// The ball always stays at the front of the tower, at [ballAngle].
class Spiral {
  Spiral({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final Random _rng;

  static const int slicesPerRing = 12;
  static const double ringGap = 130;
  static const double gravity = 1900;
  static const double bounceSpeed = 640;
  static const int smashStreak = 3;

  /// The front of the tower, facing the player.
  static const double ballAngle = pi / 2;

  final List<SpiralRing> rings = [];
  double rotation = 0;
  double ballY = -60;
  double vy = 0;

  /// Rings passed in a row since the last bounce.
  int streak = 0;
  int ringsPassed = 0;
  bool crashed = false;

  void reset() {
    rings.clear();
    rotation = 0;
    ballY = -60;
    vy = 0;
    streak = 0;
    ringsPassed = 0;
    crashed = false;
    for (var i = 0; i < 12; i++) {
      rings.add(_makeRing(i));
    }
  }

  SpiralRing _makeRing(int n) {
    final s = List.filled(slicesPerRing, Slice.solid);
    if (n == 0) {
      // The first ring: one gap, no danger, and the ball starts over solid.
      s[(slicesPerRing ~/ 2 + 3) % slicesPerRing] = Slice.gap;
      s[(slicesPerRing ~/ 2 + 4) % slicesPerRing] = Slice.gap;
      return SpiralRing(s);
    }
    final gapStart = _rng.nextInt(slicesPerRing);
    final gapWidth = n < 20 ? 2 : (_rng.nextBool() ? 2 : 1);
    for (var k = 0; k < gapWidth; k++) {
      s[(gapStart + k) % slicesPerRing] = Slice.gap;
    }
    final dangers = min(5, (n / 6).floor() + (_rng.nextDouble() < 0.5 ? 1 : 0));
    for (var k = 0; k < dangers; k++) {
      final i = _rng.nextInt(slicesPerRing);
      if (s[i] == Slice.solid) s[i] = Slice.danger;
    }
    return SpiralRing(s);
  }

  /// The slice of ring [n] currently under the ball.
  int sliceUnderBall() {
    final a = (ballAngle - rotation) % (2 * pi);
    return (a / (2 * pi / slicesPerRing)).floor() % slicesPerRing;
  }

  /// The next ring below the ball.
  int get nextRing => (ballY / ringGap).floor() + 1;

  void spin(double radians) {
    if (!crashed) rotation += radians;
  }

  /// Advances the ball by [dt] seconds and reports any landing.
  Landing step(double dt) {
    if (crashed) return Landing.none;
    while (rings.length <= nextRing + 12) {
      rings.add(_makeRing(rings.length));
    }
    final before = ballY;
    vy += gravity * dt;
    ballY += vy * dt;

    // Did we cross a ring's plane going down?
    final n = (before / ringGap).floor() + 1;
    final planeY = n * ringGap;
    if (vy <= 0 || before >= planeY || ballY < planeY) return Landing.none;

    final ring = rings[n];
    if (ring.broken) return _pass(ring);
    final slice = ring.slices[sliceUnderBall()];

    if (streak >= smashStreak && slice != Slice.gap) {
      ring.broken = true;
      ringsPassed++;
      streak = 0;
      vy = bounceSpeed * 0.5;
      return Landing.smash;
    }
    switch (slice) {
      case Slice.gap:
        return _pass(ring);
      case Slice.danger:
        crashed = true;
        ballY = planeY;
        return Landing.crash;
      case Slice.solid:
        ballY = planeY;
        vy = -bounceSpeed;
        streak = 0;
        return Landing.bounce;
    }
  }

  Landing _pass(SpiralRing ring) {
    if (!ring.broken) {
      ring.broken = true;
      ringsPassed++;
      streak++;
    }
    return Landing.pass;
  }
}
