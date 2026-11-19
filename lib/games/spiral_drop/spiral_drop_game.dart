import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'spiral_logic.dart';

/// Spiral Drop: spin the tower so the bouncing ball falls through the gaps.
class SpiralDropGame extends FlameGame with DragCallbacks, KeyboardEvents, MiniGame<World> {
  SpiralDropGame({Random? rng}) : spiral = Spiral(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double outer = 150;
  static const double inner = 40;
  static const double flat = 0.38;
  static const double thickness = 16;
  static const double ballRadius = 13;

  /// Where on its ring the ball sits, between the pole and the rim.
  static const double ballReach = 96;

  /// Screen height of the ball's resting point when the camera has caught up.
  static const double anchorY = -90;

  final Spiral spiral;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Camera height in tower space; only ever moves down.
  double camY = 0;
  double squash = 0;
  double time = 0;

  /// Rings that just broke, and how long ago, for the shatter effect.
  final Map<int, double> shattering = {};
  double? _endTimer;

  @override
  String get scoreKey => 'spiral_drop';

  @override
  Color backgroundColor() => const Color(0xFF1A1033);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SpiralView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    spiral.reset();
    camY = spiral.ballY;
    squash = 0;
    shattering.clear();
    _endTimer = null;
    _updateStatus();
  }

  void _updateStatus() {
    final s = spiral.streak;
    status.value = s >= Spiral.smashStreak ? 'SMASH ready!' : (s > 0 ? 'Streak ×${s + 1}' : 'Drag to spin');
  }

  /// Screen y for a tower-space height.
  double screenY(double towerY) => towerY - camY + anchorY;

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (isGameOver.value || paused) return;
    spiral.spin(event.canvasDelta.x * 0.011);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final left = {LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA}.contains(event.logicalKey);
    final right = {LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD}.contains(event.logicalKey);
    if (!left && !right) return KeyEventResult.ignored;
    if (event is KeyDownEvent || event is KeyRepeatEvent) spiral.spin(left ? -0.26 : 0.26);
    return KeyEventResult.handled;
  }

  Vector2 get ballScreen => Vector2(0, screenY(spiral.ballY) + ballReach * flat - ballRadius);

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    for (final k in shattering.keys.toList()) {
      shattering[k] = shattering[k]! + dt;
      if (shattering[k]! > 0.5) shattering.remove(k);
    }
    squash = max(0, squash - dt * 5);
    if (isGameOver.value) return;

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.1) endGame();
      return;
    }

    final ring = spiral.nextRing;
    final landing = spiral.step(min(dt, 1 / 30));
    switch (landing) {
      case Landing.pass:
        shattering[ring] = 0;
        addScore(spiral.streak);
        sfx(spiral.streak >= 3 ? Sfx.powerup : Sfx.pop, volume: 0.7);
        if (spiral.streak >= 2) {
          world.add(FloatingText('+${spiral.streak}', at: ballScreen - Vector2(46, 10), color: const Color(0xFFFFE066), fontSize: 18));
        }
        buzz();
      case Landing.smash:
        shattering[ring] = 0;
        addScore(5);
        sfx(Sfx.explosion);
        shake(6);
        buzz(heavy: true);
        world.add(Burst(at: ballScreen + Vector2(0, 12), color: const Color(0xFFFF9F43), count: 24, speed: 220, size: 5));
        world.add(FloatingText('SMASH +5', at: ballScreen - Vector2(0, 30), color: const Color(0xFFFF9F43), fontSize: 22));
      case Landing.bounce:
        squash = 1;
        sfx(Sfx.bounce, volume: 0.5);
        world.add(Burst(at: ballScreen + Vector2(0, ballRadius), color: SpiralView.ringColour(ring), count: 6, speed: 70, size: 3));
      case Landing.crash:
        squash = 1;
        sfx(Sfx.crash);
        shake(12);
        buzz(heavy: true);
        world.add(Burst(at: ballScreen, color: const Color(0xFFFF4757), count: 30, speed: 230, size: 5));
        status.value = 'Hit red! ${spiral.ringsPassed} rings';
        _endTimer = 0;
        return;
      case Landing.none:
        break;
    }
    if (landing != Landing.none) _updateStatus();

    // Follow the ball down, never back up.
    final target = max(camY, spiral.ballY);
    camY += (target - camY) * min(1.0, dt * 8);
  }
}

class SpiralView extends Component with HasGameReference<SpiralDropGame> {
  static Color ringColour(int n) => HSVColor.fromAHSV(1, (190 + n * 11) % 360, 0.45, 0.95).toColor();
  static const _danger = Color(0xFFFF4757);

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.spiral;
    final view = g.camera.visibleWorldRect;

    // Background deepens as you fall.
    final depth = (s.ringsPassed / 60).clamp(0.0, 1.0);
    canvas.drawRect(
      view,
      Paint()
        ..shader = ui.Gradient.linear(view.topCenter, view.bottomCenter, [
          Color.lerp(const Color(0xFF3A2A7A), const Color(0xFF0D0A26), depth)!,
          Color.lerp(const Color(0xFF1A1033), const Color(0xFF05040F), depth)!,
        ]),
    );

