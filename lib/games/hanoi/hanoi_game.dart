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
import 'hanoi_logic.dart';

/// Tower of Hanoi: move the whole stack to the right-hand peg, one disc at
/// a time, never a big disc on a small one. Four towers, 3 to 6 discs.
class HanoiGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const int levels = 4;
  static const double baseY = 170;
  static const double pegHeight = 250;
  static const double discH = 28;
  static const Offset hintButton = Offset(-80, 300);
  static const Offset restartButton = Offset(80, 300);

  final ValueNotifier<String> status = ValueNotifier('');

  late Hanoi hanoi;
  int level = 1;

  /// The peg whose top disc is lifted, waiting to be placed.
  int? held;
  (int, int)? hint;

  /// A disc sliding to its new spot: from peg, to peg, and progress.
  (int, int, double)? sliding;
  double? _doneTimer;
  double time = 0;

  @override
  String get scoreKey => 'hanoi';

  @override
  Color backgroundColor() => const Color(0xFFF2E6D0);

  static double pegX(int p) => (p - 1) * 128.0;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(HanoiView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    _newLevel();
  }

  void _newLevel() {
    hanoi = Hanoi(Hanoi.discsFor(level));
    held = null;
    hint = null;
    sliding = null;
    _doneTimer = null;
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Tower $level/$levels · moves ${hanoi.moves} · best ${hanoi.optimal}';

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value || _doneTimer != null || sliding != null) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if ((p - hintButton).distance < 50) {
      hint = hanoi.hint();
      sfx(Sfx.ding, volume: 0.5);
      return;
    }
    if ((p - restartButton).distance < 50) {
      sfx(Sfx.flip);
      _newLevel();
      return;
    }
    if (p.dy < baseY - pegHeight - 60 || p.dy > baseY + 30) return;
    final peg = [0, 1, 2].reduce((a, b) => (p.dx - pegX(a)).abs() < (p.dx - pegX(b)).abs() ? a : b);
    tapPeg(peg);
  }

  /// Picks up from, or drops onto, [peg].
  void tapPeg(int peg) {
    final h = held;
    if (h == null) {
      if (hanoi.top(peg) == null) return;
      held = peg;
      sfx(Sfx.tap);
      return;
    }
    if (h == peg) {
      held = null;
      sfx(Sfx.tap, volume: 0.4);
      return;
    }
    if (!hanoi.canMove(h, peg)) {
      sfx(Sfx.error, volume: 0.5);
      buzz();
      shake(3);
      return;
    }
    sliding = (h, peg, 0);
    held = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final s = sliding;
    if (s != null) {
      final t = s.$3 + dt / 0.22;
      if (t >= 1) {
        sliding = null;
        hanoi.move(s.$1, s.$2);
        hint = null;
        sfx(Sfx.place);
        _updateStatus();
        if (hanoi.solved) _solved();
      } else {
        sliding = (s.$1, s.$2, t);
      }
    }
    final done = _doneTimer;
    if (done != null) {
      _doneTimer = done + dt;
      if (_doneTimer! > 1.6) {
        if (level >= levels) {
          endGame();
        } else {
          level++;
          _newLevel();
        }
      }
    }
  }

  void _solved() {
    final extra = max(0, hanoi.moves - hanoi.optimal);
    final pts = max(20, 100 * hanoi.discs - 5 * extra);
    addScore(pts);
    sfx(extra == 0 ? Sfx.cheer : Sfx.success);
    world.add(FloatingText(extra == 0 ? 'Perfect! +$pts' : '+$pts', at: Vector2(pegX(2), baseY - pegHeight - 20), color: const Color(0xFF2E7D32), fontSize: 28, rise: 50, life: 1.4));
    world.add(Burst(at: Vector2(pegX(2), baseY - 80), color: const Color(0xFFFFC107), count: 30, speed: 200, size: 4));
    status.value = extra == 0 ? 'Perfect tower!' : 'Tower moved!';
    _doneTimer = 0;
  }
}

