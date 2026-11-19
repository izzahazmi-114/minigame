import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'planet.dart';
import 'player.dart';
import 'starfield.dart';

/// Orbit Hop: tap to jump from one spinning planet to the next.
class OrbitHopGame extends FlameGame with TapCallbacks, MiniGame<World> {
  /// The area of the world that always fits on screen, in pixels.
  static final Vector2 viewSize = Vector2(420, 760);

  static const List<Color> _palette = [
    Color(0xFFFF4FD8),
    Color(0xFF7C5CFF),
    Color(0xFF00E0FF),
    Color(0xFF2BFF88),
    Color(0xFFFFD23F),
    Color(0xFFFF7A45),
  ];

  final Random _rng = Random();
  final List<Planet> planets = [];
  Player? _player;
  int _nextIndex = 0;
  int _currentIndex = 0;

  @override
  String get scoreKey => 'orbit_hop';

  @override
  Color backgroundColor() => const Color(0xFF070A1C);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    camera.backdrop.add(Starfield());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    world.removeAll(world.children);
    planets.clear();
    _nextIndex = 0;
    _currentIndex = 0;

    final first = _addPlanet(Vector2(0, 0), radius: 56, spin: 0.9, drift: 0);
    first.visited = true;
    for (var i = 0; i < 5; i++) {
      _spawnNext();
    }

    final player = Player();
    _player = player;
    world.add(player);
    player.landOn(first, -pi / 2);
    camera.viewfinder.position = Vector2(0, -viewSize.y * 0.22);
  }

  Planet _addPlanet(
    Vector2 position, {
    required double radius,
    required double spin,
    required double drift,
  }) {
    final planet = Planet(
      index: _nextIndex,
      position: position,
      radius: radius,
      spin: spin,
      color: _palette[_nextIndex % _palette.length],
      driftAmount: drift,
      driftSpeed: 0.8 + _rng.nextDouble() * 0.8,
    );
    _nextIndex++;
    planets.add(planet);
    world.add(planet);
    return planet;
  }

  /// Adds a new planet above the highest one. It gets harder as you climb:
  /// planets get smaller, spin faster, sit further apart and start to drift.
  void _spawnNext() {
    final level = _nextIndex.toDouble();
    final previous = planets.last;

    final gap = 180 + _rng.nextDouble() * 80 + min(level * 2.5, 70);
    var x = (_rng.nextDouble() * 2 - 1) * 140;
    if ((x - previous.position.x).abs() < 50) x = -x.sign * 90;

    final radius = max(22.0, 50 - level * 0.9) + _rng.nextDouble() * 14;
    final speed = 1.0 + min(level * 0.07, 2.6) + _rng.nextDouble() * 0.4;
    final spin = _rng.nextBool() ? speed : -speed;
    final drift = level > 8 && _rng.nextDouble() < 0.4 ? 30 + _rng.nextDouble() * 50 : 0.0;

    _addPlanet(
      Vector2(x, previous.position.y - gap),
      radius: radius,
      spin: spin,
      drift: drift,
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused) return;
    _player?.launch();
    sfx(Sfx.jump, volume: 0.6);
  }

  void onLanded(Planet planet) {
    sfx(Sfx.place);
    world.add(
      Burst(at: _player!.position.clone(), color: planet.color, count: 14, speed: 140, size: 4),
    );
    if (planet.index > _currentIndex) {
      // Skipping planets is risky, so it is worth more.
      addScore(planet.index - _currentIndex);
      if (planet.index - _currentIndex > 1) sfx(Sfx.coin);
      _currentIndex = planet.index;
      planet.visited = true;
      while (planets.last.index < _currentIndex + 5) {
        _spawnNext();
      }
    }
  }

  void onPlayerLost() {
    sfx(Sfx.explosion);
    world.add(
      Burst(
        at: _player!.position.clone(),
        color: const Color(0xFF7CF7FF),
        count: 36,
        speed: 260,
        size: 5,
        life: 0.9,
      ),
    );
    endGame();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final player = _player;
    if (player == null) return;

    // Follow the planet the comet sits on, keeping it in the lower half.
    final anchorPlanet = player.planet;
    if (anchorPlanet != null) {
      final targetY = anchorPlanet.position.y - viewSize.y * 0.22;
      final view = camera.viewfinder.position;
      view.y += (targetY - view.y) * min(1.0, dt * 3);
      // The getter returns a copy, so the new position must be assigned back.
      camera.viewfinder.position = view;
    }

    // Drop planets that have fallen far below the screen.
    final bottom = camera.visibleWorldRect.bottom + 200;
    planets.removeWhere((p) {
      if (p.position.y > bottom && p != anchorPlanet) {
        p.removeFromParent();
        return true;
      }
      return false;
    });
  }
}
