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
import 'shape_turn_logic.dart';

/// Shape Turn: is the shape the original turned, or its mirror image?
/// SAME or MIRROR up to level 4, then pick the match out of three. A wrong
/// tap or a card left too long costs one of three lives, and the shape
/// turns back so you can see why.
class ShapeTurnGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ShapeTurnGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);

  /// Seconds a wrong answer shows, and how long the shape takes to turn.
  static const double wrongTime = 1.0;
  static const double spinTime = 0.6;

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late ShapeTurn turn;

  /// Seconds left to answer the card on screen.
  double cardLeft = ShapeTurn.cardTime(1);

  /// Set while the last answer shows green (right) or red (wrong).
  TurnResult? flash;
  int? tapped;
  double _flashTimer = 0;
  double? _endTimer;

  @override
  String get scoreKey => 'shape_turn';

  @override
  Color backgroundColor() => const Color(0xFF15131F);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ShapeTurnView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    turn = ShapeTurn(rng: rng);
    cardLeft = ShapeTurn.cardTime(1);
    flash = null;
    tapped = null;
    _flashTimer = 0;
    _endTimer = null;
  }

  static Offset heartCenter(int i) => Offset(-168 + i * 28.0, -246);

  /// Where the original is drawn.
  Rect get originalRect => turn.choiceCount == 2 ? const Rect.fromLTWH(-190, -160, 180, 180) : const Rect.fromLTWH(-90, -165, 180, 170);

  /// The shape being judged, in SAME/MIRROR mode.
  static const Rect shownRect = Rect.fromLTWH(10, -160, 180, 180);

  /// Choice [i] of [count]: the SAME and MIRROR buttons, or three shape boxes.
  Rect choiceRect(int i, int count) =>
      count == 2 ? Rect.fromLTWH(i == 0 ? -190 : 10, 90, 180, 76) : Rect.fromLTWH(-193 + i * 131.0, 40, 124, 140);

  bool get canAnswer => flash == null && _endTimer == null && !isGameOver.value;

  /// 0 → 1 as the shown shapes turn to the original's angle after a mistake.
  double get revealSpin => flash == TurnResult.wrong || flash == TurnResult.timeout ? min(1.0, _flashTimer / spinTime) : 0.0;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (var i = 0; i < turn.choiceCount; i++) {
      if (choiceRect(i, turn.choiceCount).inflate(4).contains(p)) {
        answer(i);
        return;
      }
    }
  }

  void answer(int choice) {
    if (!canAnswer) return;
    final points = turn.points;
    final levelBefore = turn.level;
    tapped = choice;
    if (turn.answer(choice) == TurnResult.correct) {
      _right(points, levelUp: turn.level > levelBefore);
    } else {
      _wrong();
    }
  }

  void _right(int points, {required bool levelUp}) {
    addScore(points);
    sfx(Sfx.ding, volume: 0.6);
    world.add(FloatingText('+$points', at: Vector2(150, -186), color: const Color(0xFF7CFFB2), fontSize: 20, rise: 16, life: 0.6));
    if (levelUp) {
      sfx(Sfx.levelup);
      final news = switch (turn.level) {
        3 => 'Five squares!',
        5 => 'Pick the match!',
        7 => 'No help now!',
        _ => 'Level ${turn.level}!',
      };
      world.add(FloatingText(news, at: Vector2(0, -70), color: const Color(0xFFFFE14D), fontSize: 30, rise: 40, life: 1.3));
      world.add(Burst(at: Vector2(0, -70), color: const Color(0xFFFFE14D), count: 22, speed: 180, size: 4));
    }
    flash = TurnResult.correct;
    _flashTimer = 0;
  }

  void _wrong({bool slow = false}) {
    sfx(Sfx.error, volume: 0.6);
    shake(5);
    buzz();
    final lost = heartCenter(turn.lives);
    world.add(FloatingText('−1', at: Vector2(lost.dx, lost.dy), color: const Color(0xFFFF6B6B), fontSize: 22, rise: 24, life: 0.8));
    flash = slow ? TurnResult.timeout : TurnResult.wrong;
    _flashTimer = 0;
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
    status.value = 'Level ${turn.level} · ${turn.correct} right';
    if (flash != null) {
      _flashTimer += dt;
      if (_flashTimer > (flash == TurnResult.correct ? 0.25 : wrongTime)) {
        flash = null;
        tapped = null;
        if (turn.over) {
          status.value = 'Out of lives! ${turn.correct} right';
          _endTimer = 0;
          return;
        }
        turn.next();
        cardLeft = ShapeTurn.cardTime(turn.level);
      }
      return;
    }
    cardLeft = max(0, cardLeft - dt);
    if (cardLeft <= 0) {
      turn.timeout();
      _wrong(slow: true);
    }
  }
}

class ShapeTurnView extends Component with HasGameReference<ShapeTurnGame> {
  static const Color ink = Color(0xFFF1F0FA);
  static const Color gold = Color(0xFFFFE14D);
  static const Color originalColour = Color(0xFFFFC94D);
  static const Color shownColour = Color(0xFFB388FF);
  static const Color box = Color(0xFF241F3D);

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.turn;
    final q = t.question;
    final view = g.camera.visibleWorldRect;

