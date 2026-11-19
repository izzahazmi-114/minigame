import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'fold_logic.dart';

enum FoldPhase { folding, punching, choosing, reveal }

/// Fold & Punch: watch a sheet get folded and punched, then pick what it
/// looks like opened out.
class FoldPunchGame extends FlameGame with TapCallbacks, MiniGame<World> {
  FoldPunchGame({Random? rng}) : maker = FoldPuzzles(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset demoCenter = Offset(0, -140);
  static const double demoSize = 190;
  static const double optionSize = 132;
  static const int maxLives = 3;

  static const double foldTime = 0.85;
  static const double pauseTime = 0.25;
  static const double punchTime = 0.7;

  final FoldPuzzles maker;
  final ValueNotifier<String> status = ValueNotifier('');

  late FoldPuzzle puzzle;
  FoldPhase phase = FoldPhase.folding;
  double phaseTime = 0;
  int round = 1;
  int lives = maxLives;
  int streak = 0;
  int correctCount = 0;
  int? picked;
  double? _endTimer;
  double time = 0;

  @override
  String get scoreKey => 'fold_punch';

  @override
  Color backgroundColor() => const Color(0xFF2F6B4F);

  static Offset optionCenter(int i) => Offset((i % 2 == 0 ? -1 : 1) * 76.0, 80 + (i ~/ 2) * 152.0);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(FoldView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    round = 1;
    lives = maxLives;
    streak = 0;
    correctCount = 0;
    _endTimer = null;
    _newPuzzle();
  }

  void _newPuzzle() {
    puzzle = maker.make(round);
    picked = null;
    _setPhase(FoldPhase.folding);
  }

  void _setPhase(FoldPhase p) {
    phase = p;
    phaseTime = 0;
    status.value = switch (p) {
      FoldPhase.folding => 'Round $round · watch the folds',
      FoldPhase.punching => 'Round $round · punch!',
      FoldPhase.choosing => 'Which one is it opened out?',
      FoldPhase.reveal => picked == puzzle.correct ? 'Correct!' : 'Not quite: watch it open',
    };
  }

  /// A paper rustle at the start of every fold (and unfold), and a punch.
  void _foldSounds(double before) {
    const step = foldTime + pauseTime;
    bool crossed(double t) => before < t && phaseTime >= t;
    switch (phase) {
      case FoldPhase.folding:
      case FoldPhase.reveal:
        for (var i = 0; i < puzzle.folds.length; i++) {
          if (crossed(i * step + 0.01)) sfx(Sfx.flip);
        }
      case FoldPhase.punching:
        if (crossed(punchTime * 0.55)) sfx(Sfx.punch);
      case FoldPhase.choosing:
        break;
    }
  }

  double get foldingDuration => puzzle.folds.length * (foldTime + pauseTime);
  double get unfoldDuration => puzzle.folds.length * (foldTime + pauseTime);

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value || _endTimer != null) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    switch (phase) {
      case FoldPhase.choosing:
        // Tapping the folded sheet replays the folds.
        if ((p - demoCenter).distance < demoSize * 0.6) {
          _setPhase(FoldPhase.folding);
          return;
        }
        for (var i = 0; i < 4; i++) {
          final c = optionCenter(i);
          if ((p.dx - c.dx).abs() < optionSize / 2 + 6 && (p.dy - c.dy).abs() < optionSize / 2 + 6) {
            choose(i);
            return;
          }
        }
      case FoldPhase.reveal:
        if (phaseTime > unfoldDuration * 0.6) _next();
      case FoldPhase.folding || FoldPhase.punching:
        // Let impatient players skip the animation once they've seen it.
        if (phaseTime > 0.4) _setPhase(phase == FoldPhase.folding ? FoldPhase.punching : FoldPhase.choosing);
    }
  }

  /// Picks answer [i], as tapping that sheet does.
  void choose(int i) {
    picked = i;
    final at = Vector2(optionCenter(i).dx, optionCenter(i).dy);
    if (i == puzzle.correct) {
      streak++;
      correctCount++;
      final pts = 50 + 25 * puzzle.folds.length + 10 * (streak - 1);
      addScore(pts);
      buzz();
      sfx(Sfx.success);
      world.add(Burst(at: at, color: const Color(0xFFFFE08A), count: 22, speed: 170));
      world.add(FloatingText('+$pts', at: at - Vector2(0, 40), color: const Color(0xFFFFE08A), fontSize: 26));
    } else {
      streak = 0;
      lives--;
      shake(8);
      buzz(heavy: true);
      sfx(Sfx.error);
    }
    _setPhase(FoldPhase.reveal);
  }

  void _next() {
    if (lives <= 0) {
      status.value = 'Out of lives · $correctCount right';
      _endTimer = 0;
      return;
    }
    round++;
    _newPuzzle();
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
    final before = phaseTime;
    phaseTime += dt;
    _foldSounds(before);
    switch (phase) {
      case FoldPhase.folding:
        if (phaseTime >= foldingDuration) _setPhase(FoldPhase.punching);
      case FoldPhase.punching:
        if (phaseTime >= punchTime) _setPhase(FoldPhase.choosing);
      case FoldPhase.reveal:
        if (phaseTime >= unfoldDuration + 1.6) _next();
      case FoldPhase.choosing:
        break;
    }
  }
}

