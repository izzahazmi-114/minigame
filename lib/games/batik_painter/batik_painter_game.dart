import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'batik_logic.dart';

/// Batik Painter: drop the dye and stop it right at the wax line. Hold too
/// long and it bleeds.
class BatikPainterGame extends FlameGame with TapCallbacks, MiniGame<World> {
  BatikPainterGame({Random? rng}) : batik = BatikPainter(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);

  /// Where the fill meter sits, above the cloth.
  static const double meterY = -250;
  static const double timerY = -285;

  final BatikPainter batik;
  final ValueNotifier<String> status = ValueNotifier('');
  int _scored = 0;
  double _overTime = 0;

  /// How long the last mistake shows before the game ends.
  static const double endPause = 0.9;

  @override
  String get scoreKey => 'batik_painter';

  @override
  Color backgroundColor() => const Color(0xFF2B1B3D);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(BatikView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    batik.reset();
    _scored = 0;
    _overTime = 0;
    _updateStatus();
  }

  void _updateStatus() {
    final hearts = '❤' * max(0, batik.lives);
    status.value = 'Cloth ${batik.cloth} · $hearts · ${max(0, batik.timeLeft.ceil())}s';
  }

  @override
  void onTapDown(TapDownEvent event) {
    final v = camera.globalToLocal(event.canvasPosition);
    pressAt(Offset(v.x, v.y));
  }

  @override
  void onRelease() => releaseDye();

  /// Starts dyeing the section under [p] (world coordinates).
  void pressAt(Offset p) {
    if (isGameOver.value || paused) return;
    if (batik.press(p)) {
      sfx(Sfx.pour, volume: 0.5);
      buzz();
    }
  }

  /// Stops the dye and shows how well it went.
  void releaseDye() {
    if (isGameOver.value) return;
    final i = batik.active;
    final r = batik.release();
    if (r == null || i == null) return;
    _syncScore();
    final at = Vector2(batik.sections[i].center.dx, batik.sections[i].center.dy);
    switch (r) {
      case SectionResult.perfect:
        sfx(Sfx.star);
        world.add(FloatingText('Perfect!', at: at, color: const Color(0xFFFFD447), fontSize: 26));
        world.add(Burst(at: at, color: const Color(0xFFFFD447), count: 18, speed: 160));
      case SectionResult.good:
        sfx(Sfx.pop);
        world.add(FloatingText('Good', at: at, color: const Color(0xFFFFFFFF)));
      case SectionResult.weak:
        sfx(Sfx.tap);
        world.add(FloatingText('Weak', at: at, color: const Color(0xFFB0BEC5)));
      case SectionResult.bleed:
        break;
    }
  }

