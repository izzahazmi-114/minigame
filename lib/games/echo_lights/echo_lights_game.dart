import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'echo_logic.dart';

enum EchoPhase { watch, repeat, success, wrong }

/// Echo Lights: watch the pads light up, then tap them in the same order.
class EchoLightsGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  EchoLightsGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset center = Offset(0, -40);
  static const double outerR = 175;
  static const double innerR = 62;
  static const double leadIn = 0.7;
  static const double turnLimit = 5;
  static const double pressFlash = 0.22;

  static const List<Color> padColors = [Color(0xFF43A047), Color(0xFFE53935), Color(0xFFFDD835), Color(0xFF1E88E5)];
  static const List<Sfx> padSounds = [Sfx.ding, Sfx.pop, Sfx.coin, Sfx.select];
  static const List<String> padKeys = ['Q', 'W', 'A', 'S'];

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late EchoLights echo;
  EchoPhase phase = EchoPhase.watch;
  double phaseTime = 0;
  double time = 0;

  /// The pad lit by your last tap, and for how long.
  int? pressed;
  double _pressTimer = 0;

  /// The pad you should have pressed, after a mistake.
  int? missed;
  int _lastPlayed = -1;
  double _idle = 0;

  @override
  String get scoreKey => 'echo_lights';

  @override
  Color backgroundColor() => const Color(0xFF101418);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(EchoLightsView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    echo = EchoLights(rng: rng);
    missed = null;
    pressed = null;
    _watch();
  }

  void _watch() {
    phase = EchoPhase.watch;
    phaseTime = 0;
    _lastPlayed = -1;
  }

  double get _step => echo.flashTime + echo.gapTime;
  double get watchLength => leadIn + echo.round * _step;

  /// The pad lit while the pattern plays, if any.
  int? get showing {
    if (phase != EchoPhase.watch) return null;
    final t = phaseTime - leadIn;
    if (t < 0) return null;
    final i = (t / _step).floor();
    if (i >= echo.round) return null;
    return t - i * _step < echo.flashTime ? echo.sequence[i] : null;
  }

  /// Which pad is under [p], if any.
  static int? padAt(Offset p) {
    final d = p - center;
    final r = d.distance;
    if (r < innerR || r > outerR) return null;
    return (d.dy < 0 ? 0 : 2) + (d.dx < 0 ? 0 : 1);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (paused) return;
    final pad = padAt(camera.globalToLocal(event.canvasPosition).toOffset());
    if (pad != null) press(pad);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final c = event.character?.toUpperCase();
    if (c == null) return KeyEventResult.ignored;
    var pad = padKeys.indexOf(c);
    if (pad < 0) pad = '1234'.indexOf(c);
    if (pad < 0) return KeyEventResult.ignored;
    press(pad);
    return KeyEventResult.handled;
  }

  void press(int pad) {
    if (phase != EchoPhase.repeat || isGameOver.value) return;
    _idle = 0;
    pressed = pad;
    _pressTimer = 0;
    switch (echo.press(pad)) {
      case EchoResult.right:
        sfx(padSounds[pad], volume: 0.7);
      case EchoResult.roundDone:
        sfx(padSounds[pad], volume: 0.7);
        final pts = echo.points;
        addScore(pts);
        world.add(FloatingText('+$pts', at: Vector2(center.dx, center.dy - 6), color: const Color(0xFFFFFFFF), fontSize: 26, rise: 40, life: 0.8));
        if (echo.round % 5 == 0) {
          sfx(Sfx.levelup, volume: 0.6);
          world.add(Burst(at: Vector2(center.dx, center.dy), color: const Color(0xFFFFE066), count: 30, speed: 240, size: 4));
        }
        phase = EchoPhase.success;
        phaseTime = 0;
      case EchoResult.wrong:
        _fail();
      case EchoResult.ignored:
        break;
    }
  }

  void _fail() {
    missed = echo.sequence[min(echo.entered, echo.round - 1)];
    echo.dead = true;
    sfx(Sfx.lose);
    shake(10);
    buzz(heavy: true);
    phase = EchoPhase.wrong;
    phaseTime = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (pressed != null) {
      _pressTimer += dt;
      if (_pressTimer > pressFlash) pressed = null;
    }
    if (isGameOver.value) return;
    phaseTime += dt;
    switch (phase) {
      case EchoPhase.watch:
        final t = phaseTime - leadIn;
        if (t >= 0) {
          final i = (t / _step).floor();
          if (i < echo.round && i != _lastPlayed) {
            _lastPlayed = i;
            sfx(padSounds[echo.sequence[i]], volume: 0.7);
          }
        }
        if (phaseTime >= watchLength) {
          phase = EchoPhase.repeat;
          phaseTime = 0;
          _idle = 0;
        }
      case EchoPhase.repeat:
        _idle += dt;
        if (_idle > turnLimit) _fail();
      case EchoPhase.success:
        if (phaseTime > 0.7) {
          echo.nextRound();
          _watch();
        }
      case EchoPhase.wrong:
        if (phaseTime > 1.6) endGame();
    }
    status.value = switch (phase) {
      EchoPhase.watch => 'Round ${echo.round} · watch…',
      EchoPhase.repeat => 'Round ${echo.round} · your turn (${echo.entered}/${echo.round})',
      EchoPhase.success => 'Round ${echo.round} done!',
      EchoPhase.wrong => 'Oops! You reached round ${echo.round}',
    };
  }
}

