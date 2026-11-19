import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'board.dart';

const List<String> ingredients = ['☕', '🥐', '🍩', '🧁', '🍪', '🥞', '🍰', '🍓', '🥛', '🍫', '🧇', '🥯'];

const List<Color> _ingredientColors = [
  Color(0xFF8D5B3A),
  Color(0xFFE0A452),
  Color(0xFFF06FA0),
  Color(0xFFB57EDC),
  Color(0xFFC98B4B),
  Color(0xFFE8B04A),
  Color(0xFFF5A3B5),
  Color(0xFFE5404F),
  Color(0xFF9EC9E8),
  Color(0xFF6B3E26),
  Color(0xFFDDA449),
  Color(0xFFC9925A),
];

/// Tile Rush: tap uncovered tiles to move them to the tray. Three of a kind
/// clear. Fill all seven tray slots and the café closes.
class TileRushGame extends FlameGame with MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double tileW = 50;
  static const double tileH = 58;
  static const double boardTop = -262;
  static const double trayY = 236;
  static const double slotW = 52;

  final Random _rng = Random();
  final ValueNotifier<String> status = ValueNotifier('Level 1');
  late TileRushBoard board;
  final Map<BoardTile, TileComponent> _views = {};
  int level = 1;
  bool _busy = false;

  @override
  String get scoreKey => 'tile_rush';

  @override
  Color backgroundColor() => const Color(0xFFF3E3CF);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    PaintingBinding.instance.systemFonts.addListener(TileComponent.clearCache);
    await loadBest();
    resetGame();
  }

  @override
  void onDispose() {
    PaintingBinding.instance.systemFonts.removeListener(TileComponent.clearCache);
    super.onDispose();
  }

  @override
  void resetGame() {
    level = 1;
    _startLevel();
  }

  void _startLevel() {
    world.removeAll(world.children);
    _views.clear();
    _busy = false;
    status.value = 'Level $level';
    board = TileRushBoard.generate(level, _rng);
    world.add(TrayBackground());
    for (final tile in board.tiles) {
      final view = TileComponent(tile)..position = boardPosition(tile);
      _views[tile] = view;
      world.add(view);
    }
  }

  static Vector2 boardPosition(BoardTile t) => Vector2(
    (t.gx - (TileRushBoard.columns - 1) / 2) * tileW - t.layer * 3,
    boardTop + t.gy * tileH - t.layer * 4,
  );

  static Vector2 slotPosition(int i) => Vector2((i - (TileRushBoard.traySize - 1) / 2) * slotW, trayY);

  bool isFree(BoardTile tile) => board.isFree(tile);

  void onTileTapped(TileComponent view) {
    if (_busy || isGameOver.value || paused) return;
    final result = board.pick(view.tile);
    if (result == null) return;
    sfx(Sfx.tap);

    view
      ..inTray = true
      ..priority = 100000;
    _layoutTray(extra: result.matched);

    if (result.matched.isNotEmpty) {
      addScore(10);
      sfx(Sfx.coin);
      final matchedViews = [for (final t in result.matched) _views.remove(t)!];
      add(
        TimerComponent(
          period: 0.22,
          removeOnFinish: true,
          onTick: () {
            for (final v in matchedViews) {
              world.add(Burst(at: v.position.clone(), color: _ingredientColors[v.tile.kind], count: 10, speed: 120));
              v.add(ScaleEffect.to(Vector2.zero(), EffectController(duration: 0.15), onComplete: v.removeFromParent));
            }
          },
        ),
      );
    }

    if (result.won) {
      _busy = true;
      addScore(50 * level);
      sfx(Sfx.success);
      status.value = 'Level $level cleared!';
      add(
        TimerComponent(
          period: 1.4,
          removeOnFinish: true,
          onTick: () {
            level++;
            _startLevel();
          },
        ),
      );
    } else if (result.lost) {
      _busy = true;
      add(TimerComponent(period: 0.35, removeOnFinish: true, onTick: endGame));
    }
  }

  /// Slides every tile in the tray to its slot. [extra] are tiles that just
  /// matched: they fly to the end of the row before they vanish.
  void _layoutTray({List<BoardTile> extra = const []}) {
    final order = [...board.tray, ...extra];
    for (var i = 0; i < order.length; i++) {
      _views[order[i]]?.slideTo(slotPosition(i));
    }
  }
}

