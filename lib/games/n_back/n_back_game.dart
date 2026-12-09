import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/mini_game.dart';
import 'n_back_logic.dart';

enum BackPhase { intro, ready, playing, roundEnd }

/// N-Back: one square lights at a time. Tap MATCH when it is the same square
/// as the one N steps back. Pass a round and N goes up; three lives.
class NBackGame extends FlameGame with TapCallbacks, MiniGame<World> {
  NBackGame({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double readyTime = 1.0;
  static const double stepTime = 2.5;
  static const double litTime = 0.6;
  static const double roundEndTime = 2.0;

  /// The grid, below the top bar, the status pill and the lives.
  static const Rect grid = Rect.fromLTWH(-150, -205, 300, 300);
  static const Rect matchButton = Rect.fromLTWH(-140, 125, 280, 90);

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late NBackRun run;
  BackPhase phase = BackPhase.intro;
  double _left = 0;

  /// Time spent in the current step.
  double stepClock = 0;

  /// The last thing to show feedback for, and how long it has left.
  BackResult? feedback;
  double feedbackLeft = 0;

  /// Whether the round that just ended was passed.
  bool lastPassed = false;

  @override
  String get scoreKey => 'n_back';

  @override
  Color backgroundColor() => const Color(0xFF10233A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(NBackView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    run = NBackRun(rng: _rng);
    _toIntro();
  }

  void _toIntro() {
    phase = BackPhase.intro;
    feedback = null;
    status.value = '${run.n}-back';
  }

  /// Starts the round from the intro card.
  void start() {
    if (phase != BackPhase.intro || isGameOver.value) return;
    run.newRound();
    phase = BackPhase.ready;
    _left = readyTime;
    sfx(Sfx.select);
    status.value = 'Get ready…';
  }

  void tapMatch() {
    if (phase != BackPhase.playing) return;
    final r = run.tapMatch();
    if (r == BackResult.ignored) return;
    _show(r);
    score.value = run.score;
  }

  void _show(BackResult r) {
    feedback = r;
    feedbackLeft = 0.6;
    switch (r) {
      case BackResult.hit:
        sfx(Sfx.ding, volume: 0.6);
        world.add(Burst(at: Vector2(grid.center.dx, grid.center.dy), color: const Color(0xFF66BB6A), count: 10, speed: 120));
      case BackResult.falseAlarm:
        sfx(Sfx.error, volume: 0.6);
        buzz();
      case BackResult.miss:
        sfx(Sfx.thud, volume: 0.5);
      case BackResult.ignored:
        break;
    }
  }

  void _nextStep() {
    final r = run.advance();
    if (r == BackResult.miss) _show(r);
    stepClock = 0;
    sfx(Sfx.pop, volume: 0.35);
    status.value = '${run.n}-back · ${run.step + 1}/${run.steps}';
  }

  void _endRound() {
    final before = run.n;
    lastPassed = run.finishRound();
    phase = BackPhase.roundEnd;
    _left = roundEndTime;
    if (lastPassed) {
      sfx(Sfx.levelup);
      status.value = 'Passed! ${run.n}-back next';
    } else {
      sfx(Sfx.lose, volume: 0.6);
      shake(6);
      status.value = run.over ? 'Out of lives' : 'Try $before-back again';
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (feedbackLeft > 0) {
      feedbackLeft -= dt;
      if (feedbackLeft <= 0) feedback = null;
    }
    if (isGameOver.value) return;
    switch (phase) {
      case BackPhase.intro:
        return;
      case BackPhase.ready:
        _left -= dt;
        if (_left <= 0) {
          phase = BackPhase.playing;
          _nextStep();
        }
      case BackPhase.playing:
        stepClock += dt;
        if (stepClock >= stepTime) {
          if (run.step >= run.steps - 1) {
            _endRound();
          } else {
            _nextStep();
          }
        }
      case BackPhase.roundEnd:
        _left -= dt;
        if (_left <= 0) {
          if (run.over) {
            endGame();
          } else {
            _toIntro();
          }
        }
    }
  }

  /// The lit square, while it shows.
  int? get litCell => phase == BackPhase.playing && stepClock < litTime && run.step >= 0 ? run.sequence[run.step] : null;

  Rect cellRect(int cell) {
    final s = grid.width / 3;
    return Rect.fromLTWH(grid.left + (cell % 3) * s, grid.top + (cell ~/ 3) * s, s, s);
  }

  /// Where life [i]'s heart is drawn: just above the grid, on the left.
  Offset heartCenter(int i) => Offset(grid.left + 12 + i * 28.0, grid.top - 22);

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if (phase == BackPhase.intro) {
      start();
    } else if (matchButton.inflate(10).contains(p)) {
      tapMatch();
    }
  }
}

class NBackView extends Component with HasGameReference<NBackGame> {
  static const Color lit = Color(0xFF4FC3F7);
  static const Color dark = Color(0xFF1C3A5C);
  static const Color good = Color(0xFF66BB6A);
  static const Color bad = Color(0xFFEF5350);
  static const Color missed = Color(0xFFFFA726);

  @override
  void render(Canvas canvas) {
    final g = game;
    final r = g.run;
    final grid = NBackGame.grid;

    for (var i = 0; i < NBackRun.startLives; i++) {
      drawCenteredText(canvas, i < r.lives ? '♥' : '♡', g.heartCenter(i), size: 22, color: i < r.lives ? bad : const Color(0x66FFFFFF));
    }
    drawCenteredText(canvas, '${r.n}-back', Offset(grid.right - 40, grid.top - 22), size: 20, color: const Color(0xFFB3E5FC));

    if (g.phase == BackPhase.intro) {
      _intro(canvas, r.n);
      return;
    }

    // The grid, with its frame flashing for feedback.
    final frame = switch (g.feedback) {
      BackResult.hit => good,
      BackResult.falseAlarm => bad,
      BackResult.miss => missed,
      _ => const Color(0x22000000),
    };
    canvas.drawRRect(RRect.fromRectAndRadius(grid.inflate(10), const Radius.circular(18)), Paint()..color = frame);
    canvas.drawRRect(RRect.fromRectAndRadius(grid.inflate(4), const Radius.circular(14)), Paint()..color = const Color(0xFF10233A));
    for (var c = 0; c < 9; c++) {
      final rect = g.cellRect(c).deflate(6);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), Paint()..color = g.litCell == c ? lit : dark);
    }

    final note = switch (g.feedback) {
      BackResult.hit => 'Match!',
      BackResult.falseAlarm => 'Not a match',
      BackResult.miss => 'Missed one!',
      _ => null,
    };
    if (note != null) drawCenteredText(canvas, note, Offset(0, grid.bottom + 22), size: 18, color: frame);

    if (g.phase == BackPhase.ready) {
      drawCenteredText(canvas, 'Get ready…', grid.center, size: 26, color: const Color(0xCCFFFFFF));
    }
    if (g.phase == BackPhase.roundEnd) {
      final box = RRect.fromRectAndRadius(Rect.fromCenter(center: grid.center, width: 280, height: 130), const Radius.circular(20));
      canvas.drawRRect(box, Paint()..color = const Color(0xEE0B1828));
      drawCenteredText(canvas, g.lastPassed ? 'Passed!' : (r.over ? 'Out of lives' : 'Too many mistakes'), grid.center - const Offset(0, 22), size: 26, color: g.lastPassed ? good : bad);
      drawCenteredText(canvas, '${r.hits} found · ${r.mistakes} mistakes', grid.center + const Offset(0, 22), size: 17, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    }

    // The MATCH button.
    final pressed = g.run.tapped && g.phase == BackPhase.playing;
    final b = RRect.fromRectAndRadius(NBackGame.matchButton, const Radius.circular(24));
    canvas.drawRRect(b.shift(const Offset(0, 6)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(pressed ? b.shift(const Offset(0, 4)) : b, Paint()..color = g.phase == BackPhase.playing ? const Color(0xFF26A69A) : const Color(0xFF2B4A63));
    drawCenteredText(canvas, 'MATCH', NBackGame.matchButton.center + (pressed ? const Offset(0, 4) : Offset.zero), size: 32, color: const Color(0xFFFFFFFF));

    if (g.phase == BackPhase.playing) {
      drawCenteredText(canvas, 'Found ${r.hits}/${NBackRun.matchesPerRound} · mistakes ${r.mistakes}/${NBackRun.allowedMistakes}', Offset(0, NBackGame.matchButton.bottom + 30), size: 16, color: const Color(0xAAFFFFFF), weight: FontWeight.w700);
    }
  }

  void _intro(Canvas canvas, int n) {
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(-180, -200, 360, 400), const Radius.circular(24));
    canvas.drawRRect(box, Paint()..color = const Color(0xFF1C3A5C));
    drawCenteredText(canvas, '$n-back', const Offset(0, -150), size: 46, color: const Color(0xFFB3E5FC));
    final how = n == 1 ? 'the same square as\nthe one just before' : 'the same square as\n$n steps back';
    _lines(canvas, ['Tap MATCH when it\'s', ...how.split('\n')], const Offset(0, -70));
    drawCenteredText(canvas, 'Find ${NBackRun.matchesPerRound} matches.', const Offset(0, 40), size: 18, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    drawCenteredText(canvas, 'Up to ${NBackRun.allowedMistakes} mistakes is a pass.', const Offset(0, 70), size: 18, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    final go = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 145), width: 220, height: 64), const Radius.circular(20));
    canvas.drawRRect(go, Paint()..color = const Color(0xFF26A69A));
    drawCenteredText(canvas, 'Tap to start', go.center, size: 24, color: const Color(0xFFFFFFFF));
  }

  void _lines(Canvas canvas, List<String> lines, Offset top) {
    for (var i = 0; i < lines.length; i++) {
      drawCenteredText(canvas, lines[i], top + Offset(0, i * 30.0), size: 22, color: const Color(0xFFFFFFFF), weight: FontWeight.w700);
    }
  }
}
