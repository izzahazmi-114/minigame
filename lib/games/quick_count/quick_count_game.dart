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
import 'quick_count_logic.dart';

/// Where a round is: a short "Ready…", the dots flashing, waiting for an
/// answer, or showing how the answer went.
enum CountPhase { ready, flash, answer, reveal }

/// Quick Count: dots flash for a moment; pick how many there were. A wrong
/// answer costs one of three lives and shows the dots again with the count.
class QuickCountGame extends FlameGame with TapCallbacks, MiniGame<World> {
  QuickCountGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double readyTime = 0.6;
  static const double rightTime = 0.3;
  static const double wrongTime = 1.0;

  /// The play area the dots are drawn in, below the top bar.
  static const Rect area = Rect.fromLTWH(-180, -215, QuickCount.areaWidth, QuickCount.areaHeight);

  static const Color red = Color(0xFFFF5252);
  static const Color blue = Color(0xFF448AFF);
  static const Color gold = Color(0xFFFFD54F);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late QuickCount count;
  CountPhase phase = CountPhase.ready;
  CountResult? lastResult;
  int? tapped;
  double _phaseTime = 0;
  double? _endTimer;

  @override
  String get scoreKey => 'quick_count';

  @override
  Color backgroundColor() => const Color(0xFF17140E);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(QuickCountView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    count = QuickCount(rng: rng);
    phase = CountPhase.ready;
    lastResult = null;
    tapped = null;
    _phaseTime = 0;
    _endTimer = null;
  }

  static Offset heartCenter(int i) => Offset(-168 + i * 28.0, -246);

  /// Answer button [i] of four, in a 2×2 grid below the play area.
  static Rect answerRect(int i) {
    const w = 176.0, h = 70.0, gap = 14.0;
    final col = i % 2, row = i ~/ 2;
    return Rect.fromLTWH(col == 0 ? -w - gap / 2 : gap / 2, 165 + row * (h + gap), w, h);
  }

  bool get dotsVisible => phase == CountPhase.flash || (phase == CountPhase.reveal && lastResult == CountResult.wrong);

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (var i = 0; i < 4; i++) {
      if (answerRect(i).inflate(4).contains(p)) {
        answer(i);
        return;
      }
    }
  }

  /// Answers with choice button [choiceIndex]. Only works once the dots
  /// have gone.
  void answer(int choiceIndex) {
    if (phase != CountPhase.answer || _endTimer != null || isGameOver.value) return;
    final points = count.points;
    final levelBefore = count.level;
    tapped = choiceIndex;
    lastResult = count.answer(count.question.choices[choiceIndex]);
    if (lastResult == CountResult.correct) {
      addScore(points);
      sfx(Sfx.ding, volume: 0.6);
      final at = answerRect(choiceIndex).topCenter;
      world.add(FloatingText('+$points', at: Vector2(at.dx, at.dy - 6), color: const Color(0xFF7CFFB2), fontSize: 20, rise: 16, life: 0.6));
      if (count.level > levelBefore) {
        sfx(Sfx.levelup);
        final news = count.level == 5 ? 'Two colours!' : 'Level ${count.level}!';
        world.add(FloatingText(news, at: Vector2(0, area.center.dy), color: const Color(0xFFFFE14D), fontSize: 30, rise: 40, life: 1.3));
        world.add(Burst(at: Vector2(0, area.center.dy), color: const Color(0xFFFFE14D), count: 22, speed: 180, size: 4));
      }
    } else {
      sfx(Sfx.error, volume: 0.6);
      shake(5);
      buzz();
      final lost = heartCenter(count.lives);
      world.add(FloatingText('−1', at: Vector2(lost.dx, lost.dy), color: const Color(0xFFFF6B6B), fontSize: 22, rise: 24, life: 0.8));
    }
    phase = CountPhase.reveal;
    _phaseTime = 0;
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
    status.value = 'Level ${count.level} · ${count.correct} right';
    _phaseTime += dt;
    switch (phase) {
      case CountPhase.ready:
        if (_phaseTime > readyTime) _go(CountPhase.flash);
      case CountPhase.flash:
        if (_phaseTime > QuickCount.flashTime(count.level)) _go(CountPhase.answer);
      case CountPhase.answer:
        break;
      case CountPhase.reveal:
        if (_phaseTime > (lastResult == CountResult.correct ? rightTime : wrongTime)) {
          tapped = null;
          if (count.over) {
            status.value = 'Out of lives! ${count.correct} right';
            _endTimer = 0;
            return;
          }
          count.next();
          lastResult = null;
          _go(CountPhase.ready);
        }
    }
  }

  void _go(CountPhase p) {
    phase = p;
    _phaseTime = 0;
    if (p == CountPhase.flash) sfx(Sfx.pop, volume: 0.4);
  }
}