class HanoiView extends Component with HasGameReference<HanoiGame> {
  static Color discColour(int d, int n) => HSVColor.fromAHSV(1, (d - 1) / max(1, n - 1) * 280, 0.6, 0.95).toColor();

  @override
  void render(Canvas canvas) {
    final g = game;
    final h = g.hanoi;
    const by = HanoiGame.baseY;

    // Wooden base and pegs.
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, by + 14), width: 400, height: 28), const Radius.circular(8)), Paint()..color = const Color(0xFF8D6E63));
    canvas.drawRect(Rect.fromCenter(center: const Offset(0, by + 6), width: 400, height: 6), Paint()..color = const Color(0x22FFFFFF));
    for (var p = 0; p < 3; p++) {
      final x = HanoiGame.pegX(p);
      final target = p == 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 6, by - HanoiGame.pegHeight, 12, HanoiGame.pegHeight), const Radius.circular(6)),
        Paint()..color = target ? const Color(0xFF6D4C41) : const Color(0xFFA1887F),
      );
      if (target) drawCenteredText(canvas, 'goal', Offset(x, by + 44), size: 13, color: const Color(0xFF6D4C41));
      final hp = g.hint;
      if (hp != null && (hp.$1 == p || hp.$2 == p)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 60, by - HanoiGame.pegHeight - 10, 120, HanoiGame.pegHeight + 20), const Radius.circular(14)),
          Paint()
            ..color = hp.$1 == p ? const Color(0xAA42A5F5) : const Color(0xAA66BB6A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
    }

    // Discs, except one that's held or sliding.
    final s = g.sliding;
    for (var p = 0; p < 3; p++) {
      final stack = h.pegs[p];
      for (var k = 0; k < stack.length; k++) {
        final isTop = k == stack.length - 1;
        if (isTop && (g.held == p || (s != null && s.$1 == p))) continue;
        _disc(canvas, stack[k], Offset(HanoiGame.pegX(p), by - HanoiGame.discH * (k + 0.5)));
      }
    }
    final held = g.held;
    if (held != null) {
      final d = h.top(held)!;
      _disc(canvas, d, Offset(HanoiGame.pegX(held), by - HanoiGame.pegHeight - 34 + sin(g.time * 5) * 3));
    }
    if (s != null) {
      final d = h.top(s.$1)!;
      final from = Offset(HanoiGame.pegX(s.$1), by - HanoiGame.pegHeight - 34);
      final to = Offset(HanoiGame.pegX(s.$2), by - HanoiGame.discH * (h.pegs[s.$2].length + 0.5));
      final t = Curves.easeIn.transform(s.$3);
      final mid = Offset(to.dx, from.dy);
      // Glide across, then drop down.
      final pos = t < 0.5 ? Offset.lerp(from, mid, t * 2)! : Offset.lerp(mid, to, (t - 0.5) * 2)!;
      _disc(canvas, d, pos);
    }

    _button(canvas, HanoiGame.hintButton, 'Hint');
    _button(canvas, HanoiGame.restartButton, 'Restart');
    drawCenteredText(canvas, 'Tap a peg to lift its top disc, then tap where it goes', const Offset(0, -230), size: 13, color: const Color(0xFF6D4C41), weight: FontWeight.w600);
  }

  void _disc(Canvas canvas, int d, Offset c) {
    final n = game.hanoi.discs;
    final w = 44 + (d - 1) * (76 / max(1, n - 1));
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: HanoiGame.discH - 3), const Radius.circular(12));
    final colour = discColour(d, n);
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(r, Paint()..color = colour);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 6, r.top + 3, r.width - 12, 6), const Radius.circular(3)),
      Paint()..color = const Color(0x44FFFFFF),
    );
  }

  void _button(Canvas canvas, Offset at, String label) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 120, height: 46), const Radius.circular(23));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFFDF6));
    canvas.drawRRect(r, Paint()
      ..color = const Color(0xFF8D6E63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    drawCenteredText(canvas, label, at, size: 17, color: const Color(0xFF5D4037));
  }
}
