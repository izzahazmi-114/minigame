import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/mini_game.dart';
import '../potion_sort/potion_sort_game.dart' show TextButtonComponent;
import 'water_jugs_logic.dart';

/// Water Jugs: pour between jugs (and fill or empty them at the tap) until
/// one holds exactly the litres asked for. 20 levels; progress is kept.
class WaterJugsGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double clearTime = 1.6;
  static const double hintTime = 2.5;

  /// Litres to pixels for a jug's height.
  static const double litre = 17;
  static const double jugW = 84;
  static const double baseY = 150;

  static const Rect fillButton = Rect.fromLTWH(-165, 222, 150, 52);
  static const Rect emptyButton = Rect.fromLTWH(15, 222, 150, 52);

  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  late JugBoard board;
  late int fewest;
  int? selected;
  bool hintUsed = false;
  JugMove? hint;
  double _hintLeft = 0;
  double _clearLeft = 0;
  int lastStars = 0;

  /// A short-lived stream between two jugs: (from, to, time left).
  (int, int, double)? pourFx;

  @override
  String get scoreKey => 'water_jugs';

  @override
  Color backgroundColor() => const Color(0xFF15334A);

  JugLevel get spec => jugLevels[level - 1];

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(JugsView());
    world.add(TextButtonComponent('Undo', Vector2(-140, 320), undo)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Restart', Vector2(0, 320), restartLevel)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Hint', Vector2(140, 320), showHint)..size = Vector2(110, 46));
    await loadBest();
    await _continueSavedRun();
  }

  static const String _levelKey = 'water_jugs_progress_level';
  static const String _scoreKey = 'water_jugs_progress_score';

  Future<void> _continueSavedRun() async {
    var savedLevel = 1, savedScore = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      savedLevel = prefs.getInt(_levelKey) ?? 1;
      savedScore = prefs.getInt(_scoreKey) ?? 0;
    } catch (_) {
      // No saved progress available; start fresh.
    }
    level = savedLevel.clamp(1, jugLevels.length);
    score.value = max(0, savedScore);
    loadLevel();
  }

  Future<void> _saveProgress(int nextLevel, int runScore) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_levelKey, nextLevel);
      await prefs.setInt(_scoreKey, runScore);
    } catch (_) {
      // Saving is best effort.
    }
  }

  @override
  void resetGame() {
    // Play again from the results screen: a fresh run from level 1.
    level = 1;
    _saveProgress(1, 0);
    loadLevel();
  }

  void loadLevel() {
    board = JugBoard(spec);
    fewest = JugBoard.solve(spec, spec.start)!.length;
    selected = null;
    hintUsed = false;
    hint = null;
    _hintLeft = 0;
    _clearLeft = 0;
    pourFx = null;
    _status();
  }

  void _status() => status.value = 'Level $level · ${board.moves} moves';

  bool get busy => _clearLeft > 0 || isGameOver.value;

  // ---- Moves -------------------------------------------------------------------

  /// Taps jug [i]: picks it up, puts it down, or pours the picked jug into it.
  void tapJug(int i) {
    if (busy) return;
    final from = selected;
    if (from == null) {
      selected = i;
      sfx(Sfx.tap, volume: 0.5);
    } else if (from == i) {
      selected = null;
    } else if (_play(JugMove.pour(from, i))) {
      pourFx = (from, i, 0.4);
      selected = null;
    } else {
      // Nothing to pour: pick up the tapped jug instead.
      selected = i;
      sfx(Sfx.click, volume: 0.5);
    }
  }

  void fill() {
    final s = selected;
    if (busy || s == null || !spec.tap) return;
    if (_play(JugMove.fill(s))) selected = null;
  }

  void empty() {
    final s = selected;
    if (busy || s == null || !spec.tap) return;
    if (_play(JugMove.empty(s))) selected = null;
  }

  bool _play(JugMove m) {
    if (!board.play(m)) {
      sfx(Sfx.error, volume: 0.5);
      return false;
    }
    sfx(switch (m.kind) {
      JugMoveKind.pour => Sfx.pour,
      JugMoveKind.fill => Sfx.splash,
      JugMoveKind.empty => Sfx.drop,
    });
    hint = null;
    _status();
    if (board.solved) _levelDone();
    return true;
  }

  void undo() {
    if (busy || !board.canUndo) return;
    board.undo();
    selected = null;
    hint = null;
    sfx(Sfx.slide, volume: 0.5);
    _status();
  }

  void restartLevel() {
    if (busy) return;
    board.restart();
    selected = null;
    hint = null;
    _status();
  }

  void showHint() {
    if (busy) return;
    hint = board.hint();
    if (hint == null) return;
    hintUsed = true;
    _hintLeft = hintTime;
    selected = null;
    sfx(Sfx.ding);
  }

  void _levelDone() {
    lastStars = jugStars(board.moves, fewest, hintUsed: hintUsed);
    addScore(10 * level + 10 * lastStars);
    // Levels never end the run, so save the best as it grows.
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
    final next = level >= jugLevels.length ? 1 : level + 1;
    _saveProgress(next, score.value);
    sfx(Sfx.success);
    final stars = '${'★' * lastStars}${'☆' * (3 - lastStars)}';
    status.value = level >= jugLevels.length ? 'All ${jugLevels.length} done! $stars' : 'Level $level done! $stars';
    _clearLeft = clearTime;
    final i = board.water.indexOf(spec.target);
    world.add(Burst(at: Vector2(jugX(i), baseY - spec.target * litre), color: const Color(0xFF7FDBFF), count: 18, speed: 150));
  }

  @override
  void update(double dt) {
    super.update(dt);
    final fx = pourFx;
    if (fx != null) pourFx = fx.$3 - dt > 0 ? (fx.$1, fx.$2, fx.$3 - dt) : null;
    if (_hintLeft > 0) {
      _hintLeft -= dt;
      if (_hintLeft <= 0) hint = null;
    }
    if (_clearLeft > 0) {
      _clearLeft -= dt;
      if (_clearLeft <= 0) {
        level = level >= jugLevels.length ? 1 : level + 1;
        loadLevel();
      }
    }
  }

  // ---- Layout and taps -----------------------------------------------------------

  double jugX(int i) {
    final n = spec.capacities.length;
    final gap = n == 2 ? 140.0 : 120.0;
    return (i - (n - 1) / 2) * gap;
  }

  /// The jug's glass, lifted a little when it is picked up.
  Rect jugRect(int i) {
    final h = spec.capacities[i] * litre;
    final lift = selected == i ? 14.0 : 0.0;
    return Rect.fromLTWH(jugX(i) - jugW / 2, baseY - h - lift, jugW, h);
  }

  int? jugAt(Offset p) {
    for (var i = 0; i < spec.capacities.length; i++) {
      // Generous: the whole column above and the label below count.
      final r = jugRect(i);
      if (p.dx >= r.left - 10 && p.dx <= r.right + 10 && p.dy >= min(r.top, baseY - 120) - 20 && p.dy <= baseY + 40) return i;
    }
    return null;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if (spec.tap && fillButton.contains(p)) {
      fill();
      return;
    }
    if (spec.tap && emptyButton.contains(p)) {
      empty();
      return;
    }
    final hit = jugAt(p);
    if (hit != null) {
      tapJug(hit);
    } else {
      selected = null;
    }
  }
}

