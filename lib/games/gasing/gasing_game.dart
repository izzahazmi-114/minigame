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
import 'gasing_logic.dart';

enum GasingPhase { choose, aim, battle, roundOver }

/// Gasing Battle: pull back to launch your spinning top into the bowl, then
/// swipe or tap to dash into your rival. Knock them out of the bowl or
/// outlast them. Beat eight rivals to become the kampung champion.
class GasingGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  GasingGame({Random? rng})
      : _rng = rng ?? Random(),
        arena = GasingArena(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset center = Offset(0, -30);
  static const Offset youStart = Offset(0, 125);
  static const Offset rivalStart = Offset(0, -125);
  static const double maxPull = 130;
  static const int winsNeeded = 2;

  final Random _rng;
  final GasingArena arena;
  final ValueNotifier<String> status = ValueNotifier('');

  GasingPhase phase = GasingPhase.choose;
  double phaseTime = 0;
  GasingType? myType;
  int rivalIndex = 0;
  late GasingBot bot;
  int myWins = 0;
  int rivalWins = 0;
  int roundsWon = 0;
  int beaten = 0;

  /// The pull while aiming (world offset from where the drag began).
  Offset? pull;
  Offset _dragStart = Offset.zero;
  Offset _swipe = Offset.zero;
  String banner = '';
  int? lastWinner;
  double time = 0;

  @override
  String get scoreKey => 'gasing';

  @override
  Color backgroundColor() => const Color(0xFF3E2A1A);

  Rival get rival => rivals[rivalIndex];

  static Offset choiceAt(int i) => Offset(0, -150 + i * 120.0);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(GasingView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    myType = null;
    rivalIndex = 0;
    roundsWon = 0;
    beaten = 0;
    _setPhase(GasingPhase.choose);
  }

  void choose(GasingType t) {
    myType = t;
    _startMatch();
  }

  void _startMatch() {
    bot = GasingBot(rival, rng: _rng);
    myWins = 0;
    rivalWins = 0;
    _startRound();
  }

  void _startRound() {
    arena.setUp(Gasing(myType!, youStart), Gasing(rival.type, rivalStart, spinBonus: rival.spinBonus));
    pull = null;
    banner = '';
    lastWinner = null;
    _setPhase(GasingPhase.aim);
  }

  void _setPhase(GasingPhase p) {
    phase = p;
    phaseTime = 0;
    status.value = switch (p) {
      GasingPhase.choose => 'Choose your gasing',
      GasingPhase.aim => 'vs ${rival.name} · Pull back and let go to launch!',
      GasingPhase.battle => 'Swipe or tap to dash!',
      GasingPhase.roundOver => banner,
    };
  }

  // ---- Input ----

  Offset _local(Vector2 canvasPos) {
    final v = camera.globalToLocal(canvasPos);
    return Offset(v.x, v.y);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = _local(event.canvasPosition);
    if (phase == GasingPhase.choose) {
      for (var i = 0; i < 3; i++) {
        final c = choiceAt(i);
        if ((p - c).dx.abs() < 170 && (p - c).dy.abs() < 52) {
          sfx(Sfx.select);
          buzz();
          choose(GasingType.values[i]);
          return;
        }
      }
      return;
    }
    if (phase == GasingPhase.battle) {
      // A tap dashes toward the rival.
      final me = arena.tops[0], them = arena.tops[1];
      tryDash(them.pos - me.pos);
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (paused) return;
    _dragStart = _local(event.canvasPosition);
    _swipe = Offset.zero;
    if (phase == GasingPhase.aim) pull = Offset.zero;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final now = _local(event.canvasEndPosition);
    if (phase == GasingPhase.aim && pull != null) {
      var d = now - _dragStart;
      if (d.distance > maxPull) d = d / d.distance * maxPull;
      pull = d;
    } else if (phase == GasingPhase.battle) {
      final prev = _local(event.canvasStartPosition);
      _swipe += now - prev;
      if (_swipe.distance > 34) {
        tryDash(_swipe);
        _swipe = Offset.zero;
      }
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (phase == GasingPhase.aim && pull != null) {
      final d = pull!;
      pull = null;
      if (d.distance < maxPull * 0.15) return; // Too gentle: try again.
      launch(-d / d.distance, d.distance / maxPull);
    }
  }

  /// Launches your top in [dir] with [power] (0..1); the rival launches too.
  void launch(Offset dir, double power) {
    if (phase != GasingPhase.aim) return;
    arena.launch(0, dir * (200 + 190 * power), power);
    final (v, p) = bot.launchFrom(rivalStart);
    arena.launch(1, v, p);
    sfx(Sfx.whoosh);
    buzz(heavy: true);
    _setPhase(GasingPhase.battle);
  }

  void tryDash(Offset dir) {
    if (phase != GasingPhase.battle) return;
    if (arena.dash(0, dir)) {
      sfx(Sfx.swing, volume: 0.6);
      buzz();
    }
  }

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    if (phase == GasingPhase.battle) {
      // Small steps keep fast hits from passing through.
      final steps = max(1, (dt / (1 / 120)).ceil());
      for (var k = 0; k < steps; k++) {
        arena.step(dt / steps);
        for (final (at, hard) in arena.hits) {
          if (hard > 40) {
            final w = center + at;
            world.add(Burst(at: Vector2(w.dx, w.dy), color: const Color(0xFFFFE082), count: (hard / 25).clamp(4, 18).round(), speed: hard));
            sfx(Sfx.hit, volume: (hard / 400).clamp(0.3, 0.9));
            if (hard > 180) shake(hard / 60);
          }
        }
        final dir = bot.think(arena, dt / steps);
        if (dir != null) arena.dash(1, dir);
        if (arena.winner != null) break;
      }
      final w = arena.winner;
      if (w != null) _endRound(w);
    } else if (phase == GasingPhase.roundOver) {
      if (phaseTime > 2.2) _next();
    }
  }

  void _endRound(int w) {
    lastWinner = w;
    if (w == 0) {
      myWins++;
      roundsWon++;
      final pts = 40 + 10 * (rivalIndex + 1);
      addScore(pts);
      sfx(Sfx.success);
      world.add(FloatingText('+$pts', at: Vector2(0, center.dy - 60), color: const Color(0xFFFFE082), fontSize: 28, rise: 40, life: 1.4));
      banner = 'You win the round!';
    } else if (w == 1) {
      rivalWins++;
      sfx(Sfx.lose);
      shake(6);
      banner = '${rival.name} wins the round';
    } else {
      sfx(Sfx.ding);
      banner = 'Draw! Go again';
    }
    final out = w == 1 ? arena.tops[0] : (w == 0 ? arena.tops[1] : null);
    if (out?.outReason != null) banner += '\n(${w == 0 ? rival.name : 'yours'} ${out!.outReason})';
    _setPhase(GasingPhase.roundOver);
  }

  void _next() {
    if (myWins >= winsNeeded) {
      beaten++;
      final pts = 120 + 40 * (rivalIndex + 1);
      addScore(pts);
      sfx(Sfx.levelup);
      if (rivalIndex >= rivals.length - 1) {
        addScore(500);
        banner = 'Kampung champion!';
        status.value = banner;
        endGame();
        return;
      }
      rivalIndex++;
      _startMatch();
      world.add(FloatingText('Next: ${rival.name}', at: Vector2(0, center.dy), color: const Color(0xFFFFFFFF), fontSize: 26, rise: 30, life: 1.8));
      return;
    }
    if (rivalWins >= winsNeeded) {
      status.value = '${rival.name} beat you';
      endGame();
      return;
    }
    _startRound();
  }
}

class GasingView extends Component with HasGameReference<GasingGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    if (g.phase == GasingPhase.choose) {
      _choose(canvas);
      return;
    }
    const c = GasingGame.center;
    const r = GasingArena.radius;

    // The wooden bowl: darker toward the middle, with a raised rim.
    canvas.drawCircle(c.translate(0, 8), r + 22, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(c, r + 18, Paint()..color = const Color(0xFF8D5A2B));
    canvas.drawCircle(c, r, Paint()
      ..shader = const RadialGradient(colors: [Color(0xFFB07A44), Color(0xFFD9A066)], stops: [0.0, 1.0]).createShader(Rect.fromCircle(center: c, radius: r)));
    for (var k = 1; k <= 4; k++) {
      canvas.drawCircle(c, r * k / 5, Paint()
        ..color = const Color(0x22000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
    canvas.drawCircle(c, r, Paint()
      ..color = const Color(0xFF5D3A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);

    // Names and wins.
    drawCenteredText(canvas, '${g.rival.name}  ${'●' * g.rivalWins}${'○' * (GasingGame.winsNeeded - g.rivalWins)}', Offset(0, c.dy - r - 52), size: 16, color: Color(GasingStats.of[g.rival.type]!.color));
    drawCenteredText(canvas, 'Rival ${g.rivalIndex + 1} of ${rivals.length}', Offset(0, c.dy - r - 32), size: 11, color: const Color(0x99FFFFFF), weight: FontWeight.w700);
    drawCenteredText(canvas, 'You  ${'●' * g.myWins}${'○' * (GasingGame.winsNeeded - g.myWins)}', Offset(0, c.dy + r + 40), size: 16, color: Color(GasingStats.of[g.myType!]!.color));

    // Spin bars.
    if (g.arena.tops.length == 2) {
      _spinBar(canvas, g.arena.tops[1], Offset(0, c.dy - r - 12));
      _spinBar(canvas, g.arena.tops[0], Offset(0, c.dy + r + 62));
      for (final t in g.arena.tops.reversed) {
        if (t.out && t.pos.distance > r) continue;
        _top(canvas, t);
      }
    }

    // Aiming: the pull-back line and where you'll launch.
    final pull = g.pull;
    if (g.phase == GasingPhase.aim) {
      final me = c + GasingGame.youStart;
      if (pull != null && pull.distance > 2) {
        final power = (pull.distance / GasingGame.maxPull).clamp(0.0, 1.0);
        canvas.drawLine(me, me + pull, Paint()
          ..color = const Color(0x88FFFFFF)
          ..strokeWidth = 3);
        final dir = -pull / pull.distance;
        final tip = me + dir * (40 + 90 * power);
        canvas.drawLine(me, tip, Paint()
          ..color = Color.lerp(const Color(0xFFFFE082), const Color(0xFFFF5252), power)!
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
        final side = Offset(-dir.dy, dir.dx);
        canvas.drawPath(Path()..addPolygon([tip + dir * 14, tip + side * 9, tip - side * 9], true), Paint()..color = Color.lerp(const Color(0xFFFFE082), const Color(0xFFFF5252), power)!);
        drawCenteredText(canvas, 'Power ${(power * 100).round()}%', me.translate(0, 70), size: 14);
      } else {
        drawCenteredText(canvas, 'Drag back from anywhere, then let go', Offset(0, c.dy + r + 92), size: 13, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
      }
    }

    if (g.phase == GasingPhase.battle) {
      final ready = g.arena.canDash(0);
      drawCenteredText(canvas, ready ? 'Dash ready: swipe or tap!' : 'Dash charging…', Offset(0, c.dy + r + 92), size: 13, color: ready ? const Color(0xFFFFE082) : const Color(0x88FFFFFF), weight: FontWeight.w700);
    }

    if (g.phase == GasingPhase.roundOver) {
      final lines = g.banner.split('\n');
      drawBanner(canvas, lines.first, c, fill: const Color(0xEE3E2A1A));
      if (lines.length > 1) drawCenteredText(canvas, lines[1], c.translate(0, 50), size: 13, color: const Color(0xFFFFFFFF));
    }
  }

  void _spinBar(Canvas canvas, Gasing t, Offset at) {
    const w = 200.0;
    final r = Rect.fromCenter(center: at, width: w, height: 8);
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = const Color(0x33FFFFFF));
    final f = t.spinFrac;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, w * f, 8), const Radius.circular(4)), Paint()..color = f < 0.25 ? const Color(0xFFFF5252) : Color(t.stats.color));
  }

  void _top(Canvas canvas, Gasing t) {
    final g = game;
    final rad = t.stats.radius;
    var p = GasingGame.center + t.pos;
    // Wobble when tired.
    if (t.spinFrac < 0.3 && !t.out) p += Offset(sin(g.time * 30) * (0.3 - t.spinFrac) * 10, 0);
    final base = Color(t.stats.color);
    canvas.drawCircle(p.translate(3, 5), rad, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(p, rad, Paint()..color = Color.lerp(base, const Color(0xFF000000), 0.3)!);
    canvas.drawCircle(p, rad * 0.86, Paint()..color = base);
    // Painted bands, turning with the spin.
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(t.angle);
    for (var k = 0; k < 4; k++) {
      canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: rad * 0.62), k * pi / 2, pi / 4, true, Paint()..color = const Color(0xCCFFF3E0));
    }
    canvas.restore();
    canvas.drawCircle(p, rad * 0.28, Paint()..color = const Color(0xFF4E342E));
    canvas.drawCircle(p, rad * 0.12, Paint()..color = const Color(0xFFFFE082));
    if (t.out) canvas.drawCircle(p, rad, Paint()..color = const Color(0x88000000));
  }

  void _choose(Canvas canvas) {
    drawCenteredText(canvas, 'Gasing Battle', const Offset(0, -270), size: 32, color: const Color(0xFFFFE082));
    drawCenteredText(canvas, 'Choose your gasing', const Offset(0, -232), size: 16);
    for (var i = 0; i < 3; i++) {
      final type = GasingType.values[i];
      final s = GasingStats.of[type]!;
      final c = GasingGame.choiceAt(i);
      final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 340, height: 100), const Radius.circular(20));
      canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF5D3A1A));
      canvas.drawRRect(rr, Paint()
        ..color = Color(s.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
      _top(canvas, Gasing(type, c.translate(-120, 0) - GasingGame.center)..angle = game.time * 6..spin = 100);
      drawCenteredText(canvas, s.name, c.translate(30, -22), size: 22, color: Color(s.color));
      drawCenteredText(canvas, s.label, c.translate(30, 6), size: 13, color: const Color(0xDDFFFFFF), weight: FontWeight.w700);
      _stat(canvas, c.translate(-30, 32), 'ATK', s.attack / 1.45);
      _stat(canvas, c.translate(40, 32), 'DEF', s.defense / 1.45);
      _stat(canvas, c.translate(110, 32), 'SPIN', 3.6 / s.decay);
    }
    drawCenteredText(canvas, 'Beat 8 rivals, best of 3 rounds each.', const Offset(0, 250), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
  }

  void _stat(Canvas canvas, Offset at, String label, double f) {
    drawCenteredText(canvas, label, at.translate(-22, 0), size: 9, color: const Color(0xAAFFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(at.dx - 8, at.dy - 3, 34, 6), const Radius.circular(3)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(at.dx - 8, at.dy - 3, 34 * f.clamp(0.0, 1.0), 6), const Radius.circular(3)), Paint()..color = const Color(0xFFFFE082));
  }
}
