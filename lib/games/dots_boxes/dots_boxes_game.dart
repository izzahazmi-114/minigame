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
import 'dots_logic.dart';

/// Dots and Boxes against the computer on a 5 × 5 grid.
class DotsBoxesGame extends FlameGame with TapCallbacks, MiniGame<World> {
  DotsBoxesGame({Random? rng, this.playerStarts}) : ai = DotsAi(rng: rng), _rng = rng ?? Random();

  /// Who draws the first line: null picks at random each game.
  final bool? playerStarts;
  final Random _rng;

  static final Vector2 viewSize = Vector2(420, 760);
  static const double gap = 66;
  static const int boxesPerSide = 5;
  static final Vector2 origin = Vector2(-gap * boxesPerSide / 2, 20 - gap * boxesPerSide / 2);

  static const Color playerColor = Color(0xFF3FA9F5);
  static const Color computerColor = Color(0xFFFF6B6B);

  final DotsBoxes dots = DotsBoxes(size: boxesPerSide);
  final DotsAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Who drew each line: 1 player, -1 computer.
  late final List<int> lineBy = List.filled(dots.lineCount, 0);

  /// Seconds since each box was claimed, for the pop-in.
  final Map<int, double> claimed = {};
  int? lastLine;
  double _lastAge = 0;
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';

  @override
  String get scoreKey => 'dots_boxes';

  @override
  Color backgroundColor() => const Color(0xFFF6F1E4);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(DotsView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    dots.reset();
    lineBy.fillRange(0, lineBy.length, 0);
    claimed.clear();
    lastLine = null;
    _thinkTimer = 0;
    _endTimer = null;
    banner = '';
    dots.turn = (playerStarts ?? _rng.nextBool()) ? 1 : -1;
    _thinkTimer = -0.6; // A moment to read who starts.
    world.add(FloatingText(dots.turn == 1 ? 'You go first' : 'Computer goes first', at: Vector2(0, origin.y - 30), color: dots.turn == 1 ? const Color(0xFF1B6FB5) : computerColor, fontSize: 22, rise: 30, life: 1.6));
    _refresh();
  }

  void _refresh() {
    if (dots.isOver) return;
    status.value = dots.turn == 1 ? 'Your turn: draw a line' : 'Computer’s turn';
  }

  bool get playerCanMove => dots.turn == 1 && _endTimer == null && !isGameOver.value;

  /// The two end points of [line] in world space.
  (Vector2, Vector2) ends(int line) {
    if (dots.isHorizontal(line)) {
      final r = line ~/ boxesPerSide, c = line % boxesPerSide;
      final a = origin + Vector2(c * gap, r * gap);
      return (a, a + Vector2(gap, 0));
    }
    final v = line - dots.hCount;
    final r = v ~/ (boxesPerSide + 1), c = v % (boxesPerSide + 1);
    final a = origin + Vector2(c * gap, r * gap);
    return (a, a + Vector2(0, gap));
  }

  Vector2 boxCenter(int b) => origin + Vector2((b % boxesPerSide + 0.5) * gap, (b ~/ boxesPerSide + 0.5) * gap);

  @override
  void onTapUp(TapUpEvent event) {
    if (!playerCanMove || paused) return;
    final p = camera.globalToLocal(event.canvasPosition);
    int? best;
    var bestDist = gap * 0.42;
    for (final l in dots.freeLines) {
      final (a, b) = ends(l);
      final d = p.distanceTo((a + b) / 2);
      if (d < bestDist) {
        bestDist = d;
        best = l;
      }
    }
    if (best != null) _play(best);
  }

