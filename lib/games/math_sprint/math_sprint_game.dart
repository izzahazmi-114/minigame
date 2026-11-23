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
import '../../shared/mini_game.dart';
import 'sprint_logic.dart';

/// Math Sprint: answer as many sums as you can in 60 seconds.
class MathSprintGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  MathSprintGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double roundTime = 60;
  static const double wrongCost = 3;

  /// Keypad labels, row by row. C clears, ⌫ deletes one digit.
  static const List<String> keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'];
  static Offset keyPos(int i) => Offset(((i % 3) - 1) * 124.0, 40 + (i ~/ 3) * 84.0);
  static const Size keySize = Size(112, 72);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late MathSprint sprint;
  double timeLeft = roundTime;
  double time = 0;

  /// Set while the last answer is shown green (right) or red (wrong).
  SprintResult? flash;
  double _flashTimer = 0;
  String shownAnswer = '';
  double? _endTimer;

  @override
  String get scoreKey => 'math_sprint';

  @override
  Color backgroundColor() => const Color(0xFF14213D);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(MathSprintView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    sprint = MathSprint(rng: rng);
    timeLeft = roundTime;
    flash = null;
    _endTimer = null;
  }

  bool get canType => flash == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (var i = 0; i < keys.length; i++) {
      final k = keyPos(i);
      if ((p.dx - k.dx).abs() < keySize.width / 2 && (p.dy - k.dy).abs() < keySize.height / 2) {
        pressKey(keys[i]);
        return;
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.backspace) {
      pressKey('⌫');
    } else if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.delete) {
      pressKey('C');
    } else {
      final c = event.character;
      if (c == null || !RegExp(r'^[0-9]$').hasMatch(c)) return KeyEventResult.ignored;
      pressKey(c);
    }
    return KeyEventResult.handled;
  }

  /// Presses one keypad key by its label.
  void pressKey(String key) {
    if (!canType) return;
    if (key == 'C') {
      sprint.clear();
      sfx(Sfx.slide, volume: 0.5);
      return;
    }
    if (key == '⌫') {
      sprint.backspace();
      sfx(Sfx.click, volume: 0.5);
      return;
    }
    final points = sprint.points;
    final levelBefore = sprint.level;
    final r = sprint.type(int.parse(key));
    switch (r) {
      case SprintResult.typing:
        sfx(Sfx.tap, volume: 0.5);
      case SprintResult.correct:
        _right(points, levelUp: sprint.level > levelBefore);
      case SprintResult.wrong:
        _wrong();
    }
  }

  void _right(int points, {required bool levelUp}) {
    addScore(points);
    sfx(Sfx.ding, volume: 0.6);
    world.add(FloatingText('+$points', at: Vector2(0, -150), color: const Color(0xFF7CFFB2), fontSize: 28, rise: 50, life: 0.7));
    if (levelUp) {
      sfx(Sfx.levelup);
      world.add(FloatingText('Level ${sprint.level}!', at: Vector2(0, -250), color: const Color(0xFFFFD447), fontSize: 30, rise: 40, life: 1.2));
      world.add(Burst(at: Vector2(0, -170), color: const Color(0xFFFFD447), count: 22, speed: 180, size: 4));
    }
    shownAnswer = sprint.typed;
    flash = SprintResult.correct;
    _flashTimer = 0;
  }

  void _wrong() {
    shownAnswer = '${sprint.question.answer}';
    timeLeft = max(0, timeLeft - wrongCost);
    sfx(Sfx.error, volume: 0.6);
    shake(5);
    buzz();
    world.add(FloatingText('−${wrongCost.toInt()}s', at: Vector2(0, -290), color: const Color(0xFFFF6B6B), fontSize: 22, rise: 30, life: 0.8));
    flash = SprintResult.wrong;
    _flashTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.8) endGame();
      return;
    }
    if (flash != null) {
      _flashTimer += dt;
      if (_flashTimer > (flash == SprintResult.correct ? 0.3 : 0.9)) {
        flash = null;
        sprint.next();
      }
    }
    final before = timeLeft.ceil();
    timeLeft = max(0, timeLeft - dt);
    if (timeLeft <= 5 && timeLeft.ceil() != before) sfx(Sfx.tick);
    status.value = 'Level ${sprint.level} · ${sprint.correct} right · ${timeLeft.ceil()}s';
    if (timeLeft <= 0) {
      status.value = 'Time! ${sprint.correct} right';
      flash = null;
      _endTimer = 0;
    }
  }
}

