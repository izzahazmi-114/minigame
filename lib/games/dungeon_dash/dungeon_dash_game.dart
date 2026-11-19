import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'dungeon.dart';
import 'pixel_art.dart';

/// Dungeon Dash: move one square per turn, grab coins, dodge spikes and
/// slimes, and take the stairs down as deep as you can go.
class DungeonDashGame extends FlameGame
    with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  DungeonDashGame({Random? rng}) : state = DungeonState(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 52;
  static final Vector2 gridOrigin = Vector2(
    -DungeonState.width * tile / 2,
    40 - DungeonState.height * tile / 2,
  );

  final DungeonState state;
  final ValueNotifier<String> status = ValueNotifier('');

  Vector2 _dragTotal = Vector2.zero();
  bool _dragUsed = false;
  double _hurtFlash = 0;

  @override
  String get scoreKey => 'dungeon_dash';

  @override
  Color backgroundColor() => const Color(0xFF15111F);

  static Vector2 cellCenter(Pos p) =>
      gridOrigin + Vector2(p.x * tile + tile / 2, p.y * tile + tile / 2);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    state.newRun();
    world.removeAll(world.children);
    world.add(DungeonView());
    _hurtFlash = 0;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Floor ${state.floor}';
  }

  void tryMove(Dir dir) {
    if (isGameOver.value || paused) return;
    final view = world.children.whereType<DungeonView>().firstOrNull;
    if (view == null || view.isAnimating) return;

    final from = state.player;
    final result = state.move(dir);
    if (!result.moved) {
      view.bump(dir);
      sfx(Sfx.thud, volume: 0.4);
      return;
    }
    sfx(Sfx.tap, volume: 0.35);

    if (result.coin) {
      addScore(1);
      sfx(Sfx.coin);
      world.add(Burst(at: cellCenter(step(from, dir)), color: const Color(0xFFFFD447), count: 10, speed: 110));
    }
    if (result.popped.isNotEmpty) sfx(Sfx.pop);
    for (final slime in result.popped) {
      world.add(Burst(at: cellCenter(slime.pos), color: const Color(0xFF4CC75A), count: 16, speed: 150));
    }
    if (result.damage > 0) {
      _hurtFlash = 0.35;
      sfx(Sfx.hit);
    }

    if (result.descended) {
      addScore(10);
      sfx(Sfx.levelup);
      view.resetVisuals();
      view.showBanner('Floor ${state.floor}');
      _updateStatus();
      return;
    }

    if (result.died) {
      world.add(Burst(at: cellCenter(state.player), color: const Color(0xFF3F6FD8), count: 30, speed: 200, size: 5));
      sfx(Sfx.lose);
      endGame();
    }
  }

  // Input: swipe, tap beside the hero, or arrow keys / WASD.

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragTotal = Vector2.zero();
    _dragUsed = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_dragUsed) return;
    _dragTotal += event.canvasDelta;
    if (_dragTotal.length > 24) {
      _dragUsed = true;
      tryMove(_dirFor(_dragTotal));
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    final world = camera.globalToLocal(event.canvasPosition);
    final delta = world - cellCenter(state.player);
    if (delta.length < tile * 0.4) return;
    tryMove(_dirFor(delta));
  }

  static Dir _dirFor(Vector2 v) =>
      v.x.abs() > v.y.abs() ? (v.x > 0 ? Dir.right : Dir.left) : (v.y > 0 ? Dir.down : Dir.up);

  static final Map<LogicalKeyboardKey, Dir> _keys = {
    LogicalKeyboardKey.arrowUp: Dir.up,
    LogicalKeyboardKey.arrowDown: Dir.down,
    LogicalKeyboardKey.arrowLeft: Dir.left,
    LogicalKeyboardKey.arrowRight: Dir.right,
    LogicalKeyboardKey.keyW: Dir.up,
    LogicalKeyboardKey.keyS: Dir.down,
    LogicalKeyboardKey.keyA: Dir.left,
    LogicalKeyboardKey.keyD: Dir.right,
  };

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final dir = _keys[event.logicalKey];
    if (dir == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent || event is KeyRepeatEvent) tryMove(dir);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _hurtFlash = max(0, _hurtFlash - dt);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_hurtFlash > 0) {
      canvas.drawRect(
        Offset.zero & size.toSize(),
        Paint()..color = const Color(0xFFE5404F).withValues(alpha: _hurtFlash),
      );
    }
  }
}