class JugsView extends Component with HasGameReference<WaterJugsGame> {
  static const Color water = Color(0xFF3FA9F5);
  static const Color glass = Color(0x33FFFFFF);
  static const Color gold = Color(0xFFFFD54F);
  static const Color ink = Color(0xFFFFFFFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    final spec = g.spec;
    final b = g.board;

    // The goal.
    drawCenteredText(canvas, 'Measure ${spec.target} litres', const Offset(0, -232), size: 30, color: gold);
    final hint = g.hint;
    drawCenteredText(
      canvas,
      hint != null ? _hintText(hint, spec) : (spec.tap ? 'in any jug · the tap has all the water you need' : 'in any jug · no tap: share what you have'),
      const Offset(0, -198),
      size: 15,
      color: hint != null ? gold : const Color(0xAAFFFFFF),
      weight: FontWeight.w700,
    );
    drawCenteredText(canvas, 'Fewest: ${g.fewest} moves', const Offset(0, -172), size: 14, color: const Color(0x77FFFFFF), weight: FontWeight.w600);

    // Table top.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-200, WaterJugsGame.baseY + 2, 400, 10), const Radius.circular(4)),
      Paint()..color = const Color(0xFF0C2233),
    );

    for (var i = 0; i < spec.capacities.length; i++) {
      final r = g.jugRect(i);
      final glassR = RRect.fromRectAndCorners(r, bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14), topLeft: const Radius.circular(4), topRight: const Radius.circular(4));
      canvas.drawRRect(glassR, Paint()..color = glass);
      // Litre marks.
      for (var l = 1; l < spec.capacities[i]; l++) {
        final y = r.bottom - l * WaterJugsGame.litre;
        canvas.drawLine(Offset(r.left, y), Offset(r.left + (l % 5 == 0 ? 18 : 10), y), Paint()
          ..color = const Color(0x44FFFFFF)
          ..strokeWidth = 1.5);
      }
      // Water.
      final w = b.water[i];
      if (w > 0) {
        final top = r.bottom - w * WaterJugsGame.litre;
        final done = w == spec.target && b.solved;
        canvas.save();
        canvas.clipRRect(glassR);
        canvas.drawRect(Rect.fromLTRB(r.left, top, r.right, r.bottom), Paint()..color = done ? const Color(0xFF4CD48A) : water);
        canvas.drawRect(Rect.fromLTRB(r.left, top, r.right, top + 4), Paint()..color = const Color(0x66FFFFFF));
        canvas.restore();
      }
      // Outline: gold when picked up or part of the hint.
      final hinted = hint != null && (hint.from == i || hint.to == i);
      canvas.drawRRect(glassR, Paint()
        ..color = g.selected == i || hinted ? gold : const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.selected == i || hinted ? 4 : 2);
      // How much is in it, and its size.
      drawCenteredText(canvas, '$w', Offset(r.center.dx, r.top - 18), size: 22, color: ink);
      drawCenteredText(canvas, '${spec.capacities[i]} L jug', Offset(r.center.dx, WaterJugsGame.baseY + 30), size: 15, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    }