class MathSprintView extends Component with HasGameReference<MathSprintGame> {
  static const Color ink = Color(0xFFF1F5FF);
  static const Color gold = Color(0xFFFFD447);

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.sprint;
    final view = g.camera.visibleWorldRect;

    // Timer bar.
    final bar = Rect.fromLTWH(view.left + 30, -330, view.width - 60, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * (g.timeLeft / MathSprintGame.roundTime), bar.height), const Radius.circular(5)),
      Paint()..color = g.timeLeft < 10 ? const Color(0xFFFF6B6B) : gold,
    );
    drawCenteredText(canvas, '${g.timeLeft.ceil()}', const Offset(0, -300), size: 18, color: ink.withValues(alpha: 0.7));

    // Level pips and streak.
    for (var i = 0; i < MathSprint.maxLevel; i++) {
      final at = Offset((i - (MathSprint.maxLevel - 1) / 2) * 22, -268);
      canvas.drawCircle(at, 7, Paint()..color = i < s.level ? gold : const Color(0x33FFFFFF));
    }
    if (s.streak >= 3) {
      drawCenteredText(canvas, '🔥 ${s.streak} in a row', const Offset(0, -240), size: 16, color: const Color(0xFFFFA94D));
    }

    // The question card.
    final card = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -165), width: 360, height: 120), const Radius.circular(24));
    canvas.drawRRect(card.shift(const Offset(0, 6)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(card, Paint()..color = const Color(0xFF233A6B));
    final q = s.question.text;
    drawCenteredText(canvas, '$q =', const Offset(0, -165), size: q.length > 9 ? 44 : 54, color: ink);

    // The answer box.
    final flash = g.flash;
    final boxColor = switch (flash) {
      SprintResult.correct => const Color(0xFF2E9E5B),
      SprintResult.wrong => const Color(0xFFC0392B),
      _ => const Color(0xFFF1F5FF),
    };
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -60), width: 200, height: 76), const Radius.circular(18));
    canvas.drawRRect(box, Paint()..color = boxColor);
    final text = flash == null ? (s.typed.isEmpty ? '?' : s.typed) : g.shownAnswer;
    final faded = flash == null && s.typed.isEmpty;
    final blink = flash == null && (g.time * 2).floor().isEven;
    drawCenteredText(canvas, text + (flash == null && !faded && blink ? '|' : ''), const Offset(0, -60), size: 44,
        color: flash == null ? Color(faded ? 0x55233A6B : 0xFF14213D) : ink);
    if (flash == SprintResult.wrong) {
      drawCenteredText(canvas, 'The answer is ${g.shownAnswer}', const Offset(0, -6), size: 15, color: const Color(0xFFFFB3B3), weight: FontWeight.w700);
    }

    // Keypad.
    for (var i = 0; i < MathSprintGame.keys.length; i++) {
      final k = MathSprintGame.keys[i];
      final at = MathSprintGame.keyPos(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: MathSprintGame.keySize.width, height: MathSprintGame.keySize.height), const Radius.circular(16));
      final digit = k != 'C' && k != '⌫';
      canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(r, Paint()..color = digit ? const Color(0xFF2F4B85) : const Color(0xFF1D2F57));
      drawCenteredText(canvas, k, at, size: digit ? 32 : 26, color: digit ? ink : ink.withValues(alpha: 0.7));
    }
  }
}
