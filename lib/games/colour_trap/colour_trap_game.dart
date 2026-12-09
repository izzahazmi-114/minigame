import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'colour_trap_logic.dart';

/// The ink of each colour: bright enough to read on the dark card.
const Map<TrapColour, Color> trapInk = {
  TrapColour.red: Color(0xFFFF4D4D),
  TrapColour.blue: Color(0xFF4D8DFF),
  TrapColour.green: Color(0xFF3DDC6B),
  TrapColour.yellow: Color(0xFFFFE14D),
  TrapColour.purple: Color(0xFFC07BFF),
  TrapColour.orange: Color(0xFFFF9A3D),
};

/// Colour Trap: a colour word written in a different ink. Tap the ink
/// colour (or the word, when the rule says WORD) before the card's time runs
/// out. A wrong tap or a card left too long costs one of three lives.
class ColourTrapGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ColourTrapGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);

  /// The word card, below the top bar, the status pill and the timer.
  static const Rect cardRect = Rect.fromLTWH(-180, -150, 360, 150);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late ColourTrap trap;

  /// Seconds left to answer the card on screen.
  double cardLeft = ColourTrap.cardTime(1);

  /// Set while the last answer shows green (right) or red (wrong).
  TrapResult? flash;
  TrapColour? tappedColour;
  double _flashTimer = 0;
  double? _endTimer;

  @override
  String get scoreKey => 'colour_trap';

  @override
  Color backgroundColor() => const Color(0xFF15131F);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ColourTrapView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    trap = ColourTrap(rng: rng);
    cardLeft = ColourTrap.cardTime(1);
    flash = null;
    tappedColour = null;
    _endTimer = null;
  }

  /// Where life [i]'s heart is drawn: above the timer bar, on the left.
  static Offset heartCenter(int i) => Offset(cardRect.left + 12 + i * 28.0, -246);

  bool get canAnswer => flash == null && _endTimer == null && !isGameOver.value;

  /// Where answer button [i] of [count] sits: two columns, from the top.
  static Rect buttonRect(int i, int count) {
    const w = 176.0, h = 70.0, gap = 14.0;
    final col = i % 2, row = i ~/ 2;
    return Rect.fromLTWH(col == 0 ? -w - gap / 2 : gap / 2, 70 + row * (h + gap), w, h);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    final buttons = trap.buttons;
    for (var i = 0; i < buttons.length; i++) {
      if (buttonRect(i, buttons.length).inflate(4).contains(p)) {
        answer(buttons[i]);
        return;
      }
    }
  }

  /// Answers the card on screen with [colour].
  void answer(TrapColour colour) {
    if (!canAnswer) return;
    final points = trap.points;
    final levelBefore = trap.level;
    tappedColour = colour;
    if (trap.answer(colour) == TrapResult.correct) {
      _right(points, levelUp: trap.level > levelBefore);
    } else {
      _wrong();
    }
  }

  void _right(int points, {required bool levelUp}) {
    addScore(points);
    sfx(Sfx.ding, volume: 0.6);
    // Beside the rule pill, clear of it and the card.
    world.add(FloatingText('+$points', at: Vector2(cardRect.right - 26, cardRect.top - 36), color: const Color(0xFF7CFFB2), fontSize: 20, rise: 16, life: 0.6));
    if (levelUp) {
      sfx(Sfx.levelup);
      final news = switch (trap.level) {
        3 => 'Watch the rule!',
        5 => 'More colours!',
        7 => 'Buttons move!',
        _ => 'Level ${trap.level}!',
      };
      world.add(FloatingText(news, at: Vector2(0, cardRect.center.dy), color: const Color(0xFFFFE14D), fontSize: 30, rise: 40, life: 1.3));
      world.add(Burst(at: Vector2(0, cardRect.center.dy), color: const Color(0xFFFFE14D), count: 22, speed: 180, size: 4));
    }
    flash = TrapResult.correct;
    _flashTimer = 0;
  }

  /// A wrong tap or a card left too long: one life gone.
  void _wrong({bool slow = false}) {
    sfx(Sfx.error, volume: 0.6);
    shake(5);
    buzz();
    // Rises from the heart that was just lost.
    final lost = heartCenter(trap.lives);
    world.add(FloatingText('−1', at: Vector2(lost.dx, lost.dy), color: const Color(0xFFFF6B6B), fontSize: 22, rise: 24, life: 0.8));
    flash = slow ? TrapResult.timeout : TrapResult.wrong;
    _flashTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.8) endGame();
      return;
    }
    status.value = 'Level ${trap.level} · ${trap.correct} right';
    if (flash != null) {
      _flashTimer += dt;
      if (_flashTimer > (flash == TrapResult.correct ? 0.25 : 0.9)) {
        flash = null;
        tappedColour = null;
        if (trap.over) {
          status.value = 'Out of lives! ${trap.correct} right';
          _endTimer = 0;
          return;
        }
        trap.next();
        cardLeft = ColourTrap.cardTime(trap.level);
      }
      return;
    }
    cardLeft = max(0, cardLeft - dt);
    if (cardLeft <= 0) {
      trap.timeout();
      _wrong(slow: true);
    }
  }
}