    const pole = SpiralDropGame.inner;
    final polePaint = Paint()
      ..shader = ui.Gradient.linear(const Offset(-pole, 0), const Offset(pole, 0), [const Color(0xFFDCD6F7), const Color(0xFFFFFFFF), const Color(0xFFB8AEE8)], [0, 0.4, 1]);
    canvas.drawRect(Rect.fromLTRB(-pole, view.top, pole, view.bottom), polePaint);

    final first = max(0, ((g.camY - 450) / Spiral.ringGap).floor());
    final last = ((g.camY + 520) / Spiral.ringGap).ceil();
    for (var n = first; n <= last && n < s.rings.length; n++) {
      final ring = s.rings[n];
      final y = g.screenY(n * Spiral.ringGap);
      final age = g.shattering[n];
      if (ring.broken && age == null) continue;
      final grow = age == null ? 1.0 : 1 + age * 1.2;
      final alpha = age == null ? 1.0 : (1 - age / 0.5).clamp(0.0, 1.0);
      final drop = age == null ? 0.0 : age * age * 400;
      _ring(canvas, ring, n, y + drop, back: true, grow: grow, alpha: alpha);
      // The pole hides the back half of the ring.
      canvas.drawRect(Rect.fromLTRB(-pole, y - SpiralDropGame.outer * SpiralDropGame.flat - 2, pole, y + 1), polePaint);
      _ring(canvas, ring, n, y + drop, back: false, grow: grow, alpha: alpha);
    }

    _ball(canvas, g);
  }

  void _ring(Canvas canvas, SpiralRing ring, int n, double y, {required bool back, double grow = 1, double alpha = 1}) {
    final g = game;
    const sa = 2 * pi / Spiral.slicesPerRing;
    final ro = SpiralDropGame.outer * grow, ri = SpiralDropGame.inner * grow;
    const fl = SpiralDropGame.flat, th = SpiralDropGame.thickness;
    final base = ringColour(n);

    Offset pt(double a, double r, double dy) => Offset(cos(a) * r, sin(a) * r * fl + y + dy);

    for (var i = 0; i < Spiral.slicesPerRing; i++) {
      final slice = ring.slices[i];
      if (slice == Slice.gap) continue;
      final a0 = i * sa + g.spiral.rotation, a1 = a0 + sa;
      final isFront = sin((a0 + a1) / 2) > 0;
      if (isFront == back) continue;

      final top = slice == Slice.danger ? _danger : base;
      final side = Color.lerp(top, const Color(0xFF000000), 0.35)!;
      const steps = 6;

      // Rim thickness, only visible on the front.
      if (!back) {
        final band = Path();
        for (var k = 0; k <= steps; k++) {
          final a = a0 + sa * k / steps;
          final p = pt(a, ro, 0);
          k == 0 ? band.moveTo(p.dx, p.dy) : band.lineTo(p.dx, p.dy);
        }
        for (var k = steps; k >= 0; k--) {
          final p = pt(a0 + sa * k / steps, ro, th);
          band.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(band..close(), Paint()..color = side.withValues(alpha: alpha));
      }

      final face = Path();
      for (var k = 0; k <= steps; k++) {
        final p = pt(a0 + sa * k / steps, ro, 0);
        k == 0 ? face.moveTo(p.dx, p.dy) : face.lineTo(p.dx, p.dy);
      }
      for (var k = steps; k >= 0; k--) {
        final p = pt(a0 + sa * k / steps, ri, 0);
        face.lineTo(p.dx, p.dy);
      }
      // Slightly darker toward the back for depth.
      final shade = Color.lerp(top, const Color(0xFF1A1033), back ? 0.25 : 0)!;
      canvas.drawPath(face..close(), Paint()..color = shade.withValues(alpha: alpha));
      canvas.drawPath(face, Paint()
        ..color = const Color(0x22000000).withValues(alpha: 0.13 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1);
    }
  }

  void _ball(Canvas canvas, SpiralDropGame g) {
    if (g.isGameOver.value) return;
    final p = g.ballScreen.toOffset();
    const r = SpiralDropGame.ballRadius;
    final hot = g.spiral.streak >= Spiral.smashStreak;
    if (hot) {
      // A fiery trail when a smash is ready.
      for (var k = 1; k <= 5; k++) {
        canvas.drawCircle(p.translate(0, -k * 9.0), r * (1 - k * 0.15), Paint()..color = const Color(0xFFFF9F43).withValues(alpha: 0.5 - k * 0.08));
      }
    }
    final sq = g.squash;
    final w = r * 2 * (1 + sq * 0.3), h = r * 2 * (1 - sq * 0.3);
    final c = p.translate(0, sq * r * 0.3);
    canvas.drawOval(Rect.fromCenter(center: c, width: w, height: h), Paint()..color = hot ? const Color(0xFFFF9F43) : const Color(0xFFFF6FB5));
    canvas.drawCircle(c.translate(-4, -4), 4, Paint()..color = const Color(0x99FFFFFF));
  }
}