    // Pouring stream.
    final fx = g.pourFx;
    if (fx != null) {
      final a = g.jugRect(fx.$1), c = g.jugRect(fx.$2);
      final from = Offset(a.center.dx, a.top), to = Offset(c.center.dx, c.top + 6);
      final mid = Offset((from.dx + to.dx) / 2, min(from.dy, to.dy) - 50);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy),
        Paint()
          ..color = water
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Fill and Empty, on levels with a tap.
    if (spec.tap) {
      final on = g.selected != null && !g.busy;
      _button(canvas, WaterJugsGame.fillButton, 'Fill', on, hint?.kind == JugMoveKind.fill);
      _button(canvas, WaterJugsGame.emptyButton, 'Empty', on, hint?.kind == JugMoveKind.empty);
    }
    if (g.selected == null && !g.busy && hint == null) {
      drawCenteredText(canvas, spec.tap ? 'Tap a jug, then a jug to pour into, or Fill / Empty' : 'Tap a jug, then the jug to pour into', const Offset(0, 290) - const Offset(0, 8), size: 13, color: const Color(0x88FFFFFF), weight: FontWeight.w600);
    }
  }

  void _button(Canvas canvas, Rect r, String label, bool on, bool hinted) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
    canvas.drawRRect(rr, Paint()..color = on ? const Color(0xFF2B7BB9) : const Color(0x332B7BB9));
    if (hinted) {
      canvas.drawRRect(rr, Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    drawCenteredText(canvas, label, r.center, size: 20, color: on ? ink : const Color(0x88FFFFFF));
  }

  static String _hintText(JugMove m, JugLevel spec) {
    String jug(int i) => 'the ${spec.capacities[i]} L jug';
    return switch (m.kind) {
      JugMoveKind.fill => 'Hint: fill ${jug(m.from)}',
      JugMoveKind.empty => 'Hint: empty ${jug(m.from)}',
      JugMoveKind.pour => 'Hint: pour ${jug(m.from)} into ${jug(m.to!)}',
    };
  }
}
