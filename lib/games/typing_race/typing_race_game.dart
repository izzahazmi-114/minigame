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
import 'race_logic.dart';

/// Typing Race: type the sentence to drive your car past the computer cars.
class TypingRaceGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  TypingRaceGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const LetterKeyboard keyboard = LetterKeyboard(top: 140, spaceBar: true);
  static const double resultTime = 2.8;
  static const double trackLeft = -150;
  static const double trackRight = 165;

  static const List<Color> carColors = [Color(0xFFFFC107), Color(0xFF42A5F5), Color(0xFFEF5350), Color(0xFFAB47BC)];

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late TypingRace race;
  double time = 0;
  int racesWon = 0;
  int bestPlace = 4;
  double bestWpm = 0;
  String? wrongKey;
  double _wrongTimer = 0;

  /// Time since the race ended, or null while racing.
  double? _resultTimer;
  int _lastCount = 4;

  @override
  String get scoreKey => 'typing_race';

  @override
  Color backgroundColor() => const Color(0xFF263238);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(TypingRaceView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    racesWon = 0;
    bestPlace = 4;
    bestWpm = 0;
    _newRace(1);
  }

  void _newRace(int n) {
    race = TypingRace(rng: rng, race: n);
    _resultTimer = null;
    _lastCount = 4;
    wrongKey = null;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final k = keyboard.hit(camera.globalToLocal(event.canvasPosition).toOffset());
    if (k != null) typeChar(k);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final c = event.character?.toLowerCase();
    if (c == null || !RegExp(r'^[a-z ]$').hasMatch(c)) return KeyEventResult.ignored;
    typeChar(c);
    return KeyEventResult.handled;
  }

  void typeChar(String c) {
    if (_resultTimer != null || isGameOver.value || !race.started) return;
    if (race.type(c)) {
      sfx(Sfx.tap, volume: 0.35);
      if (race.youFinished) _finish();
    } else {
      wrongKey = c;
      _wrongTimer = 0;
      sfx(Sfx.error, volume: 0.4);
    }
  }

  void _finish() {
    final r = race;
    final pts = r.points;
    addScore(pts);
    bestPlace = min(bestPlace, r.place);
    bestWpm = max(bestWpm, r.wpm);
    if (r.place == 1) racesWon++;
    sfx(r.place <= 3 ? (r.place == 1 ? Sfx.cheer : Sfx.success) : Sfx.lose);
    if (r.place <= 3) {
      world.add(Burst(at: Vector2(trackRight, -300), color: carColors[0], count: 30, speed: 200, size: 4));
    }
    world.add(FloatingText('+$pts', at: Vector2(0, -60), color: const Color(0xFFFFE066), fontSize: 30, rise: 40, life: 1.2));
    _resultTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (wrongKey != null) {
      _wrongTimer += dt;
      if (_wrongTimer > 0.25) wrongKey = null;
    }
    if (isGameOver.value) return;
    final res = _resultTimer;
    if (res != null) {
      _resultTimer = res + dt;
      if (_resultTimer! > resultTime) {
        if (race.place <= 3) {
          _newRace(race.race + 1);
          sfx(Sfx.levelup, volume: 0.6);
        } else {
          endGame();
        }
      }
      return;
    }
    final wasStarted = race.started;
    for (final c in race.update(dt)) {
      sfx(Sfx.ding, volume: 0.4);
      world.add(FloatingText('${c.name} finished', at: Vector2(60, -110), color: const Color(0xFFFFFFFF), fontSize: 14, rise: 20, life: 1.0));
    }
    // Countdown beeps.
    if (!race.started) {
      final n = (-race.time).ceil();
      if (n != _lastCount) {
        _lastCount = n;
        sfx(Sfx.tick);
      }
    } else if (!wasStarted) {
      sfx(Sfx.engine, volume: 0.6);
    }
    if (race.over && !race.youFinished) {
      // Everyone else made it: you came last.
      sfx(Sfx.lose);
      _resultTimer = 0;
    }
    status.value = race.started ? 'Race ${race.race} · ${_ordinal(race.place)} · ${race.wpm.round()} wpm' : 'Race ${race.race} · get ready…';
  }

  static String _ordinal(int n) => switch (n) { 1 => '1st', 2 => '2nd', 3 => '3rd', _ => '${n}th' };
}

