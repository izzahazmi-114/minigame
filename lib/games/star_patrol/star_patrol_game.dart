import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'space_logic.dart';

/// Star Patrol: steer your ship and blast waves of invaders. It fires on
/// its own; you just dodge and aim.
class StarPatrolGame extends FlameGame with DragCallbacks, KeyboardEvents, MiniGame<World> {
  StarPatrolGame({Random? rng}) : battle = SpaceBattle(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);

  final SpaceBattle battle;
  final ValueNotifier<String> status = ValueNotifier('');
  double time = 0;
  int _keyDir = 0;
  double? _endTimer;
  String banner = '';
  double _bannerTime = 0;

  @override
  String get scoreKey => 'star_patrol';

  @override
  Color backgroundColor() => const Color(0xFF070B1E);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SpaceView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    battle.reset();
    _endTimer = null;
    banner = '';
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Wave ${max(1, battle.wave)} · Lives ${battle.lives}';

  void _showBanner(String text) {
    banner = text;
    _bannerTime = 1.6;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (isGameOver.value || paused) return;
    // Convert screen pixels to world units so the ship follows the finger.
    final scale = camera.viewfinder.zoom;
    battle.moveShip(event.canvasDelta.x / scale * 1.2);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft) || keysPressed.contains(LogicalKeyboardKey.keyA);
    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight) || keysPressed.contains(LogicalKeyboardKey.keyD);
    _keyDir = (right ? 1 : 0) - (left ? 1 : 0);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    _bannerTime = max(0, _bannerTime - dt);
    if (isGameOver.value) return;

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.4) endGame();
      return;
    }

    if (_keyDir != 0) battle.moveShip(_keyDir * 320 * dt);
    final waveBefore = battle.wave;
    final ev = battle.step(min(dt, 1 / 30));

    for (final e in ev.destroyed) {
      addScore(e.points);
      sfx(e.kind == EnemyKind.boss ? Sfx.explosion : Sfx.pop, volume: e.kind == EnemyKind.boss ? 1 : 0.5);
      final at = Vector2(e.x, e.y);
      if (e.kind == EnemyKind.boss) {
        shake(14);
        buzz(heavy: true);
        world.add(Burst(at: at, color: const Color(0xFFFFD447), count: 50, speed: 300, size: 6));
        world.add(Burst(at: at, color: const Color(0xFFFF7043), count: 30, speed: 200, size: 5));
        world.add(FloatingText('+${e.points}', at: at - Vector2(0, 40), color: const Color(0xFFFFD447), fontSize: 30));
        _showBanner('Boss down!');
      } else {
        world.add(Burst(at: at, color: SpaceView.enemyColour(e.kind), count: 14, speed: 150));
      }
    }
    for (final (x, y) in ev.hits) {
      world.add(Burst(at: Vector2(x, y), color: const Color(0xFFB3E5FC), count: 3, speed: 60, size: 2));
    }
    for (final p in ev.powerUps) {
      buzz();
      sfx(Sfx.powerup);
      world.add(FloatingText(p == PowerKind.shield ? 'Shield!' : 'Triple shot!', at: Vector2(battle.shipX, SpaceBattle.shipY - 50), color: const Color(0xFF80DEEA)));
    }
    if (ev.shieldBroke) {
      shake(5);
      sfx(Sfx.hit);
      world.add(Burst(at: Vector2(battle.shipX, SpaceBattle.shipY), color: const Color(0xFF80DEEA), count: 20, speed: 160));
    }
    if (ev.playerHit) {
      shake(10);
      sfx(Sfx.crash);
      buzz(heavy: true);
      world.add(Burst(at: Vector2(battle.shipX, SpaceBattle.shipY), color: const Color(0xFFFF5252), count: 24, speed: 200, size: 5));
    }
    if (ev.bossArrived) {
      _showBanner('Boss incoming!');
      sfx(Sfx.engine);
      shake(6);
    } else if (battle.wave != waveBefore && battle.wave > 1) {
      _showBanner('Wave ${battle.wave}');
      sfx(Sfx.levelup, volume: 0.6);
    }
    _updateStatus();

    if (battle.gameOver) {
      status.value = 'Ship lost on wave ${battle.wave}';
      _showBanner('Game over');
      _endTimer = 0;
    }
  }
}

