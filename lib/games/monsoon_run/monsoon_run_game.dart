import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'monsoon_logic.dart';

/// Monsoon Run: the flood is rising. Jump across the rooftops and stay out
/// of the water.
class MonsoonRunGame extends FlameGame with MiniGame<World> {
  MonsoonRunGame({Random? rng}) : run = MonsoonRun(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);

  final MonsoonRun run;
  int _scored = 0;

  @override
  String get scoreKey => 'monsoon_run';

  @override
  Color backgroundColor() => const Color(0xFF2A3A55);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(MonsoonView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    run.reset();
    _scored = 0;
    camera.viewfinder.position = Vector2(run.position.x + 100, 0);
  }

  @override
  void onPress() {
    if (isGameOver.value || paused) return;
    if (run.press()) sfx(Sfx.jump, volume: 0.6);
  }

  @override
  void onRelease() {
    if (isGameOver.value) return;
    run.release();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final events = run.step(min(dt, 1 / 30));
    for (final e in events) {
      switch (e) {
        case MonsoonEvent.kuih:
          sfx(Sfx.eat);
          world.add(Burst(at: run.position.clone(), color: const Color(0xFFFF8FB1), count: 12, speed: 140));
          world.add(FloatingText('+10', at: run.position - Vector2(0, 30), color: const Color(0xFFFFD447)));
        case MonsoonEvent.umbrella:
          sfx(Sfx.powerup);
          world.add(FloatingText('Umbrella!', at: run.position - Vector2(0, 40), color: const Color(0xFFFFD447)));
        case MonsoonEvent.saved:
          sfx(Sfx.whoosh);
          buzz();
          world.add(FloatingText('Saved!', at: run.position - Vector2(0, 40), color: const Color(0xFFB3E5FC), fontSize: 28));
        case MonsoonEvent.land:
          sfx(Sfx.thud, volume: 0.3);
        case MonsoonEvent.drowned:
          sfx(Sfx.splash);
          world.add(Burst(at: Vector2(run.position.x, run.waterY), color: const Color(0xFFB3E5FC), count: 30, speed: 240, size: 5));
        case MonsoonEvent.jump:
          break;
      }
    }

    final total = run.meters + run.kuihEaten * 10;
    if (total > _scored) {
      addScore(total - _scored);
      _scored = total;
    }
    if (run.dead) {
      endGame();
      return;
    }

    final view = camera.viewfinder.position;
    // Keep the water near the bottom of the screen, but follow big climbs.
    final targetY = min(run.waterY - 260, run.position.y + 120);
    view.x += (run.position.x + 100 - view.x) * min(1.0, dt * 6);
    view.y += (targetY - view.y) * min(1.0, dt * 2);
    camera.viewfinder.position = view;
  }
}

class MonsoonView extends Component with HasGameReference<MonsoonRunGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final run = game.run;
    final view = game.camera.visibleWorldRect;

    // Stormy dusk sky.
    canvas.drawRect(
      view,
      Paint()
        ..shader = Gradient.linear(view.topCenter, view.bottomCenter, const [Color(0xFF1E2B45), Color(0xFF4F6A8F)]),
    );
    // Distant hills, drifting slowly.
    final hills = Paint()..color = const Color(0xFF2E4160);
    final hx = view.left - (view.left * 0.3) % 260;
    for (var x = hx - 260; x < view.right + 260; x += 260) {
      canvas.drawCircle(Offset(x, run.waterY - 60), 170, hills);
    }

    for (final r in run.roofs) {
      if (r.right < view.left - 20 || r.left > view.right + 20) continue;
      _drawHouse(canvas, r, run.waterY);
    }

    for (final p in run.pickups) {
      if (p.pos.x < view.left - 30 || p.pos.x > view.right + 30) continue;
      final bob = sin(_time * 4 + p.pos.x) * 4;
      final c = Offset(p.pos.x, p.pos.y + bob);
      if (p.kind == PickupKind.kuih) {
        // Kuih lapis: a little striped square.
        const colors = [Color(0xFFE0457B), Color(0xFFFFF3E0), Color(0xFF7CB342)];
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(Rect.fromLTWH(c.dx - 10, c.dy - 9 + i * 6, 20, 6), Paint()..color = colors[i]);
        }
      } else {
        _drawUmbrella(canvas, c, 16, const Color(0xFFFFD447));
      }
    }

    _drawPlayer(canvas, run);

    // Muddy flood water with a wavy surface.
    final water = Path()..moveTo(view.left, view.bottom + 10);
    for (var x = view.left; x <= view.right + 10; x += 10) {
      water.lineTo(x, run.waterY + sin(x / 30 + _time * 3) * 4);
    }
    water
      ..lineTo(view.right + 10, view.bottom + 10)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xCC6B5A3E));
    canvas.drawRect(
      Rect.fromLTRB(view.left, run.waterY + 14, view.right, view.bottom + 10),
      Paint()..color = const Color(0x664A3B26),
    );

    // Rain streaks, fixed to the screen.
    final rain = Paint()
      ..color = const Color(0x55CFE3FF)
      ..strokeWidth = 1.5;
    for (var i = 0; i < 70; i++) {
      final x = view.left + (i * 53.0 + _time * 90) % view.width;
      final y = view.top + (i * 97.0 + _time * 700) % view.height;
      canvas.drawLine(Offset(x, y), Offset(x - 6, y + 18), rain);
    }
  }

  void _drawHouse(Canvas canvas, Roof r, double waterY) {
    final flooded = r.top >= waterY;
    final wall = Paint()..color = flooded ? const Color(0xFF4A4A55) : const Color(0xFFB98B5E);
    canvas.drawRect(Rect.fromLTRB(r.left + 8, r.top, r.right - 8, waterY + 400), wall);
    // Windows.
    final win = Paint()..color = const Color(0xFFFFD98A);
    for (var y = r.top + 30; y < waterY; y += 60) {
      for (var x = r.left + 26; x < r.right - 40; x += 56) {
        canvas.drawRect(Rect.fromLTWH(x, y, 22, 26), win);
      }
    }
    // Zinc roof with ridges.
    final roof = Paint()..color = flooded ? const Color(0xFF5D6670) : const Color(0xFF9AA7B4);
    canvas.drawRect(Rect.fromLTWH(r.left, r.top - 4, r.width, 12), roof);
    final ridge = Paint()
      ..color = const Color(0xFF6E7B88)
      ..strokeWidth = 2;
    for (var x = r.left + 8; x < r.right; x += 12) {
      canvas.drawLine(Offset(x, r.top - 4), Offset(x, r.top + 8), ridge);
    }
  }

  void _drawPlayer(Canvas canvas, MonsoonRun run) {
    final p = run.position.toOffset();
    final legSwing = run.onGround ? sin(_time * 18) * 6 : 4.0;
    final leg = Paint()
      ..color = const Color(0xFF263238)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p + const Offset(0, 6), p + Offset(-legSwing, MonsoonRun.radius), leg);
    canvas.drawLine(p + const Offset(0, 6), p + Offset(legSwing, MonsoonRun.radius), leg);
    canvas.drawCircle(p, 10, Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(p + const Offset(2, -14), 8, Paint()..color = const Color(0xFFFFCC99));
    if (run.hasUmbrella) _drawUmbrella(canvas, p + const Offset(0, -28), 20, const Color(0xFFFFD447));
  }

  void _drawUmbrella(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), pi, pi, true, Paint()..color = color);
    canvas.drawLine(
      c,
      c + Offset(0, r),
      Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 2,
    );
  }
}