class ColourTrapView extends Component with HasGameReference<ColourTrapGame> {
  static const Color ink = Color(0xFFF1F0FA);
  static const Color gold = Color(0xFFFFE14D);
  static const Color inkRule = Color(0xFF2EC4B6);
  static const Color wordRule = Color(0xFFFF5D8F);

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.trap;
    final view = g.camera.visibleWorldRect;
    final card = ColourTrapGame.cardRect;

    // Lives on the left, level pips on the right.
    for (var i = 0; i < ColourTrap.startLives; i++) {
      drawCenteredText(canvas, i < t.lives ? '♥' : '♡', ColourTrapGame.heartCenter(i), size: 22, color: i < t.lives ? const Color(0xFFFF4D4D) : const Color(0x66FFFFFF));
    }
    for (var i = 0; i < ColourTrap.maxLevel; i++) {
      final at = Offset(card.right - 8 - (ColourTrap.maxLevel - 1 - i) * 18, -246);
      canvas.drawCircle(at, 6, Paint()..color = i < t.level ? gold : const Color(0x33FFFFFF));
    }

    // This card's time, running down.
    final bar = Rect.fromLTWH(view.left + 30, -222, view.width - 60, 10);
    final share = g.flash == null ? g.cardLeft / ColourTrap.cardTime(t.level) : 0.0;
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * share, bar.height), const Radius.circular(5)),
      Paint()..color = share < 0.35 ? const Color(0xFFFF6B6B) : gold,
    );

    // The rule: what to tap. It changes colour when it flips.
    final word = t.card.rule == TrapRule.word;
    final rule = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -186), width: 250, height: 40), const Radius.circular(20));
    canvas.drawRRect(rule, Paint()..color = word ? wordRule : inkRule);
    drawCenteredText(canvas, word ? 'Tap the WORD' : 'Tap the INK colour', rule.center, size: 20, color: const Color(0xFF15131F));

    // The word card.
    final cardR = RRect.fromRectAndRadius(card, const Radius.circular(24));
    canvas.drawRRect(cardR.shift(const Offset(0, 6)), Paint()..color = const Color(0x66000000));
    final edge = switch (g.flash) {
      TrapResult.correct => const Color(0xFF2E9E5B),
      TrapResult.wrong || TrapResult.timeout => const Color(0xFFC0392B),
      null => const Color(0xFF2A2740),
    };
    canvas.drawRRect(cardR, Paint()..color = const Color(0xFF221F33));
    canvas.drawRRect(cardR, Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    drawCenteredText(canvas, t.card.word.word, card.center, size: 62, color: trapInk[t.card.ink]!);

    if (g.flash == TrapResult.wrong || g.flash == TrapResult.timeout) {
      final right = t.card.answer.word;
      final slow = g.flash == TrapResult.timeout ? 'Too slow! ' : '';
      drawCenteredText(canvas, word ? '${slow}The word was $right' : '${slow}The ink was $right', Offset(0, card.bottom + 26), size: 16, color: const Color(0xFFFFB3B3), weight: FontWeight.w700);
    } else if (t.streak >= 3) {
      drawCenteredText(canvas, '🔥 ${t.streak} in a row', Offset(0, card.bottom + 26), size: 16, color: const Color(0xFFFFA94D));
    }

    // Answer buttons: the colour's name in white, with a swatch.
    final buttons = t.buttons;
    for (var i = 0; i < buttons.length; i++) {
      final c = buttons[i];
      final r = ColourTrapGame.buttonRect(i, buttons.length);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
      final picked = g.tappedColour == c;
      final fill = !picked
          ? const Color(0xFF2E2A45)
          : g.flash == TrapResult.correct
              ? const Color(0xFF2E9E5B)
              : const Color(0xFFC0392B);
      canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(rr, Paint()..color = fill);
      canvas.drawCircle(Offset(r.left + 30, r.center.dy), 15, Paint()..color = trapInk[c]!);
      drawCenteredText(canvas, c.word, Offset(r.center.dx + 16, r.center.dy), size: 22, color: ink);
    }
  }
}
