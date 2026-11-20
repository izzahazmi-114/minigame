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
import 'cup_logic.dart';

enum CupPhase { show, lower, shuffle, choose, reveal }

/// Cup Shuffle: watch the ball go under a cup, follow the cups as they
/// swap, then tap the one hiding the ball. Faster with every level.
class CupShuffleGame extends FlameGame with TapCallbacks, MiniGame<World> {
  CupShuffleGame({Random? rng}) : cups = CupShuffle(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tableY = 150;
  static const double cupH = 104;
  static const double liftHeight = 82;
  static const int startLives = 3;

  final CupShuffle cups;
  final ValueNotifier<String> status = ValueNotifier('');

  CupPhase phase = CupPhase.show;
  double phaseTime = 0;

  /// Which swap is playing, and how far through it (0..1).
  int swapIndex = 0;
  double swapT = 0;

  /// The slot the player tapped, during the reveal.
  int? picked;
  bool? lastRight;
  int lives = startLives;
  int streak = 0;
  int bestLevel = 1;
  double time = 0;

  @override
  String get scoreKey => 'cup_shuffle';

  @override
  Color backgroundColor() => const Color(0xFF1E3A2F);

  static double spacingFor(int n) => switch (n) { 3 => 118, 4 => 94, _ => 78 };
  static double cupWidthFor(int n) => min(84, spacingFor(n) * 0.84);
  static double slotX(int slot, int n) => (slot - (n - 1) / 2) * spacingFor(n);

  double get cupW => cupWidthFor(cups.cups);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CupView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    cups.level = 1;
    lives = startLives;
    streak = 0;
    bestLevel = 1;
    _deal();
  }

  void _deal() {
    cups.deal();
    swapIndex = 0;
    swapT = 0;
    picked = null;
    lastRight = null;
    _setPhase(CupPhase.show);
  }

  void _setPhase(CupPhase p) {
    phase = p;
    phaseTime = 0;
    status.value = switch (p) {
      CupPhase.show => 'Level ${cups.level} · Watch the ball!',
      CupPhase.lower || CupPhase.shuffle => 'Level ${cups.level} · Keep your eye on it…',
      CupPhase.choose => 'Which cup has the ball?',
      CupPhase.reveal => lastRight == true ? 'Found it!' : 'Not there!',
    };
  }

  /// Where cup [id] is drawn: x, a lift from 0 (down) to 1 (up), and how far
  /// forward it is during a swap (−1 back, 1 front).
  (double, double, double) cupPose(int id) {
    final n = cups.cups;
    final slot = cups.cupAt.indexOf(id);
    var x = slotX(slot, n);
    var depth = 0.0;
    if (phase == CupPhase.shuffle && swapIndex < cups.swaps.length) {
      final (a, b) = cups.swaps[swapIndex];
      if (slot == a || slot == b) {
        final e = Curves.easeInOut.transform(swapT.clamp(0.0, 1.0));
        final from = slotX(slot, n), to = slotX(slot == a ? b : a, n);
        x = from + (to - from) * e;
        depth = sin(e * pi) * (slot == a ? 1 : -1);
      }
    }
    return (x, _liftOf(id), depth);
  }

  double _liftOf(int id) {
    switch (phase) {
      case CupPhase.show:
        if (id != cups.ballCup) return 0;
        return Curves.easeOut.transform((phaseTime / 0.3).clamp(0.0, 1.0));
      case CupPhase.lower:
        return id == cups.ballCup ? 1 - Curves.easeIn.transform((phaseTime / 0.35).clamp(0.0, 1.0)) : 0;
      case CupPhase.reveal:
        final slot = cups.cupAt.indexOf(id);
        final up = Curves.easeOut.transform((phaseTime / 0.3).clamp(0.0, 1.0));
        if (slot == picked) return up;
        // If the guess was wrong, show where the ball really was.
        if (id == cups.ballCup && lastRight == false) return Curves.easeOut.transform(((phaseTime - 0.45) / 0.3).clamp(0.0, 1.0));
        return 0;
      case CupPhase.shuffle:
      case CupPhase.choose:
        return 0;
    }
  }

