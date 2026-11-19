import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show HSVColor;

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'stack_logic.dart';

/// Stack Tower: tap to drop the sliding block. Whatever hangs over the edge
/// is cut off, so the tower gets thinner unless you drop perfectly.
class StackTowerGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double blockH = 30;
  static const double baseY = 300;
  static const double swing = 175;

  final StackTower tower = StackTower();
  double movingX = -swing;
  int _dir = 1;
  final List<_Debris> _debris = [];
  double _perfectFlash = 0;

  @override
  String get scoreKey => 'stack_tower';

  @override
  Color backgroundColor() => const Color(0xFF1B2440);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(TowerView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    tower.reset();
    _debris.clear();
    _nextBlock();
    camera.viewfinder.position = Vector2(0, 0);
  }

  static double blockY(int level) => baseY - level * blockH;

  static Color colorFor(int level) =>
      HSVColor.fromAHSV(1, (200 + level * 9) % 360, 0.55, 0.95).toColor();

  void _nextBlock() {
    _dir = tower.height.isEven ? 1 : -1;
    movingX = -swing * _dir;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused) return;
    final level = tower.height + 1;
    final width = tower.top.width;
    final result = tower.drop(movingX);
    final y = blockY(level);

    if (result.missed) {
      sfx(Sfx.crash);
      _debris.add(_Debris(movingX, y, width, colorFor(level), _dir * 60.0));
      endGame();
      return;
    }

    addScore(result.perfect ? 2 : 1);
    sfx(result.perfect ? Sfx.ding : Sfx.place);
    if (result.perfect) {
      _perfectFlash = 0.4;
      world.add(Burst(at: Vector2(result.placed!.x, y), color: const Color(0xFFFFFFFF), count: 14, speed: 160));
    } else {
      final l = result.cutLeft!, r = result.cutRight!;
      _debris.add(_Debris((l + r) / 2, y, r - l, colorFor(level), (l > tower.top.x ? 1 : -1) * 60.0));
    }
    _nextBlock();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _perfectFlash = max(0, _perfectFlash - dt);

    if (!isGameOver.value) {
      movingX += _dir * tower.speed * dt;
      if (movingX.abs() > swing) {
        movingX = swing * movingX.sign;
        _dir = -_dir;
      }
    }

    for (final d in _debris) {
      d.update(dt);
    }
    _debris.removeWhere((d) => d.y > blockY(tower.height) + 900);

    // Keep the top of the tower in the upper middle of the screen.
    final targetY = min(0.0, blockY(tower.height) - baseY + 140);
    final view = camera.viewfinder.position;
    view.y += (targetY - view.y) * min(1.0, dt * 4);
    // The getter returns a copy, so the new position must be assigned back.
    camera.viewfinder.position = view;
  }
}

class _Debris {
  _Debris(this.x, this.y, this.width, this.color, this.vx);

  double x;
  double y;
  final double width;
  final Color color;
  final double vx;
  double vy = 0;
  double angle = 0;

  void update(double dt) {
    vy += 1600 * dt;
    x += vx * dt;
    y += vy * dt;
    angle += vx.sign * dt * 2;
  }
}

class TowerView extends Component with HasGameReference<StackTowerGame> {
  final Paint _paint = Paint();
  final Paint _shade = Paint()..color = const Color(0x33000000);
  final Paint _light = Paint()..color = const Color(0x40FFFFFF);

  void _drawBlock(Canvas canvas, double x, double y, double width, Color color) {
    const h = StackTowerGame.blockH;
    final rect = Rect.fromCenter(center: Offset(x, y), width: width, height: h);
    _paint.color = color;
    canvas.drawRect(rect, _paint);
    canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, width, 5), _light);
    canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - 6, width, 6), _shade);
  }

  @override
  void render(Canvas canvas) {
    final g = game;
    final blocks = g.tower.blocks;

    // Sky gets darker and starrier the higher you build.
    final view = g.camera.visibleWorldRect;
    final height = g.tower.height;
    final sky = Color.lerp(const Color(0xFF7EC8F2), const Color(0xFF151A3A), min(1.0, height / 40))!;
    canvas.drawRect(view, Paint()..color = sky);
    if (height > 15) {
      final rng = Random(3);
      final starPaint = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: min(1.0, (height - 15) / 20));
      for (var i = 0; i < 60; i++) {
        canvas.drawCircle(
          Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * view.height),
          1.2,
          starPaint,
        );
      }
    }

    // Ground.
    canvas.drawRect(
      Rect.fromLTRB(view.left, StackTowerGame.baseY + StackTowerGame.blockH / 2, view.right, view.bottom + 400),
      Paint()..color = const Color(0xFF4E8F4A),
    );

    for (var i = 0; i < blocks.length; i++) {
      _drawBlock(canvas, blocks[i].x, StackTowerGame.blockY(i), blocks[i].width, StackTowerGame.colorFor(i));
    }

    if (!g.isGameOver.value) {
      final level = g.tower.height + 1;
      _drawBlock(canvas, g.movingX, StackTowerGame.blockY(level), g.tower.top.width, StackTowerGame.colorFor(level));
    }

    for (final d in g._debris) {
      canvas.save();
      canvas.translate(d.x, d.y);
      canvas.rotate(d.angle);
      _drawBlock(canvas, 0, 0, d.width, d.color);
      canvas.restore();
    }

    if (g._perfectFlash > 0) {
      final top = blocks.last;
      final glow = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: g._perfectFlash * 2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(top.x, StackTowerGame.blockY(blocks.length - 1)),
          width: top.width + 8,
          height: StackTowerGame.blockH + 8,
        ),
        glow,
      );
    }
  }
}
