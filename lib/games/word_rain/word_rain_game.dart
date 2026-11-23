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
import 'rain_logic.dart';

/// Word Rain: words fall from the clouds. Type them to pop them before they
/// land and fill your bucket.
class WordRainGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  WordRainGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double skyTop = -300;
  static const double groundY = 130;
  static const LetterKeyboard keyboard = LetterKeyboard(top: 180);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late WordRain rain;
  double time = 0;
  String? wrongLetter;
  double _wrongTimer = 0;
  double? _endTimer;

  /// Splashes where drops landed: position and age.
  final List<(Offset, double)> splashes = [];

  @override
  String get scoreKey => 'word_rain';

  @override
  Color backgroundColor() => const Color(0xFF1B2838);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(WordRainView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    rain = WordRain(rng: rng);
    splashes.clear();
    wrongLetter = null;
    _endTimer = null;
  }

  static Offset dropPos(RainDrop d) => Offset(d.x * 150, skyTop + (groundY - 20 - skyTop) * min(1.0, d.fall));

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
    if (_endTimer != null || isGameOver.value) return;
    final (hit, d, gone) = rain.type(letter);
    switch (hit) {
      case TypeHit.miss:
        wrongLetter = letter;
        _wrongTimer = 0;
        sfx(Sfx.error, volume: 0.4);
      case TypeHit.progress:
        sfx(Sfx.tap, volume: 0.45);
      case TypeHit.done:
        var total = 0;
        for (final x in gone) {
          final pts = WordRain.pointsFor(x);
          total += pts;
          final at = dropPos(x);
          world.add(Burst(at: Vector2(at.dx, at.dy), color: _color(x.kind), count: 16, speed: 170, size: 3.5));
        }
        addScore(total);
        final at = dropPos(d!);
        switch (d.kind) {
          case DropKind.rain:
            sfx(Sfx.pop, volume: 0.7);
          case DropKind.ice:
            sfx(Sfx.powerup);
            world.add(FloatingText('Freeze!', at: Vector2(0, -150), color: const Color(0xFFB3E5FC), fontSize: 30, rise: 30, life: 1.2));
          case DropKind.sun:
            sfx(Sfx.cheer);
            world.add(FloatingText('Sunshine! All clear', at: Vector2(0, -150), color: const Color(0xFFFFE066), fontSize: 28, rise: 30, life: 1.4));
        }
        world.add(FloatingText('+$total', at: Vector2(at.dx, at.dy - 30), color: const Color(0xFFFFFFFF), fontSize: 20, rise: 40, life: 0.8));
    }
  }

  static Color _color(DropKind k) => switch (k) {
    DropKind.rain => const Color(0xFF4FC3F7),
    DropKind.ice => const Color(0xFFE1F5FE),
    DropKind.sun => const Color(0xFFFFD54F),
  };

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    for (var i = splashes.length - 1; i >= 0; i--) {
      final (p, t) = splashes[i];
      if (t + dt > 0.5) {
        splashes.removeAt(i);
      } else {
        splashes[i] = (p, t + dt);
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
      if (_endTimer! > 1.0) endGame();
      return;
    }
    for (final d in rain.update(dt)) {
      splashes.add((Offset(d.x * 150, groundY), 0));
      sfx(Sfx.splash, volume: 0.6);
      shake(5);
      buzz();
    }
    if (rain.over) {
      sfx(Sfx.lose);
      status.value = 'Bucket full! ${rain.popped} popped';
      _endTimer = 0;
      return;
    }
    status.value = '${rain.popped} popped · ${rain.time.floor()}s';
  }
}

class WordRainView extends Component with HasGameReference<WordRainGame> {
  static const Color ink = Color(0xFFFFFFFF);
  static const Color gold = Color(0xFFFFE066);

  @override
  void render(Canvas canvas) {
    final g = game;
    final r = g.rain;
    final view = g.camera.visibleWorldRect;
    final sky = Rect.fromLTRB(view.left, view.top, view.right, WordRainGame.groundY);
    canvas.drawRect(sky, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: r.frozen > 0 ? const [Color(0xFF4A6FA5), Color(0xFFB3D4F5)] : const [Color(0xFF263850), Color(0xFF4B6584)],
      ).createShader(sky));

    // Background streaks of rain.
    final streak = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 1.5;
    for (var i = 0; i < 40; i++) {
      final x = view.left + (i * 53.0) % view.width;
      final y = view.top + ((i * 97.0) + (r.frozen > 0 ? 0 : g.time * 500)) % (WordRainGame.groundY - view.top);
      canvas.drawLine(Offset(x, y), Offset(x - 3, y + 14), streak);
    }

