import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'make24_logic.dart';

/// Make 24: combine four numbers with + − × ÷ to make exactly 24. Solve as
/// many as you can in two minutes.
class Make24Game extends FlameGame with TapCallbacks, MiniGame<World> {
  Make24Game({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double roundTime = 120;
  static const double skipCost = 10;

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late Make24 puzzle;
  double timeLeft = roundTime;
  int solved = 0;
  int streak = 0;
  int? pickA;
  Op? pickOp;
  double? _wonTimer;
  double? _wrongTimer;
  double? _endTimer;
  double time = 0;

  @override
  String get scoreKey => 'make24';

  @override
  Color backgroundColor() => const Color(0xFF1F3B2D);

  static Offset cardPos(int i, int count) {
    if (count == 4) return Offset((i % 2 == 0 ? -1 : 1) * 78.0, -110 + (i ~/ 2) * 150.0);
    if (count == 3) return Offset((i - 1) * 124.0, -40);
    if (count == 2) return Offset((i == 0 ? -1 : 1) * 78.0, -40);
    return const Offset(0, -40);
  }

  static Offset opPos(int i) => Offset((i - 1.5) * 86, 170);
  static const List<String> buttons = ['Undo', 'Reset', 'Skip'];
  static Offset buttonPos(int i) => Offset((i - 1) * 124.0, 270);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(Make24View());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    timeLeft = roundTime;
    solved = 0;
    streak = 0;
    _endTimer = null;
    _deal();
  }

  void _deal() {
    puzzle = Make24(Make24.deal(_rng));
    pickA = null;
    pickOp = null;
    _wonTimer = null;
    _wrongTimer = null;
  }

  bool get canPlay => _wonTimer == null && _wrongTimer == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || !canPlay) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    final n = puzzle.cards.length;
    for (var i = 0; i < n; i++) {
      if ((p - cardPos(i, n)).distance < 62) {
        tapCard(i);
        return;
      }
    }
    for (var i = 0; i < Op.values.length; i++) {
      if ((p - opPos(i)).distance < 38) {
        tapOp(Op.values[i]);
        return;
      }
    }
    for (var i = 0; i < buttons.length; i++) {
      final b = buttonPos(i);
      if ((p.dx - b.dx).abs() < 56 && (p.dy - b.dy).abs() < 24) {
        switch (i) {
          case 0:
            if (puzzle.undo()) sfx(Sfx.slide);
          case 1:
            puzzle.reset();
            sfx(Sfx.flip);
          case 2:
            _skip();
        }
        pickA = null;
        pickOp = null;
        return;
      }
    }
  }

  /// Taps card [i]: the first number, or the second once an operation is
  /// picked.
  void tapCard(int i) {
    final a = pickA;
    if (a == null || pickOp == null) {
      pickA = a == i ? null : i;
      sfx(Sfx.tap);
      return;
    }
    if (a == i) {
      pickA = null;
      return;
    }
    if (!puzzle.combine(a, i, pickOp!)) {
      sfx(Sfx.error, volume: 0.5);
      return;
    }
    sfx(Sfx.merge, volume: 0.6);
    pickA = null;
    pickOp = null;
    if (puzzle.won) {
      _win();
    } else if (puzzle.stuck) {
      sfx(Sfx.error);
      shake(5);
      _wrongTimer = 0;
    }
  }

  void tapOp(Op op) {
    if (pickA == null) return;
    pickOp = op;
    sfx(Sfx.select, volume: 0.6);
  }

  void _win() {
    solved++;
    streak++;
    final pts = 50 + 10 * (streak - 1);
    addScore(pts);
    buzz();
    sfx(Sfx.success);
    world.add(FloatingText('24! +$pts', at: Vector2(0, -90), color: const Color(0xFFFFE08A), fontSize: 34, rise: 60, life: 1.0));
    world.add(Burst(at: Vector2(0, -40), color: const Color(0xFFFFE08A), count: 26, speed: 200, size: 4));
    _wonTimer = 0;
  }

  void _skip() {
    final answer = Make24.solve(puzzle.start);
    streak = 0;
    timeLeft = max(0, timeLeft - skipCost);
    sfx(Sfx.whoosh);
    if (answer != null) {
      world.add(FloatingText(answer.substring(1, answer.length - 1), at: Vector2(0, 90), color: const Color(0xFFFFFFFF), fontSize: 16, rise: 30, life: 2.2));
    }
    _deal();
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
    final won = _wonTimer;
    if (won != null) {
      _wonTimer = won + dt;
      if (_wonTimer! > 0.9) _deal();
    }
    final wrong = _wrongTimer;
    if (wrong != null) {
      _wrongTimer = wrong + dt;
      if (_wrongTimer! > 0.7) {
        _wrongTimer = null;
        puzzle.reset();
      }
    }
    final before = timeLeft.ceil();
    timeLeft = max(0, timeLeft - dt);
    if (timeLeft <= 10 && timeLeft.ceil() != before) sfx(Sfx.tick);
    status.value = 'Solved $solved · ${timeLeft.ceil()}s';
    if (timeLeft <= 0) {
      status.value = 'Time! Solved $solved';
      _endTimer = 0;
    }
  }
}

