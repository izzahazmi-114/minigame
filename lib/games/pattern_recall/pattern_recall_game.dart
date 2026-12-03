import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import 'recall_logic.dart';

enum RecallPhase { choosing, ready, flash, answer, feedback }

/// Pattern Recall: something flashes for a moment, then you answer. Count
/// mode: type how many boxes there were. Pattern mode: tap the squares that
/// lit up, in any order. Three lives; the flash gets shorter each round.
class PatternRecallGame extends FlameGame with TapCallbacks, MiniGame<World> {
  PatternRecallGame({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double readyTime = 0.8;
  static const double feedbackTime = 1.2;
  /// The flash area. It sits below the screen's top bar and status pill so
  /// nothing covers its top row.
  static const Rect area = Rect.fromLTWH(-160, -235, 320, 320);

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  RecallMode? mode;
  RecallRun? run;
  RecallPhase phase = RecallPhase.choosing;
  double _left = 0;

  /// The number typed so far in Count mode.
  String typed = '';

  /// Side of the area for the round on screen. Kept apart from the run,
  /// whose side moves on as soon as a round is won.
  int shownSide = 3;

  /// True when the last answer was right (green) rather than wrong (red).
  bool lastRight = false;

  @override
  String get scoreKey => mode == RecallMode.count ? 'pattern_recall_count' : 'pattern_recall_pattern';

  @override
  Color backgroundColor() => const Color(0xFF1F2A5C);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(RecallView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() => backToModes();

  /// Ends the current run (without saving) and shows the mode choice.
  void backToModes() {
    // Leaving during the last "It was …" moment must not lose a record.
    final r = run;
    if (r != null && r.over && !isGameOver.value && r.score > best.value) {
      best.value = r.score;
      HighScores.save(scoreKey, r.score);
    }
    mode = null;
    run = null;
    phase = RecallPhase.choosing;
    typed = '';
    score.value = 0;
    status.value = 'Choose a mode';
  }

  void chooseMode(RecallMode m) {
    if (phase != RecallPhase.choosing) return;
    mode = m;
    run = RecallRun(m, rng: _rng);
    score.value = 0;
    loadBest();
    sfx(Sfx.select);
    _startRound();
  }

  void _startRound() {
    final r = run!;
    r.newRound();
    shownSide = r.side;
    typed = '';
    phase = RecallPhase.ready;
    _left = readyTime;
    status.value = 'Ready…';
  }

  void _toFeedback({required bool right}) {
    lastRight = right;
    phase = RecallPhase.feedback;
    _left = feedbackTime;
    score.value = run!.score;
    if (right) {
      sfx(Sfx.success);
      world.add(Burst(at: Vector2(area.center.dx, area.center.dy), color: const Color(0xFF66BB6A), count: 14, speed: 150));
      status.value = 'Right!';
    } else {
      sfx(Sfx.error);
      buzz();
      final r = run!;
      status.value = r.mode == RecallMode.count ? 'It was ${r.shown.length}' : 'Not that one';
    }
  }

  // ---- Answers ----------------------------------------------------------------

  void tapCell(int cell) {
    final r = run;
    if (r == null || phase != RecallPhase.answer || r.mode != RecallMode.pattern) return;
    switch (r.tap(cell)) {
      case TapResult.ignored:
        return;
      case TapResult.right:
        sfx(Sfx.tap);
      case TapResult.done:
        _toFeedback(right: true);
      case TapResult.wrong:
        _toFeedback(right: false);
    }
  }

  void pressDigit(int d) {
    if (phase != RecallPhase.answer || run?.mode != RecallMode.count || typed.length >= 2) return;
    typed = typed == '0' ? '$d' : '$typed$d';
    sfx(Sfx.click, volume: 0.5);
  }

  void pressDelete() {
    if (phase != RecallPhase.answer || typed.isEmpty) return;
    typed = typed.substring(0, typed.length - 1);
  }

  void pressOk() {
    final r = run;
    if (r == null || phase != RecallPhase.answer || r.mode != RecallMode.count || typed.isEmpty) return;
    final result = r.answer(int.parse(typed));
    typed = '';
    if (result == AnswerResult.ignored) return;
    _toFeedback(right: result == AnswerResult.right);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final r = run;
    if (r == null || phase == RecallPhase.answer || phase == RecallPhase.choosing) return;
    _left -= dt;
    if (_left > 0) return;
    switch (phase) {
      case RecallPhase.ready:
        phase = RecallPhase.flash;
        _left = flashSeconds(r.round);
        status.value = 'Remember!';
      case RecallPhase.flash:
        phase = RecallPhase.answer;
        status.value = r.mode == RecallMode.count ? 'How many?' : 'Tap the squares';
      case RecallPhase.feedback:
        if (r.over) {
          phase = RecallPhase.answer; // nothing more to do until Play again
          endGame();
        } else {
          _startRound();
        }
      case RecallPhase.answer:
      case RecallPhase.choosing:
        break;
    }
  }

  // ---- Layout and taps ----------------------------------------------------------

  Rect modeButton(RecallMode m) =>
      Rect.fromCenter(center: Offset(0, m == RecallMode.count ? -70 : 60), width: 260, height: 90);

  /// Under the flash area on the left, clear of the screen's own buttons.
  static const Rect modeSwitch = Rect.fromLTWH(-200, 92, 80, 36);

  /// Where life [i]'s heart is drawn: just above the flash area, on the left.
  Offset heartCenter(int i) => Offset(area.left + 12 + i * 28.0, area.top - 20);

  /// Number pad keys: 1–9, then delete, 0, OK.
  static const List<String> padKeys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0', 'OK'];

  Rect padKey(int i) {
    const w = 100.0, h = 48.0, gap = 10.0;
    final col = i % 3, row = i ~/ 3;
    return Rect.fromLTWH(-w * 1.5 - gap + col * (w + gap), 135 + row * (h + gap), w, h);
  }

  Rect cellRect(int cell) {
    final s = area.width / shownSide;
    return Rect.fromLTWH(area.left + (cell % shownSide) * s, area.top + (cell ~/ shownSide) * s, s, s);
  }

  @override
  void onTapUp(TapUpEvent event) {
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if (phase == RecallPhase.choosing) {
      for (final m in RecallMode.values) {
        if (modeButton(m).contains(p)) chooseMode(m);
      }
      return;
    }
    if (modeSwitch.contains(p) && !isGameOver.value) {
      backToModes();
      return;
    }
    if (mode == RecallMode.count) {
      for (var i = 0; i < padKeys.length; i++) {
        if (!padKey(i).contains(p)) continue;
        final k = padKeys[i];
        if (k == '⌫') {
          pressDelete();
        } else if (k == 'OK') {
          pressOk();
        } else {
          pressDigit(int.parse(k));
        }
      }
    } else if (area.contains(p)) {
      final s = area.width / shownSide;
      final col = ((p.dx - area.left) / s).floor(), row = ((p.dy - area.top) / s).floor();
      tapCell(row * shownSide + col);
    }
  }
}

/// Draws the mode choice, the flash area, the number pad and the lives.
class RecallView extends Component with HasGameReference<PatternRecallGame> {
  static const Color lit = Color(0xFF4DD0E1);
  static const Color dark = Color(0xFF2E3B7A);
  static const Color right = Color(0xFF66BB6A);
  static const Color wrong = Color(0xFFEF5350);

  @override
  void render(Canvas canvas) {
    final g = game;
    if (g.phase == RecallPhase.choosing) {
      _label(canvas, 'Pattern Recall', const Offset(0, -220), 34);
      _button(canvas, g.modeButton(RecallMode.count), 'Count', 'How many boxes flashed?');
      _button(canvas, g.modeButton(RecallMode.pattern), 'Pattern', 'Tap the squares that lit up');
      return;
    }
    final r = g.run;
    if (r == null) return;

    // Lives and the mode switch.
    for (var i = 0; i < RecallRun.startLives; i++) {
      _label(canvas, i < r.lives ? '♥' : '♡', g.heartCenter(i), 22,
          color: i < r.lives ? wrong : const Color(0x66FFFFFF));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(PatternRecallGame.modeSwitch, const Radius.circular(20)),
        Paint()..color = const Color(0x33FFFFFF));
    _label(canvas, 'Mode', PatternRecallGame.modeSwitch.center, 16);

    final showAnswer = g.phase == RecallPhase.flash || (g.phase == RecallPhase.feedback && !g.lastRight);
    final area = PatternRecallGame.area;
    canvas.drawRRect(RRect.fromRectAndRadius(area.inflate(8), const Radius.circular(16)),
        Paint()..color = const Color(0x22000000));

    if (r.mode == RecallMode.pattern) {
      for (var c = 0; c < g.shownSide * g.shownSide; c++) {
        final rect = g.cellRect(c).deflate(5);
        var color = dark;
        if (showAnswer && r.shown.contains(c)) color = lit;
        if (r.tapped.contains(c)) color = right;
        if (g.phase == RecallPhase.feedback && g.lastRight && r.shown.contains(c)) color = right;
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)), Paint()..color = color);
      }
    } else {
      if (showAnswer) {
        for (final c in r.shown) {
          final rect = g.cellRect(c).deflate(8);
          canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)),
              Paint()..color = g.phase == RecallPhase.feedback ? wrong : lit);
        }
      } else if (g.phase == RecallPhase.ready) {
        _label(canvas, 'Get ready…', area.center, 24, color: const Color(0x99FFFFFF));
      } else if (g.phase == RecallPhase.feedback && g.lastRight) {
        _label(canvas, '✓', area.center, 90, color: right);
      } else {
        _label(canvas, '?', area.center, 90, color: const Color(0x55FFFFFF));
      }
      // Typed number and the pad.
      _label(canvas, g.typed.isEmpty ? '–' : g.typed, Offset(0, area.bottom + 25), 30);
      for (var i = 0; i < PatternRecallGame.padKeys.length; i++) {
        final rect = g.padKey(i);
        final key = PatternRecallGame.padKeys[i];
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)),
            Paint()..color = key == 'OK' ? const Color(0xFF26A69A) : const Color(0x33FFFFFF));
        _label(canvas, key, rect.center, 24);
      }
    }

    if (r.mode == RecallMode.pattern) {
      _label(canvas, 'Round ${r.round}', Offset(0, area.bottom + 50), 20, color: const Color(0xAAFFFFFF));
    }
  }

  void _button(Canvas canvas, Rect rect, String title, String hint) {
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(22)), Paint()..color = const Color(0xFF26C6DA));
    _label(canvas, title, rect.center - const Offset(0, 14), 28, color: const Color(0xFF102040));
    _label(canvas, hint, rect.center + const Offset(0, 20), 14, color: const Color(0xCC102040));
  }

  void _label(Canvas canvas, String text, Offset center, double size, {Color color = const Color(0xFFFFFFFF)}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