class EchoLightsView extends Component with HasGameReference<EchoLightsGame> {
  static const Color ink = Color(0xFFFFFFFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    final e = g.echo;
    const c = EchoLightsGame.center;
    final lit = g.showing ?? g.pressed;
    // During a mistake, the pad you should have pressed blinks.
    final blink = g.phase == EchoPhase.wrong && (g.phaseTime * 6).floor().isEven ? g.missed : null;

    canvas.drawCircle(c, EchoLightsGame.outerR + 14, Paint()..color = const Color(0xFF263238));
    for (var p = 0; p < 4; p++) {
      final on = lit == p || blink == p;
      final base = EchoLightsGame.padColors[p];
      final color = on ? Color.lerp(base, const Color(0xFFFFFFFF), 0.45)! : Color.lerp(base, const Color(0xFF000000), 0.55)!;
      final start = switch (p) { 0 => pi, 1 => -pi / 2, 2 => pi / 2, _ => 0.0 };
      final path = Path()
        ..addArc(Rect.fromCircle(center: c, radius: EchoLightsGame.outerR), start + 0.05, pi / 2 - 0.1)
        ..arcTo(Rect.fromCircle(center: c, radius: EchoLightsGame.innerR + 8), start + pi / 2 - 0.12, -(pi / 2 - 0.24), false)
        ..close();
      if (on) {
        canvas.drawPath(path, Paint()
          ..color = base.withValues(alpha: 0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24));
      }
      canvas.drawPath(path, Paint()..color = color);
      // Key hint in each pad.
      final mid = start + pi / 4;
      final lp = c + Offset(cos(mid), sin(mid)) * ((EchoLightsGame.outerR + EchoLightsGame.innerR) / 2);
      drawCenteredText(canvas, EchoLightsGame.padKeys[p], lp, size: 14, color: ink.withValues(alpha: 0.25));
    }

    // Centre: the round number.
    canvas.drawCircle(c, EchoLightsGame.innerR, Paint()..color = const Color(0xFF1C2329));
    drawCenteredText(canvas, '${e.round}', c.translate(0, -6), size: 34, color: ink);
    drawCenteredText(canvas, 'round', c.translate(0, 20), size: 12, color: ink.withValues(alpha: 0.6), weight: FontWeight.w600);

    // What to do now.
    final (msg, col) = switch (g.phase) {
      EchoPhase.watch => ('Watch the pattern…', const Color(0xFF90CAF9)),
      EchoPhase.repeat => ('Your turn! Tap the same order', const Color(0xFFA5D6A7)),
      EchoPhase.success => ('Well done!', const Color(0xFFFFE066)),
      EchoPhase.wrong => ('Wrong pad! It was the flashing one', const Color(0xFFFF8A80)),
    };
    drawCenteredText(canvas, msg, const Offset(0, 190), size: 20, color: col);

    // Progress dots for this round.
    final n = e.round;
    final size = min(14.0, 360 / n);
    for (var i = 0; i < n; i++) {
      final at = Offset((i - (n - 1) / 2) * size, 230);
      final done = g.phase == EchoPhase.repeat || g.phase == EchoPhase.success ? i < e.entered : false;
      canvas.drawCircle(at, size * 0.32, Paint()..color = done ? const Color(0xFFA5D6A7) : const Color(0x33FFFFFF));
    }

    // Time left to answer.
    if (g.phase == EchoPhase.repeat) {
      final left = 1 - g._idle / EchoLightsGame.turnLimit;
      final bar = Rect.fromCenter(center: const Offset(0, 262), width: 220, height: 6);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(3)), Paint()..color = const Color(0x22FFFFFF));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * left, bar.height), const Radius.circular(3)),
          Paint()..color = left < 0.3 ? const Color(0xFFFF6B6B) : const Color(0x88FFFFFF));
    }
    if (e.round == 1 && g.phase != EchoPhase.wrong) {
      drawCenteredText(canvas, 'Each round adds one more light', const Offset(0, 300), size: 14, color: ink.withValues(alpha: 0.55), weight: FontWeight.w600);
    }
  }
}