/// The wooden counter at the bottom with seven slots.
class TrayBackground extends PositionComponent {
  TrayBackground() : super(priority: -10);

  final Paint _wood = Paint()..color = const Color(0xFF9C6B45);
  final Paint _slot = Paint()..color = const Color(0xFF7A4F30);

  @override
  void render(Canvas canvas) {
    const w = TileRushGame.slotW * TileRushBoard.traySize + 20;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, TileRushGame.trayY), width: w, height: TileRushGame.tileH + 22),
        const Radius.circular(16),
      ),
      _wood,
    );
    for (var i = 0; i < TileRushBoard.traySize; i++) {
      final c = TileRushGame.slotPosition(i).toOffset();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: TileRushGame.tileW - 2, height: TileRushGame.tileH - 4),
          const Radius.circular(8),
        ),
        _slot,
      );
    }
  }
}

class TileComponent extends PositionComponent with TapCallbacks, HasGameReference<TileRushGame> {
  TileComponent(this.tile)
    : super(
        size: Vector2(TileRushGame.tileW, TileRushGame.tileH),
        anchor: Anchor.center,
        priority: tile.layer * 1000 + (tile.gy * 10).round(),
      );

  final BoardTile tile;
  bool inTray = false;

  static const double _depth = 6;
  static final Map<int, TextPainter> _emoji = {};

  /// On the web the emoji font downloads in the background, so cached layouts
  /// made before it arrived must be thrown away once fonts change.
  static void clearCache() => _emoji.clear();

  static TextPainter _painterFor(int kind) => _emoji.putIfAbsent(
    kind,
    () => TextPainter(
      text: TextSpan(text: ingredients[kind], style: const TextStyle(fontSize: 30)),
      textDirection: TextDirection.ltr,
    )..layout(),
  );

  final Paint _face = Paint()..color = const Color(0xFFFFF8EE);
  final Paint _side = Paint()..color = const Color(0xFFD9B99B);
  final Paint _shadow = Paint()
    ..color = const Color(0x40000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
  late final Paint _stripe = Paint()..color = _ingredientColors[tile.kind].withValues(alpha: 0.35);
  final Paint _dim = Paint()..color = const Color(0x664A3426);

  void slideTo(Vector2 target) {
    children.whereType<MoveToEffect>().toList().forEach((e) => e.removeFromParent());
    add(MoveToEffect(target, EffectController(duration: 0.18, curve: Curves.easeOut)));
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!inTray) game.onTileTapped(this);
  }

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y - _depth;
    canvas.drawRRect(RRect.fromLTRBR(2, 4, w + 2, h + _depth + 3, const Radius.circular(9)), _shadow);
    canvas.drawRRect(RRect.fromLTRBR(0, _depth, w, h + _depth, const Radius.circular(9)), _side);
    canvas.drawRRect(RRect.fromLTRBR(0, 0, w, h, const Radius.circular(9)), _face);
    canvas.drawRRect(RRect.fromLTRBR(4, h - 7, w - 4, h - 3, const Radius.circular(2)), _stripe);

    final emoji = _painterFor(tile.kind);
    emoji.paint(canvas, Offset((w - emoji.width) / 2, (h - emoji.height) / 2 - 1));

    if (!inTray && !game.isFree(tile)) {
      canvas.drawRRect(RRect.fromLTRBR(0, 0, w, h + _depth, const Radius.circular(9)), _dim);
    }
  }
}