class SpaceView extends Component with HasGameReference<StarPatrolGame> {
  static Color enemyColour(EnemyKind k) => switch (k) {
    EnemyKind.drone => const Color(0xFFFF5252),
    EnemyKind.weaver => const Color(0xFF69F0AE),
    EnemyKind.gunner => const Color(0xFFB388FF),
    EnemyKind.boss => const Color(0xFFFFAB40),
  };

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.battle;
    final view = g.camera.visibleWorldRect;

    // Three layers of stars drifting at different speeds.
    final rng = Random(5);
    for (var layer = 1; layer <= 3; layer++) {
      final paint = Paint()..color = Color.fromRGBO(255, 255, 255, 0.25 + layer * 0.2);
      for (var i = 0; i < 40; i++) {
        final x = view.left + rng.nextDouble() * view.width;
        final y = (rng.nextDouble() * view.height + g.time * 30 * layer) % view.height + view.top;
        canvas.drawCircle(Offset(x, y), layer * 0.6, paint);
      }
    }

    for (final p in b.powerUps) {
      final c = Offset(p.x, p.y);
      final glow = 14 + sin(g.time * 6) * 2;
      canvas.drawCircle(c, glow, Paint()..color = const Color(0x3380DEEA));
      canvas.drawCircle(c, 12, Paint()..color = p.kind == PowerKind.shield ? const Color(0xFF26C6DA) : const Color(0xFFFFCA28));
      drawCenteredText(canvas, p.kind == PowerKind.shield ? 'S' : '3', c, color: const Color(0xFF0D1B2A), size: 14);
    }