/// Draws the whole dungeon from [DungeonState], easing the hero and slimes
/// between squares so turns feel smooth.
class DungeonView extends Component with HasGameReference<DungeonDashGame> {
  static const double _moveSpeed = 14;

  Vector2? _hero;
  final Map<Slime, Vector2> _slimes = {};
  Vector2 _bump = Vector2.zero();
  String? _banner;
  double _bannerTime = 0;
  double _time = 0;

  DungeonState get s => game.state;
  double get t => DungeonDashGame.tile;

  bool get isAnimating {
    final hero = _hero;
    return hero != null && hero.distanceTo(DungeonDashGame.cellCenter(s.player)) > 2;
  }

  void resetVisuals() {
    _hero = null;
    _slimes.clear();
  }

  void bump(Dir dir) => _bump = Vector2(dir.dx * 5.0, dir.dy * 5.0);

  void showBanner(String text) {
    _banner = text;
    _bannerTime = 1.2;
  }

  @override
  void update(double dt) {
    _time += dt;
    final k = min(1.0, dt * _moveSpeed);

    final heroTarget = DungeonDashGame.cellCenter(s.player);
    final hero = _hero ??= heroTarget.clone();
    hero.add((heroTarget - hero)..scale(k));

    _slimes.removeWhere((slime, _) => !s.slimes.contains(slime));
    for (final slime in s.slimes) {
      final target = DungeonDashGame.cellCenter(slime.pos);
      final v = _slimes.putIfAbsent(slime, target.clone);
      v.add((target - v)..scale(k));
    }

    _bump.scale(pow(0.001, dt).toDouble());
    _bannerTime = max(0, _bannerTime - dt);
  }

  @override
  void render(Canvas canvas) {
    _drawTiles(canvas);
    _drawHearts(canvas);

    for (final coin in s.coins) {
      _drawCoin(canvas, DungeonDashGame.cellCenter(coin));
    }
    for (final entry in _slimes.entries) {
      final c = entry.value;
      final wobble = sin(_time * 6 + c.x) * 2;
      drawPixels(canvas, slimeSprite, slimePalette,
          Rect.fromCenter(center: Offset(c.x, c.y - wobble / 2), width: t * 0.78, height: t * 0.78 + wobble));
    }

    final hero = _hero;
    if (hero != null && !game.isGameOver.value) {
      final c = hero + _bump;
      drawPixels(canvas, heroSprite, heroPalette, Rect.fromCenter(center: c.toOffset(), width: t * 0.8, height: t * 0.8));
    }

    if (_bannerTime > 0 && _banner != null) _drawBanner(canvas);
  }