  void _syncScore() {
    if (batik.points > _scored) {
      addScore(batik.points - _scored);
      _scored = batik.points;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    if (batik.over) {
      // Let the last bleed or "Time's up!" show before the game-over panel.
      _overTime += dt;
      if (_overTime >= endPause) endGame();
      return;
    }
    final bleeding = batik.active;
    for (final e in batik.step(min(dt, 1 / 30))) {
      switch (e) {
        case BatikEvent.bleed:
          sfx(Sfx.error);
          shake(8);
          buzz(heavy: true);
          if (bleeding != null) {
            final c = batik.sections[bleeding].center;
            world.add(FloatingText('Bleed!', at: Vector2(c.dx, c.dy), color: const Color(0xFFFF6B6B), fontSize: 26));
          }
        case BatikEvent.clothDone:
          sfx(Sfx.success);
          world.add(FloatingText('Cloth done!', at: Vector2(0, -200), color: const Color(0xFFFFD447), fontSize: 30, life: 1.4));
        case BatikEvent.timeUp:
          sfx(Sfx.lose);
          world.add(FloatingText("Time's up!", at: Vector2(0, -200), color: const Color(0xFFFF6B6B), fontSize: 30, life: 1.4));
        case BatikEvent.gameOver:
          break;
      }
    }
    _syncScore();
    _updateStatus();
  }
}

class BatikView extends Component with HasGameReference<BatikPainterGame> {
  @override
  void render(Canvas canvas) {
    final b = game.batik;

    // Cream cotton with a faint woven border.
    final cloth = RRect.fromRectAndRadius(const Rect.fromLTRB(-200, -200, 200, 200), const Radius.circular(10));
    canvas.drawRRect(cloth, Paint()..color = const Color(0xFFF6EBD4));
    final border = Paint()
      ..color = const Color(0x338B5A2B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawRRect(cloth.deflate(8), border);

    for (var i = 0; i < b.sections.length; i++) {
      _drawSection(canvas, b.sections[i], active: b.active == i);
    }

    _drawMeter(canvas, b);
    _drawTimer(canvas, b);

    if (b.active == null && !game.isGameOver.value) {
      drawCenteredText(canvas, 'Hold a section to drop the dye', const Offset(0, 240), color: const Color(0xCCFFFFFF), size: 15, weight: FontWeight.w600);
    }
  }

  double _reach(BatikSection s, Offset from) {
    var r = 0.0;
    for (final v in s.outline) {
      r = max(r, (v - from).distance);
    }
    return r;
  }

  void _drawSection(Canvas canvas, BatikSection s, {required bool active}) {
    final path = Path()..addPolygon(s.outline, true);
    // The colour it wants, as a faint tint.
    canvas.drawPath(path, Paint()..color = s.color.withAlpha(s.done ? 0 : 0x38));

    final drop = s.dropAt;
    if (drop != null) {
      final reach = _reach(s, drop);
      final full = s.result == SectionResult.bleed || s.result == SectionResult.good || s.result == SectionResult.perfect;
      if (s.result == SectionResult.bleed) {
        // Dye spilled over the wax.
        canvas.drawCircle(drop, reach * 0.55, Paint()..color = s.color.withAlpha(0x88));
      }
      canvas.save();
      canvas.clipPath(path);
      if (full) {
        canvas.drawPath(path, Paint()..color = s.color);
      } else {
        canvas.drawCircle(drop, min(1.0, s.fill) * reach, Paint()..color = s.color);
      }
      canvas.restore();
    }

    // Wax lines.
    canvas.drawPath(
      path,
      Paint()
        ..color = active ? const Color(0xFFFFFFFF) : const Color(0xFF3E2417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 5 : 3.5
        ..strokeJoin = StrokeJoin.round,
    );
    if (s.result == SectionResult.perfect) {
      drawCenteredText(canvas, '★', s.center, color: const Color(0xFFFFE58A), size: 16);
    }
  }

  void _drawMeter(Canvas canvas, BatikPainter b) {
    const left = -170.0, width = 340.0, y = BatikPainterGame.meterY;
    final bar = Rect.fromLTWH(left, y - 9, width, 18);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(9)), Paint()..color = const Color(0x33FFFFFF));
    // Good and perfect zones.
    canvas.drawRect(Rect.fromLTRB(left + width * BatikPainter.goodAt, y - 9, left + width, y + 9), Paint()..color = const Color(0x8866BB6A));
    canvas.drawRect(Rect.fromLTRB(left + width * BatikPainter.perfectAt, y - 9, left + width, y + 9), Paint()..color = const Color(0xCCFFD447));
    final i = b.active;
    if (i != null) {
      final s = b.sections[i];
      final x = left + width * min(1.0, s.fill);
      canvas.drawRect(Rect.fromLTRB(left, y - 5, x, y + 5), Paint()..color = s.color);
      canvas.drawLine(Offset(x, y - 14), Offset(x, y + 14), Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 3);
    }
    drawCenteredText(canvas, 'Let go here', Offset(left + width * 0.925, y + 24), color: const Color(0xAAFFFFFF), size: 12, weight: FontWeight.w600);
  }

  void _drawTimer(Canvas canvas, BatikPainter b) {
    const left = -170.0, width = 340.0, y = BatikPainterGame.timerY;
    final t = (b.timeLeft / b.clothTime).clamp(0.0, 1.0);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, y - 4, width, 8), const Radius.circular(4)), Paint()..color = const Color(0x22FFFFFF));
    final color = t < 0.25 ? const Color(0xFFFF6B6B) : const Color(0xFF80CBC4);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, y - 4, width * t, 8), const Radius.circular(4)), Paint()..color = color);
  }
}
