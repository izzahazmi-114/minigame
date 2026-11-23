import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/letter_keyboard.dart';
import '../../shared/mini_game.dart';
import '../../shared/target_typer.dart';
import 'zombie_logic.dart';

/// Zombie Typer: zombies walk toward your fence. Type the word on a zombie
/// to stop it.
class ZombieTyperGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  ZombieTyperGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double streetTop = -340;
  static const double fenceY = 110;
  static const LetterKeyboard keyboard = LetterKeyboard(top: 180);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late ZombieTyper zt;
  double time = 0;
  String? wrongLetter;
  double _wrongTimer = 0;
  double? _endTimer;

  /// Seed-spitter shots on their way: target point and age.
  final List<(Offset, double)> shots = [];

  @override
  String get scoreKey => 'zombie_typer';

  @override
  Color backgroundColor() => const Color(0xFF16241A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ZombieTyperView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    zt = ZombieTyper(rng: rng);
    shots.clear();
    wrongLetter = null;
    _endTimer = null;
  }

  static Offset zombiePos(Zombie z) => Offset(z.x * 165, streetTop + (fenceY - 40 - streetTop) * min(1.0, z.progress));

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final k = keyboard.hit(camera.globalToLocal(event.canvasPosition).toOffset());
    if (k != null) typeLetter(k);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final c = event.character?.toLowerCase();
    if (c == null || !RegExp(r'^[a-z]$').hasMatch(c)) return KeyEventResult.ignored;
    typeLetter(c);
    return KeyEventResult.handled;
  }

  void typeLetter(String letter) {
    if (_endTimer != null || isGameOver.value || zt.breakLeft > 0) return;
    final (hit, z) = zt.type(letter);
    switch (hit) {
      case TypeHit.miss:
        wrongLetter = letter;
        _wrongTimer = 0;
        sfx(Sfx.error, volume: 0.4);
      case TypeHit.progress:
        shots.add((zombiePos(z!), 0));
        sfx(Sfx.shoot, volume: 0.35);
      case TypeHit.done:
        final at = zombiePos(z!);
        shots.add((at, 0));
        final pts = ZombieTyper.pointsFor(z);
        addScore(pts);
        sfx(Sfx.hit, volume: 0.7);
        world.add(Burst(at: Vector2(at.dx, at.dy - 20), color: const Color(0xFF8BC34A), count: z.kind == ZombieKind.brute ? 34 : 20, speed: 200, size: 4));
        world.add(FloatingText('+$pts', at: Vector2(at.dx, at.dy - 60), color: const Color(0xFFFFE066), fontSize: 22, rise: 40, life: 0.8));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    for (var i = shots.length - 1; i >= 0; i--) {
      final (p, t) = shots[i];
      if (t + dt > 0.15) {
        shots.removeAt(i);
      } else {
        shots[i] = (p, t + dt);
      }
    }
    if (wrongLetter != null) {
      _wrongTimer += dt;
      if (_wrongTimer > 0.3) wrongLetter = null;
    }
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.2) endGame();
      return;
    }
    final (reached, cleared) = zt.update(dt);
    for (final z in reached) {
      sfx(Sfx.crash);
      shake(12);
      buzz(heavy: true);
      final at = zombiePos(z);
      world.add(Burst(at: Vector2(at.dx, fenceY), color: const Color(0xFFFF5252), count: 18, speed: 160, size: 4));
    }
    if (cleared) {
      final bonus = 100 * (zt.wave - 1);
      addScore(bonus);
      sfx(Sfx.levelup);
      world.add(FloatingText('Wave cleared! +$bonus', at: Vector2(0, -200), color: const Color(0xFFFFE066), fontSize: 26, rise: 30, life: 1.6));
    }
    if (zt.over) {
      sfx(Sfx.lose);
      status.value = 'The zombies got in! Wave ${zt.wave}';
      _endTimer = 0;
      return;
    }
    status.value = zt.breakLeft > 0 ? 'Wave ${zt.wave} coming…' : 'Wave ${zt.wave} · ${zt.stopped} stopped';
  }
}

class ZombieTyperView extends Component with HasGameReference<ZombieTyperGame> {
  static const Color ink = Color(0xFFF3FFF0);
  static const Color gold = Color(0xFFFFE066);

