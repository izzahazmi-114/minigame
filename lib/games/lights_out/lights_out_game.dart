import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'lights_logic.dart';

/// Lights Out: every tap flips a lamp and its neighbours. Turn them all off.
class LightsOutGame extends FlameGame with TapCallbacks, MiniGame<World> {
  LightsOutGame({Random? rng}) : rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double buttonY = 290;
  static const int maxHints = 3;
  static const double clearTime = 1.8;
  static const Color glowColor = Color(0xFFFFC94A);

  final Random rng;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 0;
  late LightsBoard board;
  int hintsLeft = maxHints;
  bool usedHint = false;
  int? hintCell;

  /// Stars earned on each finished level.
  final List<int> stars = [];

  /// How lit each lamp looks, easing toward on (1) or off (0).
  List<double> glow = [];

  /// Time since each lamp was flipped, for the ripple.
  List<double> flipAge = [];

  /// Time since the board went dark, or null.
  double? clearing;

  int get totalStars => stars.fold(0, (a, b) => a + b);

  @override
  String get scoreKey => 'lights_out';

  @override
  Color backgroundColor() => const Color(0xFF141A33);

  double get cell => min(78, 372 / board.size);

  Vector2 get origin => Vector2(-cell * board.size / 2, -50 - cell * board.size / 2);

  Rect button(bool hint) => Rect.fromCenter(center: Offset(hint ? -66 : 66, buttonY), width: 120, height: 50);

  bool get _canPlay => !isGameOver.value && !paused && clearing == null;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LightsView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    hintsLeft = maxHints;
    stars.clear();
    _startLevel(0);
  }

  void _startLevel(int i) {
    level = i;
    final (size, presses) = lightsLevels[i];
    board = LightsBoard.random(size, presses, rng);
    glow = [for (final l in board.lights) l ? 1.0 : 0.0];
    flipAge = List.filled(size * size, 9);
    usedHint = false;
    hintCell = null;
    clearing = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Level ${level + 1}/${lightsLevels.length} · Moves ${board.moves} · Goal ${board.par}';
  }

  (int, int)? cellAt(Vector2 p) {
    final local = (p - origin) / cell;
    final r = local.y.floor(), c = local.x.floor();
    if (r < 0 || c < 0 || r >= board.size || c >= board.size) return null;
    return (r, c);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!_canPlay) return;
    final p = camera.globalToLocal(event.canvasPosition);
    if (button(true).contains(p.toOffset())) {
      hint();
      return;
    }
    if (button(false).contains(p.toOffset())) {
      restartLevel();
      return;
    }
    final at = cellAt(p);
    if (at != null) press(at.$1, at.$2);
  }

  void press(int r, int c) {
    if (!_canPlay) return;
    board.press(r, c);
    final s = board.size;
    for (final (dr, dc) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final nr = r + dr, nc = c + dc;
      if (nr >= 0 && nc >= 0 && nr < s && nc < s) flipAge[nr * s + nc] = 0;
    }
    if (hintCell == r * s + c) hintCell = null;
    sfx(Sfx.click, volume: 0.6);
    buzz();
    _updateStatus();
    if (board.solved) _clearLevel();
  }

  void restartLevel() {
    if (!_canPlay || board.moves == 0) return;
    board.restart();
    for (var i = 0; i < flipAge.length; i++) {
      flipAge[i] = 0;
    }
    hintCell = null;
    sfx(Sfx.whoosh);
    _updateStatus();
  }

  void hint() {
    if (!_canPlay) return;
    if (hintsLeft <= 0) {
      sfx(Sfx.error);
      shake(4);
      return;
    }
    final h = board.hint();
    if (h == null) return;
    hintsLeft--;
    usedHint = true;
    hintCell = h;
    sfx(Sfx.powerup);
  }

  /// Stars for finishing in [moves] when [par] was possible.
  static int starsFor(int moves, int par, {bool usedHint = false}) {
    final s = moves <= par
        ? 3
        : moves <= par + max(2, par ~/ 2)
        ? 2
        : 1;
    return usedHint ? min(s, 2) : s;
  }

  void _clearLevel() {
    final s = starsFor(board.moves, board.par, usedHint: usedHint);
    stars.add(s);
    final points = board.size * 10 * s;
    addScore(points);
    sfx(s == 3 ? Sfx.star : Sfx.success);
    buzz(heavy: true);
    clearing = 0;
    final center = origin + Vector2(board.size * cell / 2, board.size * cell / 2);
    world.add(Burst(at: center, color: glowColor, count: 28, speed: 200, size: 5));
    world.add(FloatingText('${'★' * s}  +$points', at: center + Vector2(0, board.size * cell / 2 + 36), color: glowColor, fontSize: 24, rise: 30, life: 1.6));
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (var i = 0; i < glow.length; i++) {
      final target = board.lights[i] ? 1.0 : 0.0;
      glow[i] += (target - glow[i]) * min(1, dt * 14);
      flipAge[i] += dt;
    }
    if (isGameOver.value) return;
    final t = clearing;
    if (t == null) return;
    clearing = t + dt;
    if (clearing! < clearTime) return;
    if (level + 1 < lightsLevels.length) {
      _startLevel(level + 1);
    } else {
      addScore(hintsLeft * 25);
      endGame();
    }
  }
}

