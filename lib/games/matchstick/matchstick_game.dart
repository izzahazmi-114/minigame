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
import 'match_logic.dart';

/// Matchstick Puzzle: move matches to fix the sum. Tap a match to pick it
/// up, then tap an empty spot to put it down.
class MatchstickGame extends FlameGame with TapCallbacks, MiniGame<World> {
  MatchstickGame();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double stick = 44;
  static const double digitW = stick + 16;
  static const double opW = 54;
  static const double eqW = 44;
  static const double gap = 12;
  static const double top = -110;

  static const Offset resetButton = Offset(-130, 250);
  static const Offset hintButton = Offset(0, 250);
  static const Offset skipButton = Offset(130, 250);

  final ValueNotifier<String> status = ValueNotifier('');

  int level = 0;
  late MatchEquation eq;
  late MatchEquation _start;
  int movesUsed = 0;
  StickPos? held;
  bool solved = false;
  int solvedCount = 0;
  bool _hinted = false;
  List<(StickPos, StickPos)>? hint;
  double hintTime = 0;
  double? _nextTimer;
  double puzzleTime = 0;
  double time = 0;

  /// The move just made, so it can glow for a moment.
  StickPos? lastPlaced;
  double lastPlacedAt = -9;

  @override
  String get scoreKey => 'matchstick';

  @override
  Color backgroundColor() => const Color(0xFF2B1D14);

  MatchPuzzle get puzzle => matchPuzzles[level];
  bool get movesLeft => movesUsed < puzzle.moves;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(MatchView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 0;
    solvedCount = 0;
    _load();
  }

  void _load() {
    _start = MatchEquation.parse(puzzle.start);
    eq = _start.copy();
    movesUsed = 0;
    held = null;
    solved = false;
    _hinted = false;
    hint = null;
    _nextTimer = null;
    puzzleTime = 0;
    lastPlaced = null;
    _status();
  }

  void _status() {
    final m = puzzle.moves;
    status.value = solved
        ? 'Correct! ${eq.text}'
        : (movesLeft
            ? 'Puzzle ${level + 1}/${matchPuzzles.length} · Move $m stick${m == 1 ? '' : 's'} to fix it · ${puzzle.moves - movesUsed} left'
            : 'Not true yet. Tap Reset and try again');
  }

  // ---- Layout ----

  /// Left edge of each slot, so the whole equation is centred.
  List<double> get slotLefts {
    double w(Slot s) => switch (s.kind) { SlotKind.digit => digitW, SlotKind.op => opW, SlotKind.equals => eqW };
    final total = eq.slots.fold(0.0, (a, s) => a + w(s)) + gap * (eq.slots.length - 1);
    var x = -total / 2;
    final out = <double>[];
    for (final s in eq.slots) {
      out.add(x);
      x += w(s) + gap;
    }
    return out;
  }

  /// The two ends of a stick at [p].
  (Offset, Offset) stickEnds(StickPos p) {
    final slot = eq.slots[p.$1];
    final left = slotLefts[p.$1];
    if (slot.kind == SlotKind.op) {
      final cx = left + opW / 2, cy = top + stick;
      const h = stick / 2 - 2;
      return p.$2 == 0 ? (Offset(cx - h, cy), Offset(cx + h, cy)) : (Offset(cx, cy - h), Offset(cx, cy + h));
    }
    final x = left + 8, y = top;
    const w = stick;
    return switch (p.$2) {
      0 => (Offset(x, y), Offset(x + w, y)),
      1 => (Offset(x + w, y), Offset(x + w, y + w)),
      2 => (Offset(x + w, y + w), Offset(x + w, y + 2 * w)),
      3 => (Offset(x, y + 2 * w), Offset(x + w, y + 2 * w)),
      4 => (Offset(x, y + w), Offset(x, y + 2 * w)),
      5 => (Offset(x, y), Offset(x, y + w)),
      _ => (Offset(x, y + w), Offset(x + w, y + w)),
    };
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / (ab.distanceSquared)).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  /// The stick place (filled or empty) nearest [p], if close enough.
  StickPos? placeAt(Offset p) {
    StickPos? best;
    var bestD = 16.0;
    for (var i = 0; i < eq.slots.length; i++) {
      for (var s = 0; s < eq.slots[i].segments; s++) {
        final (a, b) = stickEnds((i, s));
        final d = _distToSegment(p, a, b);
        if (d < bestD) {
          bestD = d;
          best = (i, s);
        }
      }
    }
    return best;
  }