    final shot = Paint()
      ..color = const Color(0xFF80D8FF)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final s in b.shots) {
      canvas.drawLine(Offset(s.x, s.y), Offset(s.x - s.vx * 0.015, s.y - s.vy * 0.015), shot);
    }
    for (final s in b.enemyShots) {
      canvas.drawCircle(Offset(s.x, s.y), 6, Paint()..color = const Color(0x55FF9100));
      canvas.drawCircle(Offset(s.x, s.y), 3.5, Paint()..color = const Color(0xFFFFD180));
    }

    for (final e in b.enemies) {
      _enemy(canvas, e, g.time);
    }

    if (!b.gameOver && (b.invulnerable <= 0 || g.time % 0.16 < 0.1)) _ship(canvas, b, g.time);

    // Lives along the bottom.
    for (var i = 0; i < b.lives; i++) {
      _miniShip(canvas, Offset(view.left + 26 + i * 26, SpaceBattle.shipY + 70));
    }

    if (g._bannerTime > 0 && g.banner.isNotEmpty) {
      drawCenteredText(canvas, g.banner, const Offset(0, -60), color: const Color(0xFFFFFFFF).withValues(alpha: min(1.0, g._bannerTime * 2)), size: 34);
    }
  }

  void _ship(Canvas canvas, SpaceBattle b, double time) {
    final c = Offset(b.shipX, SpaceBattle.shipY);
    final flame = 10 + sin(time * 40) * 3;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 6, c.dy + 14)
        ..lineTo(c.dx, c.dy + 14 + flame)
        ..lineTo(c.dx + 6, c.dy + 14)
        ..close(),
      Paint()..color = const Color(0xFFFFAB40),
    );
    final hull = Path()
      ..moveTo(c.dx, c.dy - 24)
      ..lineTo(c.dx + 8, c.dy - 6)
      ..lineTo(c.dx + 22, c.dy + 10)
      ..lineTo(c.dx + 8, c.dy + 14)
      ..lineTo(c.dx - 8, c.dy + 14)
      ..lineTo(c.dx - 22, c.dy + 10)
      ..lineTo(c.dx - 8, c.dy - 6)
      ..close();
    canvas.drawPath(hull, Paint()..color = const Color(0xFFECEFF1));
    canvas.drawPath(hull, Paint()
      ..color = const Color(0xFF546E7A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, -6), width: 8, height: 14), Paint()..color = const Color(0xFF29B6F6));
    canvas.drawRect(Rect.fromLTWH(c.dx - 20, c.dy + 4, 4, 6), Paint()..color = const Color(0xFFE53935));
    canvas.drawRect(Rect.fromLTWH(c.dx + 16, c.dy + 4, 4, 6), Paint()..color = const Color(0xFFE53935));
    if (b.shield) {
      canvas.drawCircle(c, 30 + sin(time * 5) * 1.5, Paint()
        ..color = const Color(0x8880DEEA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
      canvas.drawCircle(c, 30, Paint()..color = const Color(0x1A80DEEA));
    }
  }

  void _miniShip(Canvas canvas, Offset c) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - 9)
        ..lineTo(c.dx + 8, c.dy + 6)
        ..lineTo(c.dx - 8, c.dy + 6)
        ..close(),
      Paint()..color = const Color(0xFFECEFF1),
    );
  }

  void _enemy(Canvas canvas, Enemy e, double time) {
    final c = Offset(e.x, e.y);
    final col = enemyColour(e.kind);
    final dark = Color.lerp(col, const Color(0xFF000000), 0.45)!;
    switch (e.kind) {
      case EnemyKind.drone:
        canvas.drawOval(Rect.fromCenter(center: c, width: 36, height: 16), Paint()..color = dark);
        canvas.drawOval(Rect.fromCenter(center: c.translate(0, -3), width: 32, height: 12), Paint()..color = col);
        canvas.drawOval(Rect.fromCenter(center: c.translate(0, -8), width: 14, height: 12), Paint()..color = const Color(0xCCB3E5FC));
        for (var k = -1; k <= 1; k++) {
          canvas.drawCircle(c.translate(k * 10.0, 2), 2, Paint()..color = (time * 4 + k).floor().isEven ? const Color(0xFFFFFF8D) : dark);
        }
      case EnemyKind.weaver:
        final flap = sin(time * 14) * 4;
        for (final s in [-1.0, 1.0]) {
          canvas.drawOval(Rect.fromCenter(center: c.translate(s * 13, -2 + flap * s * 0.3), width: 16, height: 10 + flap), Paint()..color = col.withValues(alpha: 0.6));
        }
        canvas.drawOval(Rect.fromCenter(center: c, width: 14, height: 24), Paint()..color = col);
        canvas.drawCircle(c.translate(-3, 6), 2, Paint()..color = const Color(0xFF000000));
        canvas.drawCircle(c.translate(3, 6), 2, Paint()..color = const Color(0xFF000000));
      case EnemyKind.gunner:
        final body = Path()
          ..moveTo(c.dx, c.dy + 20)
          ..lineTo(c.dx + 20, c.dy - 4)
          ..lineTo(c.dx + 12, c.dy - 16)
          ..lineTo(c.dx - 12, c.dy - 16)
          ..lineTo(c.dx - 20, c.dy - 4)
          ..close();
        canvas.drawPath(body, Paint()..color = col);
        canvas.drawPath(body, Paint()
          ..color = dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
        canvas.drawCircle(c.translate(0, -2), 6, Paint()..color = const Color(0xFFFF5252));
        _hpBar(canvas, e, c.translate(0, -26), 30);
      case EnemyKind.boss:
        final body = Path()
          ..moveTo(c.dx - 60, c.dy - 10)
          ..lineTo(c.dx - 36, c.dy - 34)
          ..lineTo(c.dx + 36, c.dy - 34)
          ..lineTo(c.dx + 60, c.dy - 10)
          ..lineTo(c.dx + 30, c.dy + 30)
          ..lineTo(c.dx - 30, c.dy + 30)
          ..close();
        canvas.drawPath(body, Paint()..color = dark);
        canvas.drawPath(body.shift(const Offset(0, -4)), Paint()..color = col);
        canvas.drawCircle(c.translate(0, -6), 14 + sin(time * 6) * 2, Paint()..color = const Color(0xFFFF1744));
        canvas.drawCircle(c.translate(0, -6), 7, Paint()..color = const Color(0xFFFFEBEE));
        for (final s in [-1.0, 1.0]) {
          canvas.drawRect(Rect.fromCenter(center: c.translate(s * 34, 26), width: 10, height: 16), Paint()..color = dark);
        }
        _hpBar(canvas, e, c.translate(0, -48), 110);
    }
  }

  void _hpBar(Canvas canvas, Enemy e, Offset at, double width) {
    if (e.hp >= e.maxHp && e.kind != EnemyKind.boss) return;
    final r = Rect.fromCenter(center: at, width: width, height: 5);
    canvas.drawRect(r, Paint()..color = const Color(0x66FFFFFF));
    canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width * e.hp / e.maxHp, r.height), Paint()..color = const Color(0xFF76FF03));
  }
}