  void _play(int line) {
    final side = dots.turn;
    lineBy[line] = side;
    lastLine = line;
    _lastAge = 0;
    final closed = dots.play(line);
    sfx(closed.isNotEmpty ? Sfx.coin : Sfx.tick, volume: closed.isNotEmpty ? 0.8 : 0.5);
    for (final b in closed) {
      claimed[b] = 0;
      world.add(Burst(at: boxCenter(b), color: side == 1 ? playerColor : computerColor, count: 12, speed: 120));
    }
    if (side == 1) {
      buzz();
      if (closed.isNotEmpty) {
        final pts = 10 * closed.length;
        addScore(pts);
        world.add(FloatingText('+$pts', at: boxCenter(closed.first) - Vector2(0, 20), color: const Color(0xFF1B6FB5)));
        status.value = 'Box! Go again';
        return;
      }
    } else if (closed.isNotEmpty) {
      shake(3);
    }
    _refresh();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    _lastAge += dt;
    for (final k in claimed.keys.toList()) {
      claimed[k] = claimed[k]! + dt;
    }

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.8) endGame();
      return;
    }

    if (dots.isOver) {
      _finish();
      return;
    }

    if (dots.turn == -1) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.8) {
        _thinkTimer = 0;
        _play(ai.choose(dots));
      }
    }
  }

  void _finish() {
    final mine = dots.score(1), theirs = dots.score(-1);
    if (mine > theirs) {
      final bonus = 100 + 5 * (mine - theirs);
      addScore(bonus);
      sfx(Sfx.win);
      banner = 'You win $mine–$theirs';
      world.add(FloatingText('+$bonus', at: Vector2(0, 80), color: const Color(0xFFE0A100), fontSize: 32, rise: 60, life: 1.4));
    } else {
      banner = 'Computer wins $theirs–$mine';
      sfx(Sfx.lose);
    }
    status.value = banner;
    _endTimer = 0;
  }
}

class DotsView extends Component with HasGameReference<DotsBoxesGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    const gap = DotsBoxesGame.gap;
    const n = DotsBoxesGame.boxesPerSide;
    final o = DotsBoxesGame.origin;
    final rect = Rect.fromLTWH(o.x, o.y, gap * n, gap * n);

    // Paper.
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(26), const Radius.circular(18)), Paint()..color = const Color(0xFFFFFFFF));
    final rule = Paint()..color = const Color(0x1A3FA9F5);
    for (var y = rect.top - 20; y < rect.bottom + 26; y += 16) {
      canvas.drawLine(Offset(rect.left - 26, y), Offset(rect.right + 26, y), rule);
    }

    // Claimed boxes.
    for (var b = 0; b < n * n; b++) {
      final owner = g.dots.boxes[b];
      if (owner == 0) continue;
      final age = g.claimed[b] ?? 1;
      final s = Curves.easeOutBack.transform((age / 0.3).clamp(0.0, 1.0));
      final c = g.boxCenter(b).toOffset();
      final color = owner == 1 ? DotsBoxesGame.playerColor : DotsBoxesGame.computerColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: (gap - 12) * s, height: (gap - 12) * s), const Radius.circular(8)),
        Paint()..color = color.withValues(alpha: 0.28),
      );
      if (s > 0.5) drawCenteredText(canvas, owner == 1 ? 'You' : 'CPU', c, color: color, size: 14 * s);
    }

    // Lines.
    for (var l = 0; l < g.dots.lineCount; l++) {
      final (a, b) = g.ends(l);
      if (g.dots.lines[l]) {
        final color = g.lineBy[l] == 1 ? DotsBoxesGame.playerColor : DotsBoxesGame.computerColor;
        var width = 6.0;
        if (l == g.lastLine && g._lastAge < 1.0) width += (1 - g._lastAge / 1.0) * 6;
        canvas.drawLine(a.toOffset(), b.toOffset(), Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round);
      } else if (g.playerCanMove) {
        canvas.drawLine(a.toOffset(), b.toOffset(), Paint()
          ..color = const Color(0x14000000)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
      }
    }

    // Dots.
    for (var r = 0; r <= n; r++) {
      for (var c = 0; c <= n; c++) {
        canvas.drawCircle(Offset(o.x + c * gap, o.y + r * gap), 6.5, Paint()..color = const Color(0xFF2E2E3A));
      }
    }

    final mine = g.dots.score(1), theirs = g.dots.score(-1);
    drawCenteredText(canvas, 'Computer  $theirs', Offset(0, rect.top - 60), color: DotsBoxesGame.computerColor, size: 20);
    drawCenteredText(canvas, 'You  $mine', Offset(0, rect.bottom + 60), color: DotsBoxesGame.playerColor, size: 20);

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, Offset(0, rect.center.dy));
  }
}