  // ---- Input ----

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    bool hitButton(Offset c) => (p - c).dx.abs() < 58 && (p - c).dy.abs() < 24;
    if (hitButton(resetButton)) return reset();
    if (hitButton(hintButton)) return showHint();
    if (hitButton(skipButton)) return skip();
    final at = placeAt(p);
    if (at != null) tapPlace(at);
  }

  /// Taps a stick (to pick it up) or an empty spot (to put it down).
  void tapPlace(StickPos p) {
    if (solved || _nextTimer != null) return;
    final h = held;
    if (eq.hasStick(p)) {
      if (!movesLeft) {
        sfx(Sfx.error, volume: 0.4);
        return;
      }
      held = h == p ? null : p;
      sfx(Sfx.click, volume: 0.5);
      buzz();
      return;
    }
    if (h == null) return;
    eq
      ..remove(h)
      ..add(p);
    held = null;
    movesUsed++;
    lastPlaced = p;
    lastPlacedAt = time;
    sfx(Sfx.place);
    buzz();
    if (!movesLeft) _check();
    _status();
  }

  void _check() {
    if (eq.isTrue && eq.text != _start.text) {
      solved = true;
      solvedCount++;
      final pts = max<int>(20, 100 + max<int>(0, 60 - puzzleTime.floor()) - (_hinted ? 50 : 0)) * puzzle.moves;
      addScore(pts);
      sfx(Sfx.win);
      buzz(heavy: true);
      world.add(FloatingText('+$pts', at: Vector2(0, top - 50), color: const Color(0xFFFFC93C), fontSize: 30, rise: 50, life: 1.4));
      world.add(Burst(at: Vector2(0, top + stick), color: const Color(0xFFFFC93C), count: 30, speed: 200));
      _nextTimer = 0;
    } else {
      sfx(Sfx.error);
      shake(5);
    }
  }

  void reset() {
    if (solved) return;
    eq = _start.copy();
    movesUsed = 0;
    held = null;
    lastPlaced = null;
    sfx(Sfx.whoosh, volume: 0.5);
    _status();
  }

  void showHint() {
    if (solved) return;
    reset();
    hint = solutionPath(_start, puzzle.moves);
    _hinted = true;
    hintTime = time;
    sfx(Sfx.powerup, volume: 0.5);
  }

  void skip() {
    if (solved) return;
    sfx(Sfx.whoosh);
    _advance();
  }

  void _advance() {
    if (level >= matchPuzzles.length - 1) {
      endGame();
      return;
    }
    level++;
    _load();
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    if (!solved) puzzleTime += dt;
    final n = _nextTimer;
    if (n != null) {
      _nextTimer = n + dt;
      if (_nextTimer! > 1.6) _advance();
    }
  }
}

class MatchView extends Component with HasGameReference<MatchstickGame> {
  static const Color wood = Color(0xFFE8C07D);
  static const Color woodDark = Color(0xFFB98A45);
  static const Color head = Color(0xFFD7263D);