/// Draws the lamps and buttons.
class LightsView extends Component with HasGameReference<LightsOutGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.board;
    final cell = g.cell;
    final o = g.origin;
    final s = b.size;

    final panel = Rect.fromLTWH(o.x, o.y, cell * s, cell * s).inflate(14);
    canvas.drawRRect(RRect.fromRectAndRadius(panel, const Radius.circular(20)), Paint()..color = const Color(0xFF1E2647));

    for (var r = 0; r < s; r++) {
      for (var c = 0; c < s; c++) {
        final i = r * s + c;
        final glow = g.glow[i];
        // A little squash when a lamp flips.
        final age = g.flipAge[i];
        final pop = age < 0.25 ? 1 - sin(age / 0.25 * pi) * 0.08 : 1.0;
        final center = Offset(o.x + (c + 0.5) * cell, o.y + (r + 0.5) * cell);
        final rect = Rect.fromCenter(center: center, width: cell * 0.84 * pop, height: cell * 0.84 * pop);
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.2));
        if (glow > 0.02) {
          canvas.drawRRect(
            rr.inflate(cell * 0.08),
            Paint()
              ..color = LightsOutGame.glowColor.withValues(alpha: 0.35 * glow)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.18),
          );
        }
        final off = const Color(0xFF2C365E);
        final on = const Color(0xFFFFD86B);
        canvas.drawRRect(rr, Paint()..color = Color.lerp(off, on, glow)!);
        // Shine on lit lamps.
        if (glow > 0.02) {
          canvas.drawCircle(center.translate(-cell * 0.14, -cell * 0.14), cell * 0.1, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5 * glow));
        }
        if (g.hintCell == i) {
          final pulse = 0.5 + 0.5 * sin(_time * 6);
          canvas.drawRRect(
            rr.inflate(3),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = const Color(0xFF7CE0FF).withValues(alpha: 0.5 + 0.5 * pulse),
          );
        }
      }
    }

    // Stars won so far.
    final total = g.totalStars;
    _text(canvas, '★ $total', Offset(0, panel.top - 32), 22, LightsOutGame.glowColor);

    for (final hint in [true, false]) {
      final rect = g.button(hint);
      final enabled = hint ? g.hintsLeft > 0 : b.moves > 0;
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
      canvas.drawRRect(rr, Paint()..color = enabled ? const Color(0xFF2F3A6B) : const Color(0xFF1E2647));
      _text(canvas, hint ? 'Hint ${g.hintsLeft}' : 'Restart', rect.center, 18, enabled ? const Color(0xFFFFFFFF) : const Color(0xFF5B648C));
    }
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
