import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'guli_logic.dart';

/// Guli: flick your shooter marble to knock the others out of the ring.
class GuliGame extends FlameGame with DragCallbacks, MiniGame<World> {
  GuliGame({Random? rng}) : guli = Guli(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double clearTime = 1.4;

  final Guli guli;
  final ValueNotifier<String> status = ValueNotifier('');

  Vector2? dragStart;
  Vector2? dragNow;

  /// Time since the ring was cleared, or null.
  double? clearing;

  @override
  String get scoreKey => 'guli';

  @override
  Color backgroundColor() => const Color(0xFFE2C48E);

  Vector2? get pull {
    final a = dragStart, b = dragNow;
    return a == null || b == null ? null : b - a;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(GuliView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    guli.newGame();
    clearing = null;
    dragStart = dragNow = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Round ${guli.round} · ${'●' * guli.lives}${'○' * (Guli.maxLives - guli.lives)}';
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (isGameOver.value || paused || !guli.canShoot || clearing != null) return;
    dragStart = camera.globalToLocal(event.canvasPosition);
    dragNow = dragStart!.clone();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragStart != null) dragNow = camera.globalToLocal(event.canvasEndPosition);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final p = pull;
    dragStart = dragNow = null;
    if (p != null && !isGameOver.value && !paused && guli.shoot(p)) {
      buzz();
      sfx(Sfx.hit);
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    dragStart = dragNow = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final c = clearing;
    if (c != null) {
      clearing = c + dt;
      if (clearing! >= clearTime) {
        clearing = null;
        guli.nextRound();
        _updateStatus();
      }
      return;
    }

    final wasShooting = guli.shotInProgress;
    final out = guli.step(min(dt, 1 / 30));
    for (final p in out) {
      final combo = guli.knockedThisShot;
      final points = 10 * guli.round + (combo - 1) * 5;
      addScore(points);
      buzz();
      sfx(combo > 1 ? Sfx.coin : Sfx.click);
      world.add(Burst(at: p, color: const Color(0xFF4FC3F7), count: 14, speed: 150));
      world.add(FloatingText(combo > 1 ? '+$points ×$combo' : '+$points', at: p - Vector2(0, 16), color: const Color(0xFFFFFFFF)));
    }

    if (wasShooting && !guli.shotInProgress) {
      if (guli.roundClear) {
        final bonus = 25 * guli.round;
        addScore(bonus);
        sfx(Sfx.success);
        world.add(FloatingText('Ring clear! +$bonus', at: Guli.ringCenter.clone(), color: const Color(0xFFFFE14C), fontSize: 28, rise: 70, life: 1.3));
        clearing = 0;
      } else if (guli.knockedThisShot == 0) {
        shake(5);
        sfx(Sfx.error, volume: 0.5);
        world.add(FloatingText('Miss', at: guli.shooter.position - Vector2(0, 20), color: const Color(0xFFE5404F)));
      }
      _updateStatus();
      if (guli.gameOver) endGame();
    }
  }
}

/// Draws the sandy yard, the scratched ring, marbles and the aim guide.
class GuliView extends Component with HasGameReference<GuliGame> {
  static const List<Color> _glass = [
    Color(0xFF3FA9F5),
    Color(0xFFE5404F),
    Color(0xFF3FBF6A),
    Color(0xFFFFB300),
    Color(0xFFB36BFF),
  ];
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final guli = g.guli;
    final view = g.camera.visibleWorldRect;

    // Speckled sand, the same speckles every frame.
    final rng = Random(3);
    final speck = Paint();
    for (var i = 0; i < 260; i++) {
      speck.color = rng.nextBool() ? const Color(0x33A47A3C) : const Color(0x40FFF4D6);
      canvas.drawCircle(
        Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * view.height),
        1 + rng.nextDouble() * 2,
        speck,
      );
    }

    // Low wooden edge of the play area.
    final yard = Rect.fromLTRB(Guli.left, Guli.top, Guli.right, Guli.bottom);
    canvas.drawRRect(
      RRect.fromRectAndRadius(yard.inflate(8), const Radius.circular(10)),
      Paint()
        ..color = const Color(0xFF8A5A2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );

    // The ring, scratched into the sand with a stick.
    final ring = Paint()
      ..color = const Color(0xFF9C7440)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final c = Guli.ringCenter.toOffset();
    for (var pass = 0; pass < 2; pass++) {
      final path = Path();
      for (var a = 0.0; a <= pi * 2 + 0.01; a += 0.05) {
        final r = Guli.ringRadius + sin(a * 7 + pass) * 1.6 + pass * 1.5;
        final p = c + Offset(cos(a) * r, sin(a) * r);
        a == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, ring..strokeWidth = pass == 0 ? 3 : 1.4);
    }
    canvas.drawCircle(c, Guli.ringRadius, Paint()..color = const Color(0x14FFFFFF));

    // Shooting line.
    final line = Guli.shootLine.y + 16;
    for (var x = -60.0; x < 60; x += 12) {
      canvas.drawLine(Offset(x, line), Offset(x + 7, line), Paint()
        ..color = const Color(0xFF9C7440)
        ..strokeWidth = 2.5);
    }

    for (final m in guli.targets) {
      _marble(canvas, m, _glass[m.color]);
    }
    _drawAim(canvas);
    _marble(canvas, guli.shooter, const Color(0xFFECEFF1));
    if (guli.canShoot && g.dragStart == null && g.clearing == null) {
      final pulse = 6 + sin(_time * 4) * 3;
      canvas.drawCircle(guli.shooter.position.toOffset(), guli.shooter.radius + pulse, Paint()
        ..color = const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  void _marble(Canvas canvas, Marble m, Color color) {
    final p = m.position.toOffset();
    final r = m.radius;
    canvas.drawCircle(p.translate(2, 3), r, Paint()..color = const Color(0x40000000));
    canvas.drawCircle(
      p,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [Color.lerp(color, const Color(0xFFFFFFFF), 0.55)!, color, Color.lerp(color, const Color(0xFF000000), 0.35)!],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: p, radius: r)),
    );
    // Swirl inside the glass.
    canvas.drawArc(Rect.fromCircle(center: p, radius: r * 0.55), m.shooter ? 0 : 1.2, 2.2, false, Paint()
      ..color = const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6);
    canvas.drawCircle(p.translate(-r * 0.35, -r * 0.4), r * 0.22, Paint()..color = const Color(0xCCFFFFFF));
  }

  void _drawAim(Canvas canvas) {
    final p = game.pull;
    final guli = game.guli;
    if (p == null || !guli.canShoot) return;
    final shot = Guli.shotFor(p);
    final power = shot.length / Guli.maxShotSpeed;
    if (power < 0.02) return;
    final dir = shot.normalized();
    final start = guli.shooter.position;
    final color = Color.lerp(const Color(0xFFFFFFFF), const Color(0xFFE5404F), power)!;
    final dot = Paint()..color = color;
    final length = 40 + power * 220;
    for (var t = 22.0; t < length; t += 14) {
      canvas.drawCircle((start + dir * t).toOffset(), 3, dot);
    }
    // A thumb pulling back behind the marble.
    final thumb = start - dir * (14 + power * 30);
    canvas.drawCircle(thumb.toOffset(), 9, Paint()..color = const Color(0xAAE8B88A));
    canvas.drawArc(
      Rect.fromCircle(center: start.toOffset(), radius: guli.shooter.radius + 10),
      -pi / 2,
      pi * 2 * power,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }
}
