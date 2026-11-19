import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'crystal_logic.dart';

const List<Color> gemColors = [
  Color(0xFF9AA5B1),
  Color(0xFF5AD1FF),
  Color(0xFF7C8CFF),
  Color(0xFFB36BFF),
  Color(0xFFFF6BD6),
  Color(0xFFFF6B6B),
  Color(0xFFFFA84C),
  Color(0xFFFFE14C),
  Color(0xFF7CFF8A),
  Color(0xFF4CFFE1),
  Color(0xFFFFFFFF),
];

/// Crystal Drift: swipe to slide every gem in space. Matching gems fuse into
/// a bigger one; rocks block the way until merges beside them crack them.
class CrystalDriftGame extends FlameGame with DragCallbacks, KeyboardEvents, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSize = 380;
  static const double cell = boardSize / CrystalBoard.size;
  static final Vector2 origin = Vector2(-boardSize / 2, -boardSize / 2 + 20);

  final CrystalBoard board = CrystalBoard();
  final Map<int, Vector2> visual = {};
  final Map<int, double> pop = {};
  Vector2 _drag = Vector2.zero();
  bool _dragUsed = false;

  @override
  String get scoreKey => 'crystal_drift';

  @override
  Color backgroundColor() => const Color(0xFF0B0E24);

  static Vector2 cellCenter(int c) =>
      origin + Vector2((c % CrystalBoard.size + 0.5) * cell, (c ~/ CrystalBoard.size + 0.5) * cell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CrystalView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    board.reset();
    visual.clear();
    pop.clear();
  }

  void doSwipe(Swipe s) {
    if (isGameOver.value || paused) return;
    final result = board.swipe(s);
    if (!result.moved) return;
    addScore(result.points);
    sfx(result.brokenRocks.isNotEmpty ? Sfx.crash : (result.mergedCells.isNotEmpty ? Sfx.merge : Sfx.slide), volume: 0.6);
    for (final g in board.gems) {
      if (g.justMerged) pop[g.id] = 0.25;
    }
    for (final c in result.mergedCells) {
      final tier = board.gemAt(c)?.tier ?? 1;
      world.add(Burst(at: cellCenter(c), color: gemColors[min(tier - 1, gemColors.length - 1)], count: 10, speed: 120, size: 3));
    }
    for (final c in result.brokenRocks) {
      world.add(Burst(at: cellCenter(c), color: const Color(0xFF8D7B6A), count: 22, speed: 180, size: 5));
    }
    if (board.isStuck) endGame();
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _drag = Vector2.zero();
    _dragUsed = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_dragUsed) return;
    _drag += event.canvasDelta;
    if (_drag.length > 28) {
      _dragUsed = true;
      doSwipe(_drag.x.abs() > _drag.y.abs()
          ? (_drag.x > 0 ? Swipe.right : Swipe.left)
          : (_drag.y > 0 ? Swipe.down : Swipe.up));
    }
  }

  static final Map<LogicalKeyboardKey, Swipe> _keys = {
    LogicalKeyboardKey.arrowUp: Swipe.up,
    LogicalKeyboardKey.arrowDown: Swipe.down,
    LogicalKeyboardKey.arrowLeft: Swipe.left,
    LogicalKeyboardKey.arrowRight: Swipe.right,
    LogicalKeyboardKey.keyW: Swipe.up,
    LogicalKeyboardKey.keyS: Swipe.down,
    LogicalKeyboardKey.keyA: Swipe.left,
    LogicalKeyboardKey.keyD: Swipe.right,
  };

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final s = _keys[event.logicalKey];
    if (s == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent) doSwipe(s);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final k = min(1.0, dt * 18);
    final alive = <int>{};
    for (final g in board.gems) {
      alive.add(g.id);
      final target = cellCenter(g.cell);
      final v = visual.putIfAbsent(g.id, target.clone);
      v.add((target - v)..scale(k));
    }
    visual.removeWhere((id, _) => !alive.contains(id));
    pop.updateAll((_, t) => t - dt);
    pop.removeWhere((_, t) => t <= 0);
  }
}