  @override
  void render(Canvas canvas) {
    final g = game;
    final eq = g.eq;

    // Table top.
    final table = const Rect.fromLTRB(-200, -240, 200, 160);
    canvas.drawRRect(RRect.fromRectAndRadius(table, const Radius.circular(22)), Paint()..color = const Color(0xFF3D2A1C));
    canvas.drawRRect(RRect.fromRectAndRadius(table.deflate(6), const Radius.circular(18)), Paint()
      ..color = const Color(0x22FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    drawCenteredText(canvas, 'Puzzle ${g.level + 1}', const Offset(0, -205), size: 22);
    final m = g.puzzle.moves;
    drawCenteredText(canvas, 'Move $m match${m == 1 ? '' : 'es'} to make it true', const Offset(0, -175), size: 15, color: const Color(0xFFFFE0A3));

    // Empty spots show only while holding a match.
    final holding = g.held != null;
    for (final p in eq.gaps) {
      if (!holding) continue;
      final (a, b) = g.stickEnds(p);
      canvas.drawLine(a, b, Paint()
        ..color = const Color(0x33FFFFFF)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round);
    }

    // The fixed equals sign.
    final lefts = g.slotLefts;
    for (var i = 0; i < eq.slots.length; i++) {
      if (eq.slots[i].kind != SlotKind.equals) continue;
      final cx = lefts[i] + MatchstickGame.eqW / 2, cy = MatchstickGame.top + MatchstickGame.stick;
      for (final dy in [-9.0, 9.0]) {
        _match(canvas, Offset(cx - 18, cy + dy), Offset(cx + 18, cy + dy), fixed: true);
      }
    }

    for (final p in eq.sticks) {
      final (a, b) = g.stickEnds(p);
      final isHeld = g.held == p;
      final fresh = g.lastPlaced == p && g.time - g.lastPlacedAt < 0.6;
      _match(canvas, a, b, lifted: isHeld, glow: fresh || g.solved);
    }

    // Hint: the first move, as an arrow from the stick to its new place.
    final h = g.hint;
    if (h != null && h.isNotEmpty && !g.solved && g.time - g.hintTime < 4) {
      final step = h[min(g.movesUsed, h.length - 1)];
      if (g.eq.hasStick(step.$1) && !g.eq.hasStick(step.$2)) {
        final (a1, b1) = g.stickEnds(step.$1);
        final (a2, b2) = g.stickEnds(step.$2);
        final pulse = 0.5 + 0.5 * sin(g.time * 8);
        final paint = Paint()
          ..color = Color.fromRGBO(120, 220, 255, 0.4 + 0.5 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawLine(a1, b1, paint..strokeWidth = 14);
        canvas.drawLine(a2, b2, paint..strokeWidth = 8);
      }
    }

    // What the sum says now.
    final ok = eq.isTrue;
    drawCenteredText(canvas, eq.valid ? eq.text : '…', const Offset(0, 95), size: 22, color: ok ? const Color(0xFF9CFF9C) : const Color(0x99FFFFFF));
    drawCenteredText(canvas, '${g.movesUsed}/${g.puzzle.moves} moved', const Offset(0, 128), size: 13, color: const Color(0x99FFFFFF), weight: FontWeight.w700);

    drawCenteredText(canvas, holding ? 'Now tap an empty spot' : 'Tap a match to pick it up', const Offset(0, 190), size: 15, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);

    _button(canvas, MatchstickGame.resetButton, 'Reset', const Color(0xFF6D4C41));
    _button(canvas, MatchstickGame.hintButton, 'Hint', const Color(0xFF2E7D9A));
    _button(canvas, MatchstickGame.skipButton, 'Skip', const Color(0xFF555555));

    if (g.solved) drawBanner(canvas, 'Correct!', const Offset(0, -10), fill: const Color(0xEE2B1D14));
  }

  void _match(Canvas canvas, Offset a, Offset b, {bool lifted = false, bool glow = false, bool fixed = false}) {
    final lift = lifted ? const Offset(0, -6) : Offset.zero;
    final dir = (b - a) / (b - a).distance;
    final a2 = a + dir * 3 + lift, b2 = b - dir * 3 + lift;
    canvas.drawLine(a2 + const Offset(2, 3), b2 + const Offset(2, 3), Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round);
    if (glow || lifted) {
      canvas.drawLine(a2, b2, Paint()
        ..color = lifted ? const Color(0x88FFFFFF) : const Color(0x66FFE082)
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round);
    }
    canvas.drawLine(a2, b2, Paint()
      ..color = fixed ? const Color(0xFFBFA27A) : wood
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(a2 + const Offset(-1, -1), b2 + const Offset(-1, -1), Paint()
      ..color = woodDark.withValues(alpha: 0.35)
      ..strokeWidth = 2);
    if (!fixed) canvas.drawCircle(b2, 5.5, Paint()..color = head);
  }

  void _button(Canvas canvas, Offset c, String label, Color color) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 112, height: 44), const Radius.circular(22));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
    canvas.drawRRect(r, Paint()..color = color);
    drawCenteredText(canvas, label, c, size: 16);
  }
}
