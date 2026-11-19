import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart' hide World;
import 'package:flutter/foundation.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'fruit.dart';
import 'jar.dart';

/// Fruit Merge Garden: drop fruits into the crate. Two of the same kind that
/// touch merge into a bigger fruit. Do not let the crate overflow.
///
/// The world is measured in meters, as the physics engine expects.
class FruitMergeGame extends Forge2DGame
    with TapCallbacks, DragCallbacks, MiniGame<Forge2DWorld> {
  FruitMergeGame() : super(gravity: Vector2(0, 18));

  static const double halfWidth = 3.6;
  static const double wallTop = -9.0;
  static const double dangerY = -8.2;
  static const double spawnY = -10.0;

  /// Seconds fruit may stay above the danger line before the game ends.
  static const double dangerLimit = 2.5;
  static const double dropCooldown = 0.55;

  final Random _rng = Random();
  final List<Fruit> fruits = [];

  double aimX = 0;
  int currentTier = 0;
  final ValueNotifier<int> nextTier = ValueNotifier(0);
  double _cooldown = 0;
  double dangerTime = 0;
  double elapsed = 0;

  @override
  String get scoreKey => 'fruit_merge';

  @override
  Color backgroundColor() => const Color(0xFFCDEBC4);

  bool get canDrop => _cooldown <= 0 && !isGameOver.value;

  double get clampedAimX {
    final r = fruitTypes[currentTier].radius;
    return aimX.clamp(-halfWidth + r, halfWidth - r);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder
      ..anchor = Anchor.center
      ..position = Vector2(0, -5.6)
      ..visibleGameSize = Vector2(halfWidth * 2 + 1.4, 14.2);
    world.addAll([Jar(), DropGuide()]);
    await loadBest();
    resetGame();
  }

  /// Box2D only allows a limited number of live worlds and Forge2D does not
  /// free them on its own, so free this one when the game screen closes.
  @override
  void onDispose() {
    if (isLoaded) world.physicsWorld.destroy();
    super.onDispose();
  }

  @override
  void resetGame() {
    for (final f in fruits) {
      f.removeFromParent();
    }
    fruits.clear();
    dangerTime = 0;
    _cooldown = 0;
    aimX = 0;
    currentTier = _randomTier();
    nextTier.value = _randomTier();
  }

  /// New drops are always small fruits, smaller ones more often.
  int _randomTier() => const [0, 0, 0, 1, 1, 1, 2, 2, 3, 4][_rng.nextInt(10)];

  void _drop() {
    if (!canDrop || paused) return;
    addFruit(currentTier, Vector2(clampedAimX, spawnY));
    sfx(Sfx.drop, volume: 0.6);
    currentTier = nextTier.value;
    nextTier.value = _randomTier();
    _cooldown = dropCooldown;
  }

  void addFruit(int tier, Vector2 position, {Vector2? velocity}) {
    final fruit = Fruit(tier, position, velocity: velocity);
    fruits.add(fruit);
    world.add(fruit);
  }

  double _toWorldX(Vector2 canvasPosition) => screenToWorld(canvasPosition).x;

  @override
  void onTapDown(TapDownEvent event) => aimX = _toWorldX(event.canvasPosition);

  @override
  void onTapUp(TapUpEvent event) {
    aimX = _toWorldX(event.canvasPosition);
    _drop();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    aimX = _toWorldX(event.canvasEndPosition);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _drop();
  }

  @override
  void update(double dt) {
    super.update(dt);
    elapsed += dt;
    _cooldown -= dt;
    if (isGameOver.value) return;
    _mergeTouchingFruits();
    _checkOverflow(dt);
  }

  /// Merges any two fruits of the same type that are touching. Checking every
  /// pair is cheap here because the crate never holds more than a few dozen.
  void _mergeTouchingFruits() {
    for (var i = 0; i < fruits.length; i++) {
      final a = fruits[i];
      if (a.merged || !a.isMounted) continue;
      for (var j = i + 1; j < fruits.length; j++) {
        final b = fruits[j];
        if (b.merged || !b.isMounted || b.tier != a.tier) continue;
        final reach = a.radius + b.radius + 0.04;
        if (a.body.position.distanceToSquared(b.body.position) <= reach * reach) {
          _merge(a, b);
          break;
        }
      }
    }
    fruits.removeWhere((f) => f.merged);
  }

  void _merge(Fruit a, Fruit b) {
    a.merged = true;
    b.merged = true;
    final at = (a.body.position + b.body.position)..scale(0.5);
    final velocity = (a.body.linearVelocity + b.body.linearVelocity)..scale(0.5);
    a.removeFromParent();
    b.removeFromParent();

    final tier = a.tier;
    final last = fruitTypes.length - 1;
    if (tier < last) {
      addFruit(tier + 1, at, velocity: velocity);
      addScore(fruitTypes[tier + 1].points);
      sfx(Sfx.merge);
    } else {
      // Two of the biggest fruit clear each other for a big bonus.
      addScore(100);
      sfx(Sfx.levelup);
    }
    world.add(
      Burst(
        at: at,
        color: fruitTypes[min(tier + 1, last)].color,
        count: 14,
        speed: 4,
        size: 0.12,
        life: 0.5,
      ),
    );
  }

  void _checkOverflow(double dt) {
    final overflowing = fruits.any(
      (f) => f.isMounted && f.age > 1.2 && f.body.position.y - f.radius < dangerY,
    );
    if (overflowing) {
      dangerTime += dt;
      if (dangerTime >= dangerLimit) endGame();
    } else {
      dangerTime = max(0, dangerTime - dt * 2);
    }
  }
}
