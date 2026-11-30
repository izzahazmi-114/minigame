import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'getah_logic.dart';

/// Lompat Getah: jump the rubber band as it goes up from ankle to hands up.
/// Solo, or two players taking turns on one phone.
class LompatGetahGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);

  static const double groundY = 160;
  static const double bandX = 70;

  /// How long a jump's result shows before the next run.
  static const double resultPause = 0.9;

  static const List<String> menuLabels = ['Solo', '2 Players'];
  static Offset menuButton(int i) => Offset(0, -30 + i * 80.0);

  static const List<Color> playerColors = [Color(0xFFE53935), Color(0xFF1E88E5)];

  final LompatGetah getah = LompatGetah();
  final ValueNotifier<String> status = ValueNotifier('');
  bool inMenu = true;

  /// The last jump, shown for [resultPause] seconds.
  JumpResult? lastResult;
  double resultTime = 0;
  double jumpFromX = 0;
  int lastPlayer = 0;
  int lastLevel = 0;
  bool _swallowRelease = false;

  /// True while a finger is on the screen, so a press held through the
  /// result pause still starts the next charge.
  bool _fingerDown = false;
  int _scored = 0;
  double _tickTime = 0;

  @override
  String get scoreKey => 'lompat_getah';

  @override
  Color backgroundColor() => const Color(0xFF3B2A1A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize
      ..position = Vector2(-10, 0);
    world.add(GetahView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    inMenu = true;
    getah.reset(GetahMode.solo);
    lastResult = null;
    resultTime = 0;
    _scored = 0;
    _updateStatus();
  }

  String nameOf(int p) => getah.mode == GetahMode.solo ? 'You' : (p == 0 ? 'Red' : 'Blue');

  void startMode(GetahMode mode) {
    getah.reset(mode);
    inMenu = false;
    lastResult = null;
    _updateStatus();
  }

  bool get _busy => inMenu || isGameOver.value || paused || lastResult != null;

  @override
  void onTapDown(TapDownEvent event) {
    if (!inMenu || paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    for (var i = 0; i < menuLabels.length; i++) {
      final b = menuButton(i);
      if ((v.x - b.dx).abs() < 130 && (v.y - b.dy).abs() < 28) {
        sfx(Sfx.select);
        buzz();
        startMode(i == 0 ? GetahMode.solo : GetahMode.duo);
        // The same finger is still down; don't let it start a jump.
        _swallowRelease = true;
        getah.charging = false;
        return;
      }
    }
  }

  @override
  void onPress() {
    _fingerDown = true;
    if (_busy || _swallowRelease) return;
    _startCharge();
  }

  void _startCharge() {
    getah.press();
    _tickTime = 0;
    sfx(Sfx.tick, volume: 0.4);
  }

  @override
  void onRelease() {
    _fingerDown = false;
    if (_swallowRelease) {
      _swallowRelease = false;
      return;
    }
    if (_busy) return;
    final x = getah.runnerX;
    final p = getah.player;
    final level = getah.level;
    final r = getah.release();
    if (r != null) _showResult(r, x, p, level);
  }

  void _showResult(JumpResult r, double fromX, int p, int level) {
    lastResult = r;
    resultTime = 0;
    jumpFromX = fromX;
    lastPlayer = p;
    lastLevel = level;
    final at = Vector2(bandX, groundY - bandHeight(level) - 40);
    if (r == JumpResult.cleared) {
      sfx(Sfx.jump);
      world.add(FloatingText('Cleared!', at: at, color: const Color(0xFFFFD447), fontSize: 26));
      world.add(Burst(at: at, color: playerColors[p], count: 16, speed: 150));
    } else {
      sfx(Sfx.bounce);
      buzz(heavy: true);
      final label = switch (r) {
        JumpResult.tooLow => 'Too low!',
        JumpResult.tooEarly => 'Too early!',
        _ => 'Too late!',
      };
      world.add(FloatingText(label, at: at, color: const Color(0xFFFF8A80), fontSize: 26));
      if (getah.out.contains(p)) sfx(Sfx.lose);
    }
    _syncScore();
    _updateStatus();
  }

  void _syncScore() {
    final total = getah.mode == GetahMode.solo ? getah.levelsCleared * 10 + getah.firstTryClears * 5 : (getah.winner == null ? 0 : getah.levelsCleared * 10);
    if (total > _scored) {
      addScore(total - _scored);
      _scored = total;
    }
  }

  void _updateStatus() {
    if (inMenu) {
      status.value = 'Choose how to play';
      return;
    }
    final g = getah;
    if (g.over) {
      status.value = g.mode == GetahMode.duo && g.winner != null ? '${nameOf(g.winner!)} wins!' : 'Out at ${levelName(g.level)}';
      return;
    }
    final turn = g.mode == GetahMode.duo ? "${nameOf(g.player)}'s turn · " : '';
    status.value = '${levelName(g.level)} · ${turn}try ${g.tries[g.player] + 1} of ${LompatGetah.triesPerLevel}';
  }

  /// Band height above the ground at [level], in pixels.
  static double bandHeight(int level) {
    const heights = [14.0, 38.0, 62.0, 82.0, 98.0, 114.0, 140.0];
    return level < heights.length ? heights[level] : 140 + (level - 6) * 12;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (inMenu || isGameOver.value) return;
    dt = min(dt, 1 / 30);

    if (lastResult != null) {
      resultTime += dt;
      if (resultTime >= resultPause) {
        final newLevel = getah.level > lastLevel;
        lastResult = null;
        if (getah.over) {
          endGame();
          return;
        }
        if (newLevel) sfx(Sfx.cheer, volume: 0.5);
        _updateStatus();
        if (_fingerDown && !_swallowRelease && !paused) _startCharge();
      }
      return;
    }

    if (getah.charging) {
      _tickTime += dt;
      if (_tickTime > 0.25) {
        _tickTime = 0;
        sfx(Sfx.tick, volume: 0.25);
      }
    }
    final x = getah.runnerX;
    final p = getah.player;
    final level = getah.level;
    final r = getah.step(dt);
    if (r != null) _showResult(r, x, p, level);
  }
}

class GetahView extends Component with HasGameReference<LompatGetahGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    const ground = LompatGetahGame.groundY;

    // Dusk sky, kampung yard.
    canvas.drawRect(
      view,
      Paint()..shader = Gradient.linear(view.topCenter, Offset(view.center.dx, ground), const [Color(0xFF3D2C5E), Color(0xFFF0A05A)]),
    );
    canvas.drawCircle(Offset(view.right - 80, -200), 34, Paint()..color = const Color(0xFFFFD98A));
    // A rumah kampung on stilts in the back.
    final house = Paint()..color = const Color(0xFF6B4226);
    canvas.drawRect(const Rect.fromLTWH(-200, -10, 130, 90), house);
    canvas.drawPath(
      Path()
        ..moveTo(-215, -10)
        ..lineTo(-135, -70)
        ..lineTo(-55, -10)
        ..close(),
      Paint()..color = const Color(0xFF4A2C17),
    );
    for (final x in [-195.0, -150.0, -90.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 80, 8, ground - 80), house);
    }
    canvas.drawRect(Rect.fromLTRB(view.left, ground, view.right, view.bottom), Paint()..color = const Color(0xFF7A9A3C));
    canvas.drawRect(Rect.fromLTRB(view.left, ground, view.right, ground + 6), Paint()..color = const Color(0xFF5C7A2A));

    if (g.inMenu) {
      _drawMenu(canvas);
      return;
    }

    final s = g.getah;
    final result = g.lastResult;
    final level = result != null ? g.lastLevel : s.level;
    final h = LompatGetahGame.bandHeight(level);
    final window = takeoffWindow(level);

    // Takeoff zone and mark.
    canvas.drawRect(
      Rect.fromLTRB(LompatGetah.takeoffX - window, ground + 2, LompatGetah.takeoffX + window, ground + 14),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.drawLine(
      const Offset(LompatGetah.takeoffX, ground),
      const Offset(LompatGetah.takeoffX, ground + 18),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 3,
    );

    // Back kid, band, then the runner, then the front kid.
    const bx = LompatGetahGame.bandX;
    final back = Offset(bx + 26, ground - 8);
    final front = Offset(bx - 26, ground + 10);
    _drawHolder(canvas, back, h, const Color(0xFF8E6E53), small: true);

    final runner = _runnerPos(g, ground, h);
    var bandMid = Offset(bx, ground - h);
    if (result != null && result != JumpResult.cleared) {
      // The band snags on the runner and stretches.
      final t = min(1.0, g.resultTime / 0.4);
      bandMid = Offset.lerp(bandMid, Offset(bx + 18, ground - h * 0.8), sin(t * pi))!;
    }
    final bandPaint = Paint()
      ..color = const Color(0xFFFFEB3B)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final bandPath = Path()
      ..moveTo(back.dx - 6, back.dy - h + 8)
      ..quadraticBezierTo(bandMid.dx, bandMid.dy, front.dx + 6, front.dy - h - 8);
    canvas.drawPath(bandPath, bandPaint);

    final who = result != null ? g.lastPlayer : s.player;
    _drawRunner(canvas, runner, LompatGetahGame.playerColors[s.mode == GetahMode.solo ? 0 : who], airborne: result != null && runner.dy < ground - 1);
    _drawHolder(canvas, front, h, const Color(0xFFA0785A), small: false);

    // Height label by the band.
    drawCenteredText(canvas, levelName(level), Offset(bx + 90, ground - h - 6), color: const Color(0xFFFFFFFF), size: 15);

    _drawPowerBar(canvas, s, level);

    if (!s.charging && result == null) {
      drawCenteredText(canvas, 'Hold to charge · let go at the mark', const Offset(0, 250), color: const Color(0xDDFFFFFF), size: 15, weight: FontWeight.w600);
    }
  }

  Offset _runnerPos(LompatGetahGame g, double ground, double h) {
    final r = g.lastResult;
    if (r == null) return Offset(g.getah.runnerX, ground);
    final t = min(1.0, g.resultTime / 0.6);
    final from = g.jumpFromX;
    switch (r) {
      case JumpResult.cleared:
        // A high arc over the band.
        final x = from + (LompatGetahGame.bandX + 110 - from) * t;
        return Offset(x, ground - (h + 30) * sin(t * pi));
      case JumpResult.tooLate:
        return Offset(min(LompatGetahGame.bandX - 10, from + 40 * t), ground);
      case JumpResult.tooLow:
      case JumpResult.tooEarly:
        // A short hop that ends in the band.
        final x = from + (LompatGetahGame.bandX - 10 - from) * t;
        return Offset(x, ground - h * 0.7 * sin(t * pi));
    }
  }

  void _drawRunner(Canvas canvas, Offset feet, Color shirt, {required bool airborne}) {
    final swing = airborne ? 0.6 : sin(_time * 16) * 0.7;
    final limb = Paint()
      ..color = const Color(0xFF3E2723)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final hip = feet + const Offset(0, -34);
    canvas.drawLine(hip, hip + Offset.fromDirection(pi / 2 + swing, 34), limb);
    canvas.drawLine(hip, hip + Offset.fromDirection(pi / 2 - swing, 34), limb);
    final chest = hip + const Offset(0, -30);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromPoints(hip + const Offset(-10, 4), chest + const Offset(10, 0)), const Radius.circular(6)), Paint()..color = shirt);
    canvas.drawLine(chest + const Offset(0, 6), chest + Offset.fromDirection(pi / 2 - swing - 0.4, 24), limb);
    canvas.drawCircle(chest + const Offset(0, -12), 11, Paint()..color = const Color(0xFFC68B59));
    canvas.drawArc(Rect.fromCircle(center: chest + const Offset(0, -14), radius: 11), pi, pi, true, Paint()..color = const Color(0xFF1B1B1B));
  }

  void _drawHolder(Canvas canvas, Offset feet, double bandH, Color skin, {required bool small}) {
    final s = small ? 0.85 : 1.0;
    final body = Paint()..color = small ? const Color(0xFF7B5EA7) : const Color(0xFF26A69A);
    final limb = Paint()
      ..color = const Color(0xFF3E2723)
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round;
    final hip = feet + Offset(0, -36 * s);
    canvas.drawLine(hip, feet + Offset(-6 * s, 0), limb);
    canvas.drawLine(hip, feet + Offset(6 * s, 0), limb);
    final top = hip + Offset(0, -38 * s);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromPoints(hip + Offset(-11 * s, 4), top + Offset(11 * s, 0)), const Radius.circular(6)), body);
    canvas.drawCircle(top + Offset(0, -13 * s), 12 * s, Paint()..color = skin);
    // Holding the band at its height: low bands go round the ankles.
    final hand = Offset(feet.dx + (small ? -6 : 6), feet.dy - bandH + (small ? 8 : -8));
    canvas.drawLine(top + const Offset(0, 6), hand, limb);
  }

  void _drawPowerBar(Canvas canvas, LompatGetah s, int level) {
    const x = 175.0, top = -260.0, height = 220.0;
    final bar = RRect.fromRectAndRadius(const Rect.fromLTWH(x - 14, top, 28, height), const Radius.circular(14));
    canvas.drawRRect(bar, Paint()..color = const Color(0x55000000));
    final fill = height * s.power;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x - 10, top + height - fill, 20, fill), const Radius.circular(10)),
      Paint()..color = s.power >= requiredPower(level) ? const Color(0xFF66BB6A) : const Color(0xFFFFB74D),
    );
    final need = top + height * (1 - requiredPower(level));
    canvas.drawLine(
      Offset(x - 20, need),
      Offset(x + 20, need),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 3,
    );
    drawCenteredText(canvas, 'Power', const Offset(x, top - 16), color: const Color(0xFFFFFFFF), size: 13);
  }

  void _drawMenu(Canvas canvas) {
    drawCenteredText(canvas, 'Lompat Getah', const Offset(0, -150), color: const Color(0xFFFFEB3B), size: 34);
    drawCenteredText(canvas, 'How do you want to play?', const Offset(0, -105), color: const Color(0xFFFFFFFF), size: 16, weight: FontWeight.w600);
    for (var i = 0; i < LompatGetahGame.menuLabels.length; i++) {
      final c = LompatGetahGame.menuButton(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 260, height: 56), const Radius.circular(18));
      canvas.drawRRect(r, Paint()..color = const Color(0xE6261A10));
      canvas.drawRRect(
        r,
        Paint()
          ..color = const Color(0xFFFFEB3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      drawCenteredText(canvas, LompatGetahGame.menuLabels[i], c, color: const Color(0xFFFFFFFF), size: 20);
    }
  }
}