    for (var i = 0; i < ShapeTurn.startLives; i++) {
      drawCenteredText(canvas, i < t.lives ? '♥' : '♡', ShapeTurnGame.heartCenter(i), size: 22, color: i < t.lives ? const Color(0xFFFF4D4D) : const Color(0x66FFFFFF));
    }
    for (var i = 0; i < ShapeTurn.maxLevel; i++) {
      canvas.drawCircle(Offset(172 - (ShapeTurn.maxLevel - 1 - i) * 18.0, -246), 6, Paint()..color = i < t.level ? gold : const Color(0x33FFFFFF));
    }

    // This card's time, running down.
    final bar = Rect.fromLTWH(view.left + 30, -222, view.width - 60, 10);
    final share = g.flash == null ? g.cardLeft / ShapeTurn.cardTime(t.level) : 0.0;
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * share, bar.height), const Radius.circular(5)),
      Paint()..color = share < 0.35 ? const Color(0xFFFF6B6B) : gold,
    );

    final choose = t.choiceCount == 3;
    drawCenteredText(canvas, choose ? 'Which one matches?' : 'Same shape, or a mirror?', const Offset(0, -188), size: 20, color: ink, weight: FontWeight.w700);

    // The original.
    _box(canvas, g.originalRect, null);
    _shape(canvas, q.originalShown, g.originalRect, originalColour, 0);

    final spin = g.revealSpin;
    final wrongShowing = g.flash == TurnResult.wrong || g.flash == TurnResult.timeout;
    if (!choose) {
      _box(canvas, ShapeTurnGame.shownRect, null);
      _shape(canvas, q.shown[0], ShapeTurnGame.shownRect, shownColour, spin * _toOriginal(q, 0));
      for (var i = 0; i < 2; i++) {
        final r = g.choiceRect(i, 2);
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
        canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
        canvas.drawRRect(rr, Paint()..color = _fill(g, i, q.correctChoice, wrongShowing));
        drawCenteredText(canvas, i == 0 ? 'SAME' : 'MIRROR', r.center, size: 24, color: ink, weight: FontWeight.w800);
      }
    } else {
      for (var i = 0; i < 3; i++) {
        final r = g.choiceRect(i, 3);
        _box(canvas, r, g.tapped == i || (wrongShowing && i == q.correctChoice) ? _fill(g, i, q.correctChoice, wrongShowing) : null);
        _shape(canvas, q.shown[i], r, shownColour, spin * _toOriginal(q, i));
      }
    }

    final noteAt = Offset(0, choose ? 22 : 54);
    if (wrongShowing) {
      final slow = g.flash == TurnResult.timeout ? 'Too slow! ' : '';
      final right = choose ? 'Look: this one turns to fit' : (q.correctChoice == 0 ? 'It was the SAME shape' : 'It was a MIRROR');
      drawCenteredText(canvas, '$slow$right', noteAt, size: 16, color: const Color(0xFFFFB3B3), weight: FontWeight.w700);
    } else if (t.streak >= 3) {
      drawCenteredText(canvas, '🔥 ${t.streak} in a row', noteAt, size: 16, color: const Color(0xFFFFA94D));
    }
  }

  /// Quarter turns (−1, 1 or 2) that bring shown shape [i] to the
  /// original's angle.
  static int _toOriginal(TurnQuestion q, int i) {
    final d = (q.originalTurn - q.shownTurns[i]) % 4;
    return d == 3 ? -1 : d;
  }

  static Color _fill(ShapeTurnGame g, int i, int correct, bool wrongShowing) {
    if (g.flash == TurnResult.correct && g.tapped == i) return const Color(0xFF2E9E5B);
    if (wrongShowing && i == correct) return const Color(0xFF2E9E5B);
    if (wrongShowing && g.tapped == i) return const Color(0xFFC0392B);
    return const Color(0xFF2E2A45);
  }

  static void _box(Canvas canvas, Rect r, Color? edge) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(20));
    canvas.drawRRect(rr, Paint()..color = box);
    canvas.drawRRect(rr, Paint()
      ..color = edge ?? const Color(0xFF2E2A45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = edge == null ? 2 : 5);
  }

  /// Draws [s] centred in [r], turned by [quarterTurns] (may be fractional).
  static void _shape(Canvas canvas, Shape s, Rect r, Color colour, double quarterTurns) {
    final span = max(s.width, s.height);
    final cell = min(30.0, min(r.width, r.height) * 0.78 / span);
    canvas.save();
    canvas.translate(r.center.dx, r.center.dy);
    canvas.rotate(quarterTurns * pi / 2);
    final ox = -s.width * cell / 2, oy = -s.height * cell / 2;
    final fill = Paint()..color = colour;
    final shade = Paint()..color = const Color(0x33000000);
    for (final (x, y) in s.cells) {
      final cr = Rect.fromLTWH(ox + x * cell, oy + y * cell, cell, cell).deflate(1.5);
      canvas.drawRRect(RRect.fromRectAndRadius(cr, Radius.circular(cell * 0.18)), fill);
      canvas.drawRect(Rect.fromLTWH(cr.left, cr.bottom - cell * 0.18, cr.width, cell * 0.18), shade);
    }
    canvas.restore();
  }
}