class Make24View extends Component with HasGameReference<Make24Game> {
  static const Color chalk = Color(0xFFF5F2E8);

  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    // Chalkboard with a wooden frame.
    final board = Rect.fromLTRB(view.left + 12, -230, view.right - 12, 330);
    canvas.drawRRect(RRect.fromRectAndRadius(board.inflate(8), const Radius.circular(10)), Paint()..color = const Color(0xFF8D6E63));
    canvas.drawRRect(RRect.fromRectAndRadius(board, const Radius.circular(6)), Paint()..color = const Color(0xFF2E5A44));

    drawCenteredText(canvas, 'Make 24', Offset(0, board.top + 26), size: 22, color: const Color(0xAAF5F2E8));
    // Timer bar.
    final frac = g.timeLeft / Make24Game.roundTime;
    final bar = Rect.fromLTWH(board.left + 30, board.top + 48, board.width - 60, 8);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(4)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(4)),
      Paint()..color = g.timeLeft < 15 ? const Color(0xFFFF6B6B) : const Color(0xFFFFE08A),
    );

    final n = g.puzzle.cards.length;
    for (var i = 0; i < n; i++) {
      final c = g.puzzle.cards[i];
      final at = Make24Game.cardPos(i, n);
      final picked = g.pickA == i;
      final wrong = g._wrongTimer != null;
      final won = g._wonTimer != null;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 108, height: 124), const Radius.circular(16));
      canvas.drawRRect(r.shift(const Offset(0, 5)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = won ? const Color(0xFFFFE08A) : (wrong ? const Color(0xFFFFB3B3) : (picked ? const Color(0xFFBDE7FF) : chalk)));
      if (picked) {
        canvas.drawRRect(r.inflate(4), Paint()
          ..color = const Color(0xFF42A5F5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
      }
      final text = c.value.toString();
      drawCenteredText(canvas, text, at, size: text.length > 4 ? 28 : 46, color: const Color(0xFF263238));
    }

    for (var i = 0; i < Op.values.length; i++) {
      final op = Op.values[i];
      final at = Make24Game.opPos(i);
      final active = g.pickOp == op;
      final usable = g.pickA != null;
      canvas.drawCircle(at.translate(0, 3), 34, Paint()..color = const Color(0x44000000));
      canvas.drawCircle(at, 34, Paint()..color = active ? const Color(0xFFFFE08A) : (usable ? const Color(0xFF4E8B6E) : const Color(0xFF3B6B55)));
      drawCenteredText(canvas, op.symbol, at.translate(0, -2), size: 34, color: active ? const Color(0xFF263238) : chalk.withValues(alpha: usable ? 1 : 0.5));
    }
    final hint = g.pickA == null ? 'Tap a number' : (g.pickOp == null ? 'Now pick + − × ÷' : 'Now tap another number');
    drawCenteredText(canvas, hint, const Offset(0, 112), size: 14, color: const Color(0xAAF5F2E8), weight: FontWeight.w600);

    for (var i = 0; i < Make24Game.buttons.length; i++) {
      final at = Make24Game.buttonPos(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 108, height: 44), const Radius.circular(22));
      canvas.drawRRect(r, Paint()
        ..color = const Color(0x88F5F2E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      drawCenteredText(canvas, i == 2 ? 'Skip −10s' : Make24Game.buttons[i], at, size: 15, color: chalk);
    }
  }
}