class FoldView extends Component with HasGameReference<FoldPunchGame> {
  static const Color front = Color(0xFFFFFBF0);
  static const Color back = Color(0xFFD6E8F7);
  static const Color edge = Color(0xFF8A8270);
  static const Color mat = Color(0xFF2F6B4F);

  @override
  void render(Canvas canvas) {
    final g = game;
    _mat(canvas, g.camera.visibleWorldRect);
    _demo(canvas);
    _options(canvas);
    _hud(canvas);
  }

  void _mat(Canvas canvas, Rect view) {
    canvas.drawRect(view, Paint()..color = mat);
    final grid = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;
    for (var x = (view.left / 30).floor() * 30.0; x < view.right; x += 30) {
      canvas.drawLine(Offset(x, view.top), Offset(x, view.bottom), grid);
    }
    for (var y = (view.top / 30).floor() * 30.0; y < view.bottom; y += 30) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), grid);
    }
  }

  // ---- The demonstration sheet ----

  void _demo(Canvas canvas) {
    final g = game;
    final p = g.puzzle;
    const c = FoldPunchGame.demoCenter;
    const size = FoldPunchGame.demoSize;
    // Faint outline of the whole sheet for reference.
    canvas.drawRect(Rect.fromCenter(center: c, width: size, height: size), Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);

    switch (g.phase) {
      case FoldPhase.folding:
        final step = FoldPunchGame.foldTime + FoldPunchGame.pauseTime;
        final i = min((g.phaseTime / step).floor(), p.folds.length - 1);
        final t = Curves.easeInOut.transform(((g.phaseTime - i * step) / FoldPunchGame.foldTime).clamp(0.0, 1.0));
        _foldStep(canvas, p, i, t, const []);
      case FoldPhase.punching:
        _sheet(canvas, p.shapes.last, c, size, front);
        final t = (g.phaseTime / FoldPunchGame.punchTime).clamp(0.0, 1.0);
        if (t > 0.55) _holes(canvas, p.punches, c, size);
        _punchTool(canvas, p.punches, t);
      case FoldPhase.choosing:
        _sheet(canvas, p.shapes.last, c, size, front);
        _holes(canvas, p.punches, c, size);
        drawCenteredText(canvas, 'tap to watch again', c.translate(0, size / 2 + 18), size: 12, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
      case FoldPhase.reveal:
        // Undo the folds one at a time, last fold first.
        final step = FoldPunchGame.foldTime + FoldPunchGame.pauseTime;
        final k = min((g.phaseTime / step).floor(), p.folds.length - 1);
        final t = Curves.easeInOut.transform(((g.phaseTime - k * step) / FoldPunchGame.foldTime).clamp(0.0, 1.0));
        final i = p.folds.length - 1 - k;
        final holesBefore = FoldPuzzles.unfold(p.punches, p.folds.sublist(i + 1));
        if (g.phaseTime >= p.folds.length * step) {
          _sheet(canvas, p.shapes.first, c, size, front);
          _holes(canvas, p.answer, c, size);
        } else {
          _foldStep(canvas, p, i, 1 - t, holesBefore);
        }
    }
  }

  /// Fold [i] of [p] at progress [t] (0 flat, 1 folded over), with
  /// [holes] already in the paper that stays put.
  void _foldStep(Canvas canvas, FoldPuzzle p, int i, double t, List<Offset> holes) {
    const c = FoldPunchGame.demoCenter;
    const size = FoldPunchGame.demoSize;
    final fold = p.folds[i];
    final kept = p.shapes[i + 1];
    final moving = FoldPuzzles.clipKeep(p.shapes[i], FoldLine(fold.a, fold.b, -fold.movingSign));
    _sheet(canvas, kept, c, size, front);
    _holes(canvas, holes, c, size);
    // The flap: each point slides toward its mirror image. Past halfway we
    // see its back.
    final flap = [for (final q in moving) Offset.lerp(q, fold.reflect(q), t)!];
    final flapHoles = [for (final h in holes) Offset.lerp(fold.reflect(h), h, t)!];
    canvas.save();
    _sheet(canvas, flap, c, size, t < 0.5 ? front : back, shadow: t > 0.05 && t < 0.95);
    _holes(canvas, flapHoles, c, size);
    canvas.restore();
    // Dashed fold line while folding.
    final a = _toPx(fold.a - (fold.b - fold.a) * 2, c, size), b = _toPx(fold.b + (fold.b - fold.a) * 2, c, size);
    canvas.save();
    canvas.clipRect(Rect.fromCenter(center: c, width: size, height: size));
    final len = (b - a).distance;
    for (var d = 0.0; d < len; d += 12) {
      canvas.drawLine(Offset.lerp(a, b, d / len)!, Offset.lerp(a, b, min(1.0, (d + 6) / len))!, Paint()
        ..color = const Color(0x88E5404F)
        ..strokeWidth = 2);
    }
    canvas.restore();
  }

  void _punchTool(Canvas canvas, List<Offset> punches, double t) {
    const c = FoldPunchGame.demoCenter;
    const size = FoldPunchGame.demoSize;
    final down = t < 0.55 ? Curves.easeIn.transform(t / 0.55) : 1 - Curves.easeOut.transform((t - 0.55) / 0.45);
    for (final p in punches) {
      final at = _toPx(p, c, size);
      final top = at.translate(0, -70 + 60 * down);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: top.translate(0, -18), width: 34, height: 26), const Radius.circular(6)), Paint()..color = const Color(0xFF546E7A));
      canvas.drawRect(Rect.fromCenter(center: top.translate(0, 2), width: 8, height: 16), Paint()..color = const Color(0xFFB0BEC5));
    }
  }

  // ---- Choices ----

  void _options(Canvas canvas) {
    final g = game;
    if (g.phase != FoldPhase.choosing && g.phase != FoldPhase.reveal) return;
    final p = g.puzzle;
    for (var i = 0; i < 4; i++) {
      final c = FoldPunchGame.optionCenter(i);
      final appear = g.phase == FoldPhase.choosing ? Curves.easeOutBack.transform(((g.phaseTime - i * 0.06) / 0.3).clamp(0.0, 1.0)) : 1.0;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(appear);
      _sheet(canvas, FoldPuzzles.square, Offset.zero, FoldPunchGame.optionSize, front);
      _holes(canvas, p.options[i], Offset.zero, FoldPunchGame.optionSize);
      drawCenteredText(canvas, 'ABCD'[i], const Offset(-FoldPunchGame.optionSize / 2 + 12, -FoldPunchGame.optionSize / 2 + 12), size: 13, color: edge);
      if (g.phase == FoldPhase.reveal && (i == p.correct || i == g.picked)) {
        final good = i == p.correct;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: FoldPunchGame.optionSize + 12, height: FoldPunchGame.optionSize + 12), const Radius.circular(8)),
          Paint()
            ..color = good ? const Color(0xFF7CFC9A) : const Color(0xFFFF6B6B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
        _mark(canvas, Offset(FoldPunchGame.optionSize / 2 - 8, -FoldPunchGame.optionSize / 2 + 8), good);
      }
      canvas.restore();
    }
  }

  void _mark(Canvas canvas, Offset at, bool good) {
    canvas.drawCircle(at, 15, Paint()..color = good ? const Color(0xFF2E9E4F) : const Color(0xFFE5404F));
    final p = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    if (good) {
      canvas.drawLine(at.translate(-6, 0), at.translate(-1, 5), p);
      canvas.drawLine(at.translate(-1, 5), at.translate(7, -5), p);
    } else {
      canvas.drawLine(at.translate(-5, -5), at.translate(5, 5), p);
      canvas.drawLine(at.translate(5, -5), at.translate(-5, 5), p);
    }
  }

  void _hud(Canvas canvas) {
    final g = game;
    for (var i = 0; i < FoldPunchGame.maxLives; i++) {
      _heart(canvas, Offset(-170 + i * 26.0, -258), i < g.lives);
    }
    drawCenteredText(canvas, 'Round ${g.round}', const Offset(150, -258), size: 16);
    if (g.streak >= 2) drawCenteredText(canvas, 'Streak ×${g.streak}', const Offset(150, -236), size: 12, color: const Color(0xFFFFE08A));
  }

  void _heart(Canvas canvas, Offset c, bool full) {
    const s = 9.0;
    final path = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(c.dx - s * 1.6, c.dy - s * 0.1, c.dx - s * 0.8, c.dy - s * 1.3, c.dx, c.dy - s * 0.45)
      ..cubicTo(c.dx + s * 0.8, c.dy - s * 1.3, c.dx + s * 1.6, c.dy - s * 0.1, c.dx, c.dy + s)
      ..close();
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFFFF6B6B)
      ..style = full ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  // ---- Paper helpers ----

  static Offset _toPx(Offset unit, Offset center, double size) => center + (unit - const Offset(0.5, 0.5)) * size;

  void _sheet(Canvas canvas, List<Offset> shape, Offset center, double size, Color colour, {bool shadow = true}) {
    if (shape.length < 3) return;
    final path = Path()..moveTo(_toPx(shape.first, center, size).dx, _toPx(shape.first, center, size).dy);
    for (final q in shape.skip(1)) {
      final px = _toPx(q, center, size);
      path.lineTo(px.dx, px.dy);
    }
    path.close();
    if (shadow) canvas.drawPath(path.shift(const Offset(3, 5)), Paint()..color = const Color(0x44000000));
    canvas.drawPath(path, Paint()..color = colour);
    // Faint quarter lines help with judging positions.
    canvas.save();
    canvas.clipPath(path);
    final guide = Paint()
      ..color = const Color(0x18000000)
      ..strokeWidth = 1;
    for (var k = 1; k < 4; k++) {
      final f = k / 4;
      canvas.drawLine(_toPx(Offset(f, 0), center, size), _toPx(Offset(f, 1), center, size), guide);
      canvas.drawLine(_toPx(Offset(0, f), center, size), _toPx(Offset(1, f), center, size), guide);
    }
    canvas.restore();
    canvas.drawPath(path, Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  void _holes(Canvas canvas, List<Offset> holes, Offset center, double size) {
    final r = size * 0.042;
    for (final h in holes) {
      final p = _toPx(h, center, size);
      canvas.drawCircle(p, r, Paint()..color = mat);
      canvas.drawCircle(p, r, Paint()
        ..color = const Color(0x55000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2);
    }
  }
}