    // Clouds.
    for (var i = 0; i < 4; i++) {
      final cx = -150 + i * 100.0 + sin(g.time * 0.4 + i) * 10;
      final cy = WordRainGame.skyTop - 40.0;
      final paint = Paint()..color = const Color(0xFFCFD8DC);
      canvas.drawCircle(Offset(cx - 25, cy + 8), 24, paint);
      canvas.drawCircle(Offset(cx, cy - 4), 32, paint);
      canvas.drawCircle(Offset(cx + 28, cy + 8), 22, paint);
    }

    // Drops.
    for (final d in r.drops) {
      _drop(canvas, d, identical(r.typer.locked, d));
    }

    // Ground and splashes.
    canvas.drawRect(Rect.fromLTRB(view.left, WordRainGame.groundY, view.right, WordRainGame.groundY + 50), Paint()..color = const Color(0xFF4E7D3A));
    for (final (p, t) in g.splashes) {
      canvas.drawCircle(p, 10 + t * 60, Paint()
        ..color = Color.fromRGBO(79, 195, 247, 1 - t * 2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }

    // The bucket fills as drops land.
    final bucket = Rect.fromCenter(center: Offset(view.right - 46, WordRainGame.groundY + 24), width: 54, height: 40);
    final fill = r.landed / WordRain.bucketSize;
    canvas.drawRRect(RRect.fromRectAndRadius(bucket, const Radius.circular(6)), Paint()..color = const Color(0xFF90A4AE));
    canvas.drawRect(Rect.fromLTRB(bucket.left + 4, bucket.bottom - 4 - (bucket.height - 8) * fill, bucket.right - 4, bucket.bottom - 4), Paint()..color = const Color(0xFF29B6F6));
    drawCenteredText(canvas, '${r.landed}/${WordRain.bucketSize}', Offset(bucket.left - 30, bucket.center.dy), size: 15, color: ink);

    if (r.frozen > 0) {
      drawCenteredText(canvas, '❄️ ${r.frozen.toStringAsFixed(1)}s', Offset(view.left + 50, WordRainGame.groundY + 24), size: 16, color: const Color(0xFFE1F5FE));
    }
    if (r.time < 3) drawCenteredText(canvas, 'Type the falling words!', const Offset(0, -150), size: 20, color: gold);

    canvas.drawRect(Rect.fromLTRB(view.left, WordRainGame.groundY + 50, view.right, view.bottom), Paint()..color = const Color(0xFF14202C));
    WordRainGame.keyboard.render(canvas, base: const Color(0xFF34495E), fill: (k) => k == g.wrongLetter ? const Color(0xFFC0392B) : null);
  }

  void _drop(Canvas canvas, RainDrop d, bool locked) {
    final at = WordRainGame.dropPos(d);
    final color = WordRainGame._color(d.kind);
    // A raindrop shape behind the word.
    final path = Path()
      ..moveTo(at.dx, at.dy - 38)
      ..quadraticBezierTo(at.dx + 20, at.dy - 10, at.dx + 16, at.dy + 4)
      ..arcToPoint(Offset(at.dx - 16, at.dy + 4), radius: const Radius.circular(16))
      ..quadraticBezierTo(at.dx - 20, at.dy - 10, at.dx, at.dy - 38)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85));
    if (d.kind != DropKind.rain) drawCenteredText(canvas, d.kind == DropKind.ice ? '❄️' : '☀️', at.translate(0, -6), size: 16);

    final size = locked ? 22.0 : 19.0;
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(text: d.word.substring(0, d.typed), style: TextStyle(color: gold, fontSize: size, fontWeight: FontWeight.w900)),
        TextSpan(text: d.word.substring(d.typed), style: TextStyle(color: ink, fontSize: size, fontWeight: FontWeight.w900)),
      ]),
      textDirection: TextDirection.ltr,
    )..layout();
    final c = Offset(at.dx.clamp(-195 + tp.width / 2, 195 - tp.width / 2), at.dy + 30);
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: tp.width + 16, height: tp.height + 6), const Radius.circular(12));
    canvas.drawRRect(pill, Paint()..color = locked ? const Color(0xEE0D1B2A) : const Color(0xAA0D1B2A));
    if (locked) {
      canvas.drawRRect(pill, Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }
}