class QuickCountView extends Component with HasGameReference<QuickCountGame> {
  static const Color ink = Color(0xFFF7F1E3);

  @override
  void render(Canvas canvas) {
    final g = game;
    final c = g.count;
    final q = c.question;
    const area = QuickCountGame.area;

    for (var i = 0; i < QuickCount.startLives; i++) {
      drawCenteredText(canvas, i < c.lives ? '♥' : '♡', QuickCountGame.heartCenter(i), size: 22, color: i < c.lives ? const Color(0xFFFF4D4D) : const Color(0x66FFFFFF));
    }
    for (var i = 0; i < QuickCount.maxLevel; i++) {
      canvas.drawCircle(Offset(172 - (QuickCount.maxLevel - 1 - i) * 18.0, -246), 6, Paint()..color = i < c.level ? QuickCountGame.gold : const Color(0x33FFFFFF));
    }

    final rr = RRect.fromRectAndRadius(area, const Radius.circular(24));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF241E14));
    final edge = switch (g.lastResult) {
      CountResult.correct when g.phase == CountPhase.reveal => const Color(0xFF2E9E5B),
      CountResult.wrong when g.phase == CountPhase.reveal => const Color(0xFFC0392B),
      _ => const Color(0xFF3A3122),
    };
    canvas.drawRRect(rr, Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);

    if (g.dotsVisible) {
      final dim = g.phase == CountPhase.reveal;
      for (final d in q.dots) {
        var colour = q.ask == null ? QuickCountGame.gold : (d.colour == DotColour.red ? QuickCountGame.red : QuickCountGame.blue);
        if (dim) colour = colour.withValues(alpha: q.ask == null || d.colour == q.ask ? 0.75 : 0.25);
        canvas.drawCircle(area.topLeft + Offset(d.x, d.y), q.radius, Paint()..color = colour);
      }
      if (dim) {
        drawCenteredText(canvas, '${q.answer}', area.center, size: 96, color: ink, weight: FontWeight.w900);
      }
    } else if (g.phase == CountPhase.ready) {
      drawCenteredText(canvas, 'Ready…', area.center, size: 34, color: const Color(0x99F7F1E3), weight: FontWeight.w700);
    } else if (g.phase == CountPhase.reveal) {
      drawCenteredText(canvas, '✓', area.center, size: 80, color: const Color(0xFF7CFFB2));
    } else {
      drawCenteredText(canvas, '?', area.center, size: 80, color: const Color(0x55F7F1E3), weight: FontWeight.w900);
    }

    // What to count.
    final ask = q.ask;
    final prompt = ask == null ? 'How many dots?' : 'How many ${ask == DotColour.red ? 'RED' : 'BLUE'}?';
    final promptColour = ask == null ? ink : (ask == DotColour.red ? QuickCountGame.red : QuickCountGame.blue);
    drawCenteredText(canvas, prompt, const Offset(0, 140), size: 22, color: promptColour, weight: FontWeight.w800);

    final live = g.phase == CountPhase.answer;
    for (var i = 0; i < 4; i++) {
      final r = QuickCountGame.answerRect(i);
      final b = RRect.fromRectAndRadius(r, const Radius.circular(18));
      final isRight = q.choices[i] == q.answer;
      final fill = g.phase != CountPhase.reveal
          ? const Color(0xFF3A3122)
          : isRight && (g.tapped == i || g.lastResult == CountResult.wrong)
              ? const Color(0xFF2E9E5B)
              : g.tapped == i
                  ? const Color(0xFFC0392B)
                  : const Color(0xFF3A3122);
      canvas.drawRRect(b.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(b, Paint()..color = fill);
      drawCenteredText(canvas, '${q.choices[i]}', r.center, size: 32, color: live || g.phase == CountPhase.reveal ? ink : const Color(0x66F7F1E3), weight: FontWeight.w800);
    }
  }
}