  @override
  void render(Canvas canvas) {
    final g = game;
    final zt = g.zt;
    final view = g.camera.visibleWorldRect;

    // Night street: grass on the sides, a road down the middle.
    canvas.drawRect(Rect.fromLTRB(view.left, view.top, view.right, ZombieTyperGame.fenceY + 60), Paint()..color = const Color(0xFF1E3A24));
    canvas.drawRect(Rect.fromLTRB(-150, view.top, 150, ZombieTyperGame.fenceY), Paint()..color = const Color(0xFF2B2B33));
    for (var y = view.top; y < ZombieTyperGame.fenceY; y += 60) {
      canvas.drawRect(Rect.fromLTWH(-3, y, 6, 30), Paint()..color = const Color(0x44FFFFFF));
    }
    // Moon.
    canvas.drawCircle(Offset(view.right - 60, view.top + 50), 22, Paint()..color = const Color(0xFFFFF3C4));
    canvas.drawCircle(Offset(view.right - 52, view.top + 44), 20, Paint()..color = const Color(0xFF1E3A24));

    // Zombies, farthest first so nearer ones draw on top.
    final list = [...zt.zombies]..sort((a, b) => a.progress.compareTo(b.progress));
    for (final z in list) {
      _zombie(canvas, z, identical(zt.typer.locked, z));
    }
    // Labels on top of every zombie.
    for (final z in list) {
      _label(canvas, z, identical(zt.typer.locked, z));
    }

    // Shots from the seed-spitter at the fence.
    const gun = Offset(0, ZombieTyperGame.fenceY + 30);
    for (final (to, t) in g.shots) {
      final p = Offset.lerp(gun, to, t / 0.15)!;
      canvas.drawCircle(p, 5, Paint()..color = const Color(0xFFCDDC39));
    }

    // Fence and the seed-spitter plant.
    final fy = ZombieTyperGame.fenceY;
    canvas.drawRect(Rect.fromLTRB(view.left, fy, view.right, fy + 12), Paint()..color = const Color(0xFF8D6E63));
    for (var x = view.left + 10; x < view.right; x += 26) {
      canvas.drawRect(Rect.fromLTWH(x, fy - 26, 14, 50), Paint()..color = const Color(0xFFA1887F));
    }
    canvas.drawCircle(gun, 18, Paint()..color = const Color(0xFF43A047));
    canvas.drawCircle(gun.translate(0, -10), 7, Paint()..color = const Color(0xFF2E7D32));
    // Hearts.
    for (var i = 0; i < ZombieTyper.startHearts; i++) {
      drawCenteredText(canvas, i < zt.hearts ? '❤️' : '🖤', Offset(view.left + 28 + i * 30, fy + 44), size: 20);
    }

    if (zt.breakLeft > 0 && !zt.over) {
      drawBanner(canvas, 'Wave ${zt.wave}', const Offset(0, -120));
      if (zt.wave == 1) drawCenteredText(canvas, 'Type the word on a zombie to stop it', const Offset(0, -60), size: 16, color: ink);
    }

    // Keyboard.
    canvas.drawRect(Rect.fromLTRB(view.left, ZombieTyperGame.fenceY + 60, view.right, view.bottom), Paint()..color = const Color(0xFF101A12));
    ZombieTyperGame.keyboard.render(canvas, base: const Color(0xFF2F4A35), fill: (k) => k == g.wrongLetter ? const Color(0xFFC0392B) : null);
  }

  void _zombie(Canvas canvas, Zombie z, bool locked) {
    final at = ZombieTyperGame.zombiePos(z);
    final scale = switch (z.kind) { ZombieKind.brute => 1.4, ZombieKind.runner => 0.8, ZombieKind.walker => 1.0 } * (0.7 + 0.3 * z.progress);
    final sway = sin(game.time * (z.kind == ZombieKind.runner ? 12 : 6) + z.x * 9) * 4 * scale;
    final skin = switch (z.kind) { ZombieKind.brute => const Color(0xFF689F38), ZombieKind.runner => const Color(0xFFAED581), ZombieKind.walker => const Color(0xFF8BC34A) };
    canvas.save();
    canvas.translate(at.dx + sway, at.dy);
    canvas.scale(scale);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 4), width: 40, height: 10), Paint()..color = const Color(0x55000000));
    // Legs, body and arms reaching forward.
    final leg = sin(game.time * 8 + z.x * 5) * 5;
    canvas.drawRect(Rect.fromLTWH(-10 + leg, -14, 7, 16), Paint()..color = const Color(0xFF37474F));
    canvas.drawRect(Rect.fromLTWH(3 - leg, -14, 7, 16), Paint()..color = const Color(0xFF37474F));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -42, 28, 30), const Radius.circular(6)), Paint()..color = const Color(0xFF6D4C41));
    canvas.drawRect(const Rect.fromLTWH(-20, -38, 8, 22), Paint()..color = skin);
    canvas.drawRect(const Rect.fromLTWH(12, -38, 8, 22), Paint()..color = skin);
    canvas.drawCircle(const Offset(0, -56), 16, Paint()..color = skin);
    canvas.drawCircle(const Offset(-6, -58), 4, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(const Offset(6, -58), 3, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(const Offset(-6, -58), 1.8, Paint()..color = const Color(0xFFD32F2F));
    canvas.drawCircle(const Offset(6, -58), 1.5, Paint()..color = const Color(0xFFD32F2F));
    canvas.drawRect(const Rect.fromLTWH(-6, -48, 12, 3), Paint()..color = const Color(0xFF33691E));
    if (locked) {
      canvas.drawCircle(const Offset(0, -40), 34, Paint()
        ..color = gold.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    canvas.restore();
  }

  void _label(Canvas canvas, Zombie z, bool locked) {
    final at = ZombieTyperGame.zombiePos(z);
    final scale = switch (z.kind) { ZombieKind.brute => 1.4, ZombieKind.runner => 0.8, ZombieKind.walker => 1.0 } * (0.7 + 0.3 * z.progress);
    final size = locked ? 22.0 : 18.0;
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(text: z.word.substring(0, z.typed), style: TextStyle(color: gold, fontSize: size, fontWeight: FontWeight.w900)),
        TextSpan(text: z.word.substring(z.typed), style: TextStyle(color: ink, fontSize: size, fontWeight: FontWeight.w900)),
      ]),
      textDirection: TextDirection.ltr,
    )..layout();
    final center = Offset((at.dx).clamp(-190 + tp.width / 2, 190 - tp.width / 2), at.dy - 84 * scale);
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: tp.width + 16, height: tp.height + 6), const Radius.circular(12));
    canvas.drawRRect(pill, Paint()..color = locked ? const Color(0xEE000000) : const Color(0xAA000000));
    if (locked) {
      canvas.drawRRect(pill, Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