  /// The slot under a tap, or null.
  int? slotAt(Offset p) {
    final n = cups.cups;
    if (p.dy < tableY - cupH - 30 || p.dy > tableY + 30) return null;
    for (var s = 0; s < n; s++) {
      if ((p.dx - slotX(s, n)).abs() < cupW / 2 + 8) return s;
    }
    return null;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final s = slotAt(Offset(v.x, v.y));
    if (s != null) pick(s);
  }

  /// The player's guess.
  void pick(int slot) {
    if (phase != CupPhase.choose || isGameOver.value) return;
    picked = slot;
    final right = cups.guess(slot);
    lastRight = right;
    buzz(heavy: !right);
    final at = Vector2(slotX(slot, cups.cups), tableY - cupH - 20);
    if (right) {
      streak++;
      final pts = 10 * cups.level + (streak >= 3 ? 5 * streak : 0);
      addScore(pts);
      sfx(Sfx.success);
      world.add(Burst(at: Vector2(slotX(slot, cups.cups), tableY - 16), color: const Color(0xFFFFC93C), count: 18, speed: 150));
      world.add(FloatingText('+$pts', at: at, color: const Color(0xFFFFC93C), fontSize: 28, rise: 50, life: 1.2));
    } else {
      streak = 0;
      lives--;
      sfx(Sfx.error);
      shake(6);
      world.add(FloatingText(lives > 0 ? '−1 life' : 'Out of lives', at: at, color: const Color(0xFFFF8A80), fontSize: 22, rise: 40, life: 1.2));
    }
    _setPhase(CupPhase.reveal);
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    switch (phase) {
      case CupPhase.show:
        if (phaseTime > 1.4) {
          _setPhase(CupPhase.lower);
          sfx(Sfx.thud, volume: 0.5);
        }
      case CupPhase.lower:
        if (phaseTime > 0.75) _setPhase(CupPhase.shuffle);
      case CupPhase.shuffle:
        swapT += dt / CupShuffle.swapTimeFor(cups.level);
        if (swapT >= 1) {
          cups.applySwap(cups.swaps[swapIndex]);
          swapIndex++;
          swapT = 0;
          sfx(Sfx.slide, volume: 0.35);
          if (swapIndex >= cups.swaps.length) _setPhase(CupPhase.choose);
        }
      case CupPhase.choose:
        break;
      case CupPhase.reveal:
        if (phaseTime > 1.7) {
          if (lives <= 0) {
            endGame();
          } else {
            if (lastRight == true) {
              cups.level++;
              bestLevel = max(bestLevel, cups.level);
              if (CupShuffle.cupsFor(cups.level) > CupShuffle.cupsFor(cups.level - 1)) {
                world.add(FloatingText('One more cup!', at: Vector2(0, -120), color: const Color(0xFFFFFFFF), fontSize: 26, rise: 30, life: 1.6));
                sfx(Sfx.levelup);
              }
            }
            _deal();
          }
        }
    }
  }
}

class CupView extends Component with HasGameReference<CupShuffleGame> {
  static const Color cupRed = Color(0xFFE53935);
  static const Color cupDark = Color(0xFFB71C1C);

