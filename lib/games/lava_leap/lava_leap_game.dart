import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'lava_logic.dart';

/// Lava Leap: type the word on the next block to jump up to it before the
/// rising lava gets you.
class LavaLeapGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  LavaLeapGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double stepPx = 120;
  static const double laneX = 120;
  static const double standY = 60;
  static const double keyboardTop = 160;
  static const double jumpTime = 0.28;

  static const List<String> rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  static const Size keySize = Size(36, 54);
  static const double keyGap = 4;

  static Offset? keyPos(String letter) {
    for (var r = 0; r < rows.length; r++) {
      final c = rows[r].indexOf(letter);
      if (c < 0) continue;
      final n = rows[r].length;
      return Offset((c - (n - 1) / 2) * (keySize.width + keyGap), 205 + r * (keySize.height + 8));
    }
    return null;
  }

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late LavaLeap leap;
  double time = 0;

  /// Camera height in blocks; eases toward the block you're on.
  double cam = 0;

  /// Time since the last jump started, or null when standing still.
  double? jumpT;
  String? wrongLetter;
  double _wrongTimer = 0;
  double? _deathTimer;
  int _lastTick = 0;

  @override
  String get scoreKey => 'lava_leap';

  @override
  Color backgroundColor() => const Color(0xFF1A0F14);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LavaLeapView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    leap = LavaLeap(rng: rng);
    cam = 0;
    jumpT = null;
    wrongLetter = null;
    _deathTimer = null;
  }

  /// Screen y of the top of block height [h].
  double screenY(double h) => standY - (h - cam) * stepPx;

  int get wpm => leap.time < 3 ? 0 : ((leap.lettersTyped / 5) / (leap.time / 60)).round();

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (final row in rows) {
      for (final ch in row.split('')) {
        final k = keyPos(ch)!;
        if ((p.dx - k.dx).abs() <= (keySize.width + keyGap) / 2 && (p.dy - k.dy).abs() <= (keySize.height + 8) / 2) {
          typeLetter(ch);
          return;
        }
      }
    }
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
    if (leap.dead || isGameOver.value) return;
    final word = leap.next.word;
    final clean = leap.wordMistakes == 0;
    switch (leap.type(letter)) {
      case LavaResult.right:
        sfx(Sfx.tap, volume: 0.5);
      case LavaResult.wrong:
        wrongLetter = letter;
        _wrongTimer = 0;
        sfx(Sfx.error, volume: 0.45);
        shake(3);
      case LavaResult.jumped:
        final pts = 10 * word.length + (clean ? 5 * word.length : 0);
        addScore(pts);
        sfx(Sfx.jump, volume: 0.7);
        jumpT = 0;
        final top = Vector2(leap.blocks[leap.at].lane * laneX, screenY(leap.at.toDouble()) - 40);
        world.add(FloatingText(clean ? 'Perfect +$pts' : '+$pts', at: top, color: const Color(0xFFFFE066), fontSize: 20, rise: 40, life: 0.8));
        if (leap.at % 10 == 0) {
          sfx(Sfx.levelup);
          world.add(FloatingText('Height ${leap.at}! Longer words…', at: Vector2(0, -250), color: const Color(0xFFFFA94D), fontSize: 22, rise: 30, life: 1.6));
        }
      case LavaResult.ignored:
        break;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final death = _deathTimer;
    if (death != null) {
      _deathTimer = death + dt;
      if (_deathTimer! > 1.2) endGame();
      return;
    }
    if (wrongLetter != null) {
      _wrongTimer += dt;
      if (_wrongTimer > 0.3) wrongLetter = null;
    }
    final j = jumpT;
    if (j != null) jumpT = j + dt >= jumpTime ? null : j + dt;
    cam += (leap.at - cam) * min(1.0, dt * 6);

    if (leap.update(dt)) {
      sfx(Sfx.splash);
      sfx(Sfx.lose);
      shake(16);
      buzz(heavy: true);
      world.add(Burst(at: Vector2(leap.blocks[leap.at].lane * laneX, standY - 20), color: const Color(0xFFFF6A00), count: 40, speed: 260, size: 5));
      status.value = 'Burnt at height ${leap.at}!';
      _deathTimer = 0;
      return;
    }
    // Tick faster as the lava gets close.
    if (leap.time > LavaLeap.graceTime && leap.room < 1.2) {
      final t = (time * 4).floor();
      if (t != _lastTick) {
        _lastTick = t;
        if (t.isEven) sfx(Sfx.tick, volume: 0.5);
      }
    }
    final wait = LavaLeap.graceTime - leap.time;
    status.value = wait > 0 ? 'Get ready… ${wait.ceil()}' : 'Height ${leap.at} · $wpm wpm';
  }
}