class TypingRaceView extends Component with HasGameReference<TypingRaceGame> {
  static const Color ink = Color(0xFFFFFFFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    final r = g.race;
    final view = g.camera.visibleWorldRect;

    // The track: four lanes and a chequered finish line.
    const laneH = 46.0;
    const top = -340.0;
    canvas.drawRect(Rect.fromLTRB(view.left, top - 8, view.right, top + laneH * 4 + 8), Paint()..color = const Color(0xFF37474F));
    final dash = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 2;
    for (var l = 1; l < 4; l++) {
      for (var x = view.left; x < view.right; x += 24) {
        canvas.drawLine(Offset(x, top + l * laneH), Offset(x + 12, top + l * laneH), dash);
      }
    }
    for (var i = 0; i < 8; i++) {
      for (var j = 0; j < 2; j++) {
        canvas.drawRect(Rect.fromLTWH(TypingRaceGame.trackRight + 8 + j * 10, top + i * laneH / 2, 10, laneH / 2),
            Paint()..color = (i + j).isEven ? const Color(0xFFFFFFFF) : const Color(0xFF212121));
      }
    }
    for (var i = 0; i < r.cars.length; i++) {
      final c = r.cars[i];
      final y = top + laneH * i + laneH / 2;
      final x = TypingRaceGame.trackLeft + (TypingRaceGame.trackRight - TypingRaceGame.trackLeft) * c.progress;
      _car(canvas, Offset(x, y), TypingRaceGame.carColors[i], i == 0);
      drawCenteredText(canvas, c.name, Offset(view.left + 26, y), size: 11, color: i == 0 ? const Color(0xFFFFE066) : ink.withValues(alpha: 0.7));
    }

    // The sentence: done in green, the next letter highlighted.
    final box = RRect.fromRectAndRadius(const Rect.fromLTRB(-195, -140, 195, 40), const Radius.circular(16));
    canvas.drawRRect(box, Paint()..color = const Color(0xFFFAFAFA));
    final next = r.nextChar;
    final wrong = g.wrongKey != null;
    const style = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.35);
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(text: r.text.substring(0, r.typed), style: style.copyWith(color: const Color(0xFF2E7D32))),
        if (next.isNotEmpty)
          TextSpan(
            text: next,
            style: style.copyWith(
              color: const Color(0xFF263238),
              background: Paint()..color = wrong ? const Color(0xFFFF8A80) : const Color(0xFFFFE082),
              decoration: TextDecoration.underline,
            ),
          ),
        if (r.typed + 1 < r.text.length) TextSpan(text: r.text.substring(r.typed + 1), style: style.copyWith(color: const Color(0xFF90A4AE))),
      ]),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 360);
    tp.paint(canvas, Offset(-180, -50 - tp.height / 2));

    // Speed and accuracy.
    drawCenteredText(canvas, '${r.wpm.round()} wpm   ·   ${(r.accuracy * 100).round()}% right', const Offset(0, 72), size: 16, color: ink.withValues(alpha: 0.85), weight: FontWeight.w700);

    TypingRaceGame.keyboard.render(canvas, base: const Color(0xFF455A64), fill: (k) {
      if (k == g.wrongKey) return const Color(0xFFC0392B);
      // Early races light up the next key to help.
      if (r.race <= 2 && k == next && r.started) return const Color(0xFF00897B);
      return null;
    });

    // Countdown and results.
    if (!r.started) {
      final n = (-r.time).ceil();
      drawBanner(canvas, n > 0 ? '$n' : 'GO!', const Offset(0, -50));
      if (r.race == 1) drawCenteredText(canvas, 'Type the sentence to drive your yellow car', const Offset(0, 10), size: 15, color: const Color(0xFF263238));
    } else if (r.started && r.time < 0.6) {
      drawBanner(canvas, 'GO!', const Offset(0, -50), color: const Color(0xFF66BB6A));
    }
    if (g._resultTimer != null) {
      final p = r.place;
      final text = switch (p) { 1 => '🏆 You win!', 2 => '🥈 2nd place!', 3 => '🥉 3rd place', _ => 'Last place…' };
      drawBanner(canvas, text, const Offset(0, -50), color: p <= 3 ? const Color(0xFFFFD447) : const Color(0xFFFF8A80));
      drawCenteredText(canvas, p <= 3 ? 'Next race: faster cars!' : 'Finish top 3 to keep racing', const Offset(0, 8), size: 15, color: const Color(0xFF263238));
    }
  }

  void _car(Canvas canvas, Offset at, Color color, bool you) {
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 44, height: 22), const Radius.circular(8));
    canvas.drawRRect(body.shift(const Offset(2, 3)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(body, Paint()..color = color);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(2, 0), width: 18, height: 16), const Radius.circular(4)), Paint()..color = const Color(0xAA263238));
    for (final dx in [-14.0, 14.0]) {
      for (final dy in [-12.0, 12.0]) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(dx, dy), width: 10, height: 5), const Radius.circular(2)), Paint()..color = const Color(0xFF111111));
      }
    }
    if (you) {
      canvas.drawRRect(body.inflate(3), Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }
}