class CrystalView extends Component with HasGameReference<CrystalDriftGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    const c = CrystalDriftGame.cell;
    final o = CrystalDriftGame.origin;

    // Faint stars.
    final rng = Random(9);
    final star = Paint()..color = const Color(0x88FFFFFF);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(Offset(rng.nextDouble() * 420 - 210, rng.nextDouble() * 760 - 380), rng.nextDouble() * 1.4, star);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.x - 8, o.y - 8, CrystalDriftGame.boardSize + 16, CrystalDriftGame.boardSize + 16),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xFF1A1F45),
    );
    final slot = Paint()..color = const Color(0xFF252B5C);
    for (var i = 0; i < CrystalBoard.size * CrystalBoard.size; i++) {
      final p = CrystalDriftGame.cellCenter(i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: p.toOffset(), width: c - 8, height: c - 8), const Radius.circular(10)),
        slot,
      );
    }

    for (final rock in g.board.rocks) {
      _drawRock(canvas, CrystalDriftGame.cellCenter(rock.cell), rock.hp);
    }
    for (final gem in g.board.gems) {
      final p = g.visual[gem.id] ?? CrystalDriftGame.cellCenter(gem.cell);
      final popT = g.pop[gem.id] ?? 0;
      final scale = 1 + sin(popT / 0.25 * pi) * 0.18;
      _drawGem(canvas, p, gem.tier, scale);
    }
  }

  void _drawGem(Canvas canvas, Vector2 p, int tier, double scale) {
    final color = gemColors[min(tier - 1, gemColors.length - 1)];
    final sides = 3 + (tier - 1) % 6;
    final r = CrystalDriftGame.cell * 0.34 * scale;
    final spin = tier.isEven ? _time * 0.4 : -_time * 0.4;

    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = spin - pi / 2 + i * 2 * pi / sides;
      final pt = Offset(p.x + cos(a) * r, p.y + sin(a) * r);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();

    canvas.drawPath(path, Paint()
      ..color = color.withValues(alpha: 0.5)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + tier.toDouble()));
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    // Tiers 7 and up get an orbit ring so big gems stand out.
    if (tier >= 7) {
      canvas.drawCircle(p.toOffset(), r * 1.25, Paint()
        ..color = color.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
    // Small dots show the tier at a glance.
    final dots = min(tier, 6);
    final dot = Paint()..color = const Color(0xCC0B0E24);
    for (var i = 0; i < dots; i++) {
      final dx = (i - (dots - 1) / 2) * 6.0;
      canvas.drawCircle(Offset(p.x + dx, p.y), 2, dot);
    }
  }

  void _drawRock(Canvas canvas, Vector2 p, int hp) {
    final r = CrystalDriftGame.cell * 0.38;
    final path = Path();
    final rng = Random(p.x.toInt() * 31 + p.y.toInt());
    for (var i = 0; i < 9; i++) {
      final a = i * 2 * pi / 9;
      final rr = r * (0.8 + rng.nextDouble() * 0.25);
      final pt = Offset(p.x + cos(a) * rr, p.y + sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF6E5E52));
    canvas.drawCircle(Offset(p.x - r * 0.3, p.y - r * 0.2), r * 0.15, Paint()..color = const Color(0xFF5A4C42));
    final crack = Paint()
      ..color = const Color(0xFF2E2620)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (hp <= 2) canvas.drawLine(Offset(p.x - r * 0.5, p.y - r * 0.4), Offset(p.x + r * 0.1, p.y + r * 0.2), crack);
    if (hp <= 1) canvas.drawLine(Offset(p.x + r * 0.1, p.y + r * 0.2), Offset(p.x + r * 0.5, p.y - r * 0.3), crack);
  }
}