class LavaLeapView extends Component with HasGameReference<LavaLeapGame> {
  static const Color ink = Color(0xFFFFF4E6);
  static const Color gold = Color(0xFFFFE066);

  @override
  void render(Canvas canvas) {
    final g = game;
    final l = g.leap;
    final view = g.camera.visibleWorldRect;
    final play = Rect.fromLTRB(view.left, view.top, view.right, LavaLeapGame.keyboardTop);

    canvas.save();
    canvas.clipRect(play);
    // Sky turns from dark rock to red glow near the lava.
    canvas.drawRect(play, Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A0F14), Color(0xFF4A1A12)])
          .createShader(play));

    // Blocks, from the one below you up to a few ahead.
    for (var i = max(0, l.at - 2); i < min(l.blocks.length, l.at + 5); i++) {
      final b = l.blocks[i];
      final top = g.screenY(i.toDouble());
      if (top < play.top - 60 || top > play.bottom + 40) continue;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(b.lane * LavaLeapGame.laneX, top + 18), width: 124, height: 36), const Radius.circular(8));
      final isNext = i == l.at + 1;
      canvas.drawRRect(r.shift(const Offset(0, 5)), Paint()..color = const Color(0x66000000));
      canvas.drawRRect(r, Paint()..color = isNext ? const Color(0xFF8D6E63) : const Color(0xFF5D4037));
      canvas.drawRect(Rect.fromLTWH(r.left + 4, r.top, r.width - 8, 6), Paint()..color = const Color(0x33FFFFFF));
      if (i > l.at && b.word.isNotEmpty) _word(canvas, b.word, Offset(b.lane * LavaLeapGame.laneX, top - 22), isNext ? l.typed : '', isNext);
    }

    _player(canvas);

    // Lava.
    final lavaTop = g.screenY(l.lava);
    if (lavaTop < play.bottom) {
      final path = Path()..moveTo(play.left, play.bottom);
      for (var x = play.left; x <= play.right; x += 10) {
        path.lineTo(x, lavaTop + sin(x / 30 + g.time * 3) * 5 + sin(x / 13 - g.time * 5) * 2);
      }
      path
        ..lineTo(play.right, play.bottom)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0x55FF6A00)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
      canvas.drawPath(path, Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: const [Color(0xFFFFC107), Color(0xFFFF5722), Color(0xFFB71C1C)])
            .createShader(Rect.fromLTRB(play.left, lavaTop, play.right, lavaTop + 200)));
      // Bubbles.
      for (var k = 0; k < 7; k++) {
        final phase = (g.time * 0.7 + k * 0.37) % 1.0;
        final bx = play.left + (k * 67 + 30) % play.width;
        canvas.drawCircle(Offset(bx, lavaTop + 30 + (1 - phase) * 60), 4 + 4 * phase, Paint()..color = Color.fromRGBO(255, 235, 59, 0.6 * (1 - phase)));
      }
    }

    // Red warning edge when the lava is close.
    if (l.time > LavaLeap.graceTime && l.room < 1.2 && !l.dead) {
      final a = (0.25 + 0.2 * sin(g.time * 10)) * (1.2 - l.room) / 1.2;
      canvas.drawRect(play, Paint()
        ..color = Color.fromRGBO(255, 40, 0, a.clamp(0, 1))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24);
    }
    if (l.time < LavaLeap.graceTime) {
      drawCenteredText(canvas, 'Type the word to jump!', const Offset(0, -320), size: 20, color: gold);
    }
    canvas.restore();

    // Keyboard panel.
    canvas.drawRect(Rect.fromLTRB(view.left, LavaLeapGame.keyboardTop, view.right, view.bottom), Paint()..color = const Color(0xFF24161C));
    final want = l.dead ? null : l.next.word[l.typed.length];
    for (final row in LavaLeapGame.rows) {
      for (final ch in row.split('')) {
        final at = LavaLeapGame.keyPos(ch)!;
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: LavaLeapGame.keySize.width, height: LavaLeapGame.keySize.height), const Radius.circular(8));
        final wrong = g.wrongLetter == ch;
        // Early on, the next letter's key glows to help new typists.
        final helped = ch == want && l.at < 5;
        canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x66000000));
        canvas.drawRRect(r, Paint()..color = wrong ? const Color(0xFFC0392B) : (helped ? const Color(0xFF8D5524) : const Color(0xFF4E342E)));
        drawCenteredText(canvas, ch.toUpperCase(), at, size: 20, color: ink);
      }
    }
  }

  /// A word above a block, with the letters typed so far in gold.
  void _word(Canvas canvas, String word, Offset at, String typed, bool active) {
    final size = active ? 26.0 : 18.0;
    final spans = <TextSpan>[
      TextSpan(text: word.substring(0, typed.length), style: TextStyle(color: gold, fontSize: size, fontWeight: FontWeight.w900)),
      TextSpan(text: word.substring(typed.length), style: TextStyle(color: active ? ink : ink.withValues(alpha: 0.45), fontSize: size, fontWeight: FontWeight.w900)),
    ];
    final tp = TextPainter(text: TextSpan(children: spans), textDirection: TextDirection.ltr)..layout();
    if (active) {
      final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: tp.width + 24, height: tp.height + 8), const Radius.circular(14));
      canvas.drawRRect(pill, Paint()..color = const Color(0xCC000000));
      final wrong = game.wrongLetter != null;
      canvas.drawRRect(pill, Paint()
        ..color = wrong ? const Color(0xFFFF5252) : gold.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  void _player(Canvas canvas) {
    final g = game;
    final l = g.leap;
    final to = Offset(l.blocks[l.at].lane * LavaLeapGame.laneX, g.screenY(l.at.toDouble()));
    var pos = to;
    final j = g.jumpT;
    if (j != null && l.at > 0) {
      final t = j / LavaLeapGame.jumpTime;
      final from = Offset(l.blocks[l.at - 1].lane * LavaLeapGame.laneX, g.screenY(l.at - 1.0));
      pos = Offset(lerpDouble(from.dx, to.dx, t)!, lerpDouble(from.dy, to.dy, t)! - sin(t * pi) * 50);
    }
    if (l.dead) {
      final t = min(1.0, g._deathTimer ?? 0);
      pos = pos.translate(0, t * 60);
    }
    // A little round explorer with a helmet.
    canvas.drawOval(Rect.fromCenter(center: pos.translate(0, -2), width: 34, height: 8), Paint()..color = const Color(0x55000000));
    canvas.drawCircle(pos.translate(0, -24), 20, Paint()..color = l.dead ? const Color(0xFF5D4037) : const Color(0xFF4FC3F7));
    canvas.drawArc(Rect.fromCircle(center: pos.translate(0, -28), radius: 21), pi, pi, true, Paint()..color = const Color(0xFFFFCA28));
    final scared = l.room < 1 && !l.dead;
    canvas.drawCircle(pos.translate(-7, -22), scared ? 4 : 3, Paint()..color = const Color(0xFF1A0F14));
    canvas.drawCircle(pos.translate(7, -22), scared ? 4 : 3, Paint()..color = const Color(0xFF1A0F14));
    if (scared) canvas.drawCircle(pos.translate(0, -12), 4, Paint()..color = const Color(0xFF1A0F14));
  }
}