  @override
  void render(Canvas canvas) {
    final g = game;
    const ty = CupShuffleGame.tableY;

    // Table.
    final table = Rect.fromLTRB(-200, ty - 40, 200, ty + 120);
    canvas.drawRRect(RRect.fromRectAndRadius(table, const Radius.circular(24)), Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF2E7D5B), Color(0xFF1B5E44)]).createShader(table));
    canvas.drawRRect(RRect.fromRectAndRadius(table.deflate(8), const Radius.circular(18)), Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    // Level and lives.
    drawCenteredText(canvas, 'Level ${g.cups.level}', const Offset(0, -250), size: 30);
    for (var i = 0; i < CupShuffleGame.startLives; i++) {
      _heart(canvas, Offset((i - 1) * 34.0, -205), i < g.lives);
    }
    if (g.streak >= 2) {
      drawCenteredText(canvas, 'Streak ×${g.streak}', const Offset(0, -170), size: 16, color: const Color(0xFFFFC93C));
    }

    final n = g.cups.cups;
    final poses = {for (var id = 0; id < n; id++) id: g.cupPose(id)};

    // Shadows, then the ball, then the cups back to front.
    for (final p in poses.values) {
      final w = g.cupW * (1 - 0.35 * p.$2);
      canvas.drawOval(Rect.fromCenter(center: Offset(p.$1, ty + 4 + p.$3 * 10), width: w, height: 14), Paint()..color = Color.fromRGBO(0, 0, 0, 0.35 * (1 - 0.6 * p.$2)));
    }
    final ball = poses[g.cups.ballCup]!;
    _ball(canvas, Offset(ball.$1, ty - 14 + ball.$3 * 10));

    final order = poses.keys.toList()..sort((a, b) => poses[a]!.$3.compareTo(poses[b]!.$3));
    for (final id in order) {
      final (x, lift, depth) = poses[id]!;
      _cup(canvas, Offset(x, ty + depth * 10 - lift * CupShuffleGame.liftHeight), g.cupW * (1 + depth * 0.06), highlight: g.phase == CupPhase.choose);
    }

    if (g.phase == CupPhase.choose) {
      drawCenteredText(canvas, 'Tap a cup', const Offset(0, ty + 80), size: 18, color: const Color(0xCCFFFFFF));
    }
    drawCenteredText(canvas, 'Follow the cup with the ball', const Offset(0, 330), size: 13, color: const Color(0x88FFFFFF), weight: FontWeight.w600);
  }

  /// An upside-down plastic cup standing with its rim at [base].
  void _cup(Canvas canvas, Offset base, double w, {bool highlight = false}) {
    const h = CupShuffleGame.cupH;
    final top = w * 0.66;
    final body = Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..lineTo(base.dx - top / 2, base.dy - h)
      ..quadraticBezierTo(base.dx, base.dy - h - 8, base.dx + top / 2, base.dy - h)
      ..lineTo(base.dx + w / 2, base.dy)
      ..close();
    final bounds = Rect.fromLTRB(base.dx - w / 2, base.dy - h - 8, base.dx + w / 2, base.dy);
    canvas.drawPath(body, Paint()
      ..shader = const LinearGradient(colors: [cupDark, cupRed, Color(0xFFFF6F60), cupRed, cupDark], stops: [0, 0.3, 0.45, 0.7, 1]).createShader(bounds));
    // Ridges.
    final ridge = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2;
    for (final f in [0.35, 0.62]) {
      final y = base.dy - h * f;
      final half = (w - (w - top) * f) / 2;
      canvas.drawLine(Offset(base.dx - half + 2, y), Offset(base.dx + half - 2, y), ridge);
    }
    // White rim.
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(base.dx - w / 2 - 3, base.dy - 10, base.dx + w / 2 + 3, base.dy), const Radius.circular(4)), Paint()..color = const Color(0xFFF5F5F5));
    if (highlight) {
      final a = 0.25 + 0.2 * sin(game.time * 6);
      canvas.drawPath(body, Paint()
        ..color = Color.fromRGBO(255, 255, 255, a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  void _ball(Canvas canvas, Offset c) {
    const r = 14.0;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFF9F1C));
    canvas.drawCircle(c.translate(2, 2), r * 0.8, Paint()..color = const Color(0x22000000));
    canvas.drawCircle(c, r * 0.85, Paint()..color = const Color(0xFFFFB347));
    canvas.drawCircle(c.translate(-4, -5), 4, Paint()..color = const Color(0xCCFFFFFF));
  }

  void _heart(Canvas canvas, Offset c, bool full) {
    final p = Path()
      ..moveTo(c.dx, c.dy + 10)
      ..cubicTo(c.dx - 18, c.dy - 2, c.dx - 9, c.dy - 16, c.dx, c.dy - 6)
      ..cubicTo(c.dx + 9, c.dy - 16, c.dx + 18, c.dy - 2, c.dx, c.dy + 10)
      ..close();
    canvas.drawPath(p, Paint()..color = full ? const Color(0xFFFF5252) : const Color(0x33FFFFFF));
  }
}