  void _drawTiles(Canvas canvas) {
    final o = DungeonDashGame.gridOrigin;
    final floorA = Paint()..color = const Color(0xFF3A3150);
    final floorB = Paint()..color = const Color(0xFF342B48);
    final wallTop = Paint()..color = const Color(0xFF6B5B8C);
    final wallFace = Paint()..color = const Color(0xFF4A3E66);
    final mortar = Paint()..color = const Color(0xFF2A2240);

    for (var y = 0; y < DungeonState.height; y++) {
      for (var x = 0; x < DungeonState.width; x++) {
        final r = Rect.fromLTWH(o.x + x * t, o.y + y * t, t, t);
        if (s.walls[y][x]) {
          canvas.drawRect(r, wallFace);
          canvas.drawRect(Rect.fromLTWH(r.left, r.top, t, t * 0.7), wallTop);
          canvas.drawRect(Rect.fromLTWH(r.left, r.top + t * 0.33, t, 2), mortar);
          canvas.drawRect(Rect.fromLTWH(r.left + t * 0.5, r.top, 2, t * 0.33), mortar);
          canvas.drawRect(Rect.fromLTWH(r.left + t * 0.25, r.top + t * 0.33, 2, t * 0.37), mortar);
        } else {
          canvas.drawRect(r, (x + y).isEven ? floorA : floorB);
        }
      }
    }

    _drawStairs(canvas, DungeonDashGame.cellCenter(s.exit));
    for (final spike in s.spikes) {
      _drawSpike(canvas, spike);
    }

    final border = Paint()
      ..color = const Color(0xFF6B5B8C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRect(Rect.fromLTWH(o.x - 2, o.y - 2, t * DungeonState.width + 4, t * DungeonState.height + 4), border);
  }

  void _drawStairs(Canvas canvas, Vector2 c) {
    final steps = [const Color(0xFF8A7AAE), const Color(0xFF6E5F94), const Color(0xFF52457A), const Color(0xFF1A1428)];
    for (var i = 0; i < steps.length; i++) {
      final inset = i * t * 0.1;
      canvas.drawRect(
        Rect.fromLTWH(c.x - t / 2 + inset, c.y - t / 2 + inset, t - inset * 2, t - inset * 2),
        Paint()..color = steps[i],
      );
    }
    final glow = 0.25 + 0.2 * sin(_time * 3);
    canvas.drawRect(
      Rect.fromCenter(center: c.toOffset(), width: t, height: t),
      Paint()..color = const Color(0xFFFFD447).withValues(alpha: glow * 0.4),
    );
  }

  void _drawSpike(Canvas canvas, Spike spike) {
    final c = DungeonDashGame.cellCenter(spike.pos);
    final up = s.spikeUp(spike);
    final rising = s.spikeRising(spike);
    final base = Paint()..color = const Color(0xFF241D33);
    canvas.drawRect(Rect.fromCenter(center: c.toOffset(), width: t * 0.8, height: t * 0.8), base);

    final height = up ? t * 0.34 : (rising ? t * 0.14 : 0.0);
    final metal = Paint()..color = up ? const Color(0xFFD9DEE8) : const Color(0xFF9AA1B5);
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 2; j++) {
        final bx = c.x - t * 0.27 + i * t * 0.27;
        final by = c.y - t * 0.12 + j * t * 0.3;
        if (height == 0) {
          canvas.drawRect(Rect.fromCenter(center: Offset(bx, by), width: 4, height: 4), metal);
        } else {
          final path = Path()
            ..moveTo(bx - t * 0.09, by)
            ..lineTo(bx, by - height)
            ..lineTo(bx + t * 0.09, by)
            ..close();
          canvas.drawPath(path, metal);
        }
      }
    }
    if (rising) {
      // Warning glow: this spike comes up after your next move.
      final warn = 0.3 + 0.3 * sin(_time * 10);
      canvas.drawRect(
        Rect.fromCenter(center: c.toOffset(), width: t * 0.8, height: t * 0.8),
        Paint()
          ..color = const Color(0xFFFF8A3D).withValues(alpha: warn)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _drawCoin(Canvas canvas, Vector2 c) {
    final squash = (cos(_time * 4 + c.x * 0.1)).abs() * 0.7 + 0.3;
    final rect = Rect.fromCenter(center: c.toOffset(), width: t * 0.42 * squash, height: t * 0.42);
    canvas.drawOval(rect, Paint()..color = const Color(0xFFB8860B));
    canvas.drawOval(rect.deflate(3), Paint()..color = const Color(0xFFFFD447));
  }

  void _drawHearts(Canvas canvas) {
    final o = DungeonDashGame.gridOrigin;
    for (var i = 0; i < DungeonState.maxHearts; i++) {
      final full = i < s.hearts;
      drawPixels(
        canvas,
        heartSprite,
        full ? heartPalette : emptyHeartPalette,
        Rect.fromLTWH(o.x + i * 34, o.y - 40, 28, 24),
      );
    }
  }

  void _drawBanner(Canvas canvas) {
    final alpha = min(1.0, _bannerTime * 2);
    final painter = TextPainter(
      text: TextSpan(
        text: _banner,
        style: TextStyle(
          color: const Color(0xFFFFD447).withValues(alpha: alpha),
          fontSize: 40,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: const Color(0xFF000000).withValues(alpha: alpha), offset: const Offset(3, 3))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final c = DungeonDashGame.gridOrigin + Vector2(DungeonState.width * t / 2, DungeonState.height * t / 2);
    painter.paint(canvas, Offset(c.x - painter.width / 2, c.y - painter.height / 2));
  }
}
