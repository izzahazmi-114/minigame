import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'swing_logic.dart';

/// Rope Swing: hold to grab a branch, release to fly. Swing as far as you can
/// through the jungle and collect bananas on the way.
class RopeSwingGame extends FlameGame with MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);

  final RopeSwing swing = RopeSwing();
  int _scored = 0;

  @override
  String get scoreKey => 'rope_swing';

  @override
  Color backgroundColor() => const Color(0xFF9ED9C5);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(JungleView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    swing.reset();
    _scored = 0;
    camera.viewfinder.position = Vector2(swing.position.x + 80, 0);
  }

  @override
  void onPress() {
    if (isGameOver.value || paused) return;
    if (swing.grab()) sfx(Sfx.swing);
  }

  @override
  void onRelease() {
    if (swing.attached != null && !isGameOver.value) sfx(Sfx.whoosh, volume: 0.5);
    swing.release();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final before = swing.bananas.toList();
    final eaten = swing.step(min(dt, 1 / 30));
    if (eaten > 0) {
      sfx(Sfx.eat);
      for (final b in before.where((b) => !swing.bananas.contains(b))) {
        world.add(Burst(at: b, color: const Color(0xFFFFE14C), count: 12, speed: 140));
      }
    }

    final total = swing.meters + swing.bananasEaten * 5;
    if (total > _scored) {
      addScore(total - _scored);
      _scored = total;
    }

    if (swing.dead) {
      sfx(Sfx.splash);
      world.add(Burst(at: swing.position.clone(), color: const Color(0xFFB3E5FC), count: 30, speed: 220, size: 5));
      endGame();
    }

    final view = camera.viewfinder.position;
    final targetX = swing.position.x + 80;
    // Stay level so the river is always in view; only rise for very high swings.
    final targetY = min(0.0, swing.position.y + 250);
    view.x += (targetX - view.x) * min(1.0, dt * 4);
    view.y += (targetY - view.y) * min(1.0, dt * 2);
    // The getter returns a copy, so the new position must be assigned back.
    camera.viewfinder.position = view;
  }
}

class JungleView extends Component with HasGameReference<RopeSwingGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.swing;
    final view = g.camera.visibleWorldRect;

    _drawBackground(canvas, view);

    // Branches, with the one a grab would catch highlighted.
    final target = s.attached == null ? s.grabTarget : null;
    for (final a in s.anchors) {
      if (a == target) {
        canvas.drawCircle(a.toOffset(), 22 + sin(_time * 8) * 3, Paint()
          ..color = const Color(0x88FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
      _drawBranch(canvas, a);
    }
    if (target != null && !g.isGameOver.value) {
      final dash = Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = 2;
      final d = target - s.position;
      final len = d.length;
      d.scale(1 / len);
      for (var t = 20.0; t < len - 16; t += 16) {
        final p = s.position + d * t;
        canvas.drawCircle(p.toOffset(), 1.8, dash);
      }
    }

    for (final b in s.bananas) {
      _drawBanana(canvas, b);
    }

    final anchor = s.attached;
    if (anchor != null && !g.isGameOver.value) {
      canvas.drawLine(anchor.toOffset(), s.position.toOffset(), Paint()
        ..color = const Color(0xFF8D6E3F)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round);
    }

    if (!g.isGameOver.value) _drawMonkey(canvas, s);

    _drawRiver(canvas, view);
  }

  void _drawBackground(Canvas canvas, Rect view) {
    final camX = view.center.dx;
    // Two layers of hills that scroll slower than the action.
    for (final (depth, color, base) in [
      (0.2, const Color(0xFF7CC4A8), 140.0),
      (0.45, const Color(0xFF56A985), 230.0),
    ]) {
      final path = Path()..moveTo(view.left, view.bottom);
      for (var x = view.left; x <= view.right + 10; x += 10) {
        final wx = x + camX * (1 - depth);
        final y = base - 60 * sin(wx / 180) - 30 * sin(wx / 67);
        path.lineTo(x, y);
      }
      path
        ..lineTo(view.right, view.bottom)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
    // Canopy across the top.
    final leaf = Paint()..color = const Color(0xFF2F7D4F);
    final startX = (view.left / 60).floor() * 60.0;
    for (var x = startX; x < view.right + 60; x += 60) {
      canvas.drawCircle(Offset(x, -360 + 12 * sin(x / 37)), 54, leaf);
    }
  }

  void _drawRiver(Canvas canvas, Rect view) {
    final water = Path()..moveTo(view.left, view.bottom + 200);
    for (var x = view.left; x <= view.right + 8; x += 8) {
      water.lineTo(x, RopeSwing.riverY + 6 * sin(x / 30 + _time * 3));
    }
    water
      ..lineTo(view.right, view.bottom + 200)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xFF3A8FD6));
  }

  void _drawBranch(Canvas canvas, Vector2 a) {
    canvas.drawCircle(a.toOffset(), 12, Paint()..color = const Color(0xFF6D4C2F));
    canvas.drawCircle(a.toOffset(), 6, Paint()..color = const Color(0xFF9C7048));
    canvas.drawOval(Rect.fromCenter(center: Offset(a.x + 14, a.y - 8), width: 18, height: 9), Paint()..color = const Color(0xFF3FA34D));
  }

  void _drawBanana(Canvas canvas, Vector2 b) {
    final bob = sin(_time * 3 + b.x) * 4;
    final rect = Rect.fromCenter(center: Offset(b.x, b.y + bob), width: 30, height: 30);
    canvas.drawArc(rect, 0.3, 2.4, false, Paint()
      ..color = const Color(0xFFFFE14C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);
  }

  void _drawMonkey(Canvas canvas, RopeSwing s) {
    final p = s.position.toOffset();
    const r = RopeSwing.radius;
    final fur = Paint()..color = const Color(0xFF7A4B2A);
    final face = Paint()..color = const Color(0xFFE8C29A);
    final dark = Paint()..color = const Color(0xFF2B1D14);
    final lean = (s.velocity.x / 900).clamp(-0.5, 0.5);

    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(lean);
    canvas.drawCircle(const Offset(-r, -2), r * 0.45, fur);
    canvas.drawCircle(const Offset(r, -2), r * 0.45, fur);
    canvas.drawCircle(Offset.zero, r, fur);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 3), width: r * 1.3, height: r * 1.1), face);
    canvas.drawCircle(const Offset(-5, -1), 2.2, dark);
    canvas.drawCircle(const Offset(5, -1), 2.2, dark);
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, 6), width: 9, height: 6), 0.2, pi - 0.4, false, Paint()
      ..color = dark.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6);
    canvas.restore();
  }
}
