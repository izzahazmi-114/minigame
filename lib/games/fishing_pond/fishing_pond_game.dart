import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'fishing_logic.dart';

/// Fishing Pond: cast, hook and reel in as many fish as you can by sunset.
class FishingPondGame extends FlameGame with MiniGame<World> {
  FishingPondGame({Random? rng}) : pond = FishingPond(rng: rng), _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static final Vector2 rodTip = Vector2(0, 200);
  static const double cardTime = 1.8;

  final FishingPond pond;
  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  Vector2 bobber = Vector2.zero();
  Vector2 _castFrom = Vector2.zero();
  Vector2 _castTo = Vector2.zero();

  /// The most recent catch, shown on a card for a moment.
  Landed? lastCatch;
  double cardAge = 99;
  final List<Landed> catches = [];
  int _shownSeconds = -1;

  @override
  String get scoreKey => 'fishing_pond';

  @override
  Color backgroundColor() => const Color(0xFF5DA35A);

  Landed? get bestCatch => catches.isEmpty ? null : catches.reduce((a, b) => a.points >= b.points ? a : b);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(PondView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    pond.newGame();
    catches.clear();
    lastCatch = null;
    cardAge = 99;
    bobber = rodTip.clone();
    _shownSeconds = -1;
    _updateStatus();
  }

  void _updateStatus() {
    final s = pond.timeLeft.ceil();
    if (s == _shownSeconds) return;
    _shownSeconds = s;
    status.value = 'Time ${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')} · Fish ${pond.caught}';
  }

  @override
  void onPress() {
    if (isGameOver.value || paused) return;
    _handle(pond.press());
  }

  @override
  void onRelease() {
    if (isGameOver.value) return;
    _handle(pond.release());
  }

  @override
  void update(double dt) {
    super.update(dt);
    cardAge += dt;
    if (isGameOver.value) return;
    _handle(pond.step(min(dt, 1 / 30)));
    _moveBobber();
    _updateStatus();
  }

  void _moveBobber() {
    switch (pond.phase) {
      case FishPhase.ready || FishPhase.charging:
        bobber = rodTip.clone();
      case FishPhase.casting:
        final t = (pond.phaseTime / FishingPond.castTime).clamp(0.0, 1.0);
        bobber = _castFrom + (_castTo - _castFrom) * t;
      case FishPhase.reeling:
        // The fish is dragged from where it bit toward the jetty.
        final base = _castTo + (rodTip - _castTo) * (pond.progress * 0.85);
        final sway = sin(pond.phaseTime * 6) * 18 * pond.pull;
        bobber = base + Vector2(sway, 0);
      case FishPhase.waiting || FishPhase.bite:
        break;
    }
  }

  void _handle(List<FishEvent> events) {
    for (final e in events) {
      switch (e) {
        case CastOut(:final distance):
          _castFrom = rodTip.clone();
          _castTo = Vector2((_rng.nextDouble() - 0.5) * 120, 170 - distance * 400);
          buzz();
          sfx(Sfx.swing);
        case Bite():
          buzz(heavy: true);
          sfx(Sfx.splash, volume: 0.6);
          world.add(Burst(at: bobber.clone(), color: const Color(0xFFDFF4FF), count: 14, speed: 120));
        case Hooked():
          sfx(Sfx.select);
          world.add(FloatingText('Hooked!', at: bobber - Vector2(0, 30), color: const Color(0xFFFFE14C), fontSize: 24));
        case TooEarly():
          sfx(Sfx.error, volume: 0.5);
          world.add(FloatingText('Too early!', at: bobber - Vector2(0, 30), color: const Color(0xFFFFFFFF), fontSize: 20));
        case MissedBite():
          sfx(Sfx.error, volume: 0.5);
          world.add(FloatingText('Too slow!', at: bobber - Vector2(0, 30), color: const Color(0xFFFFFFFF), fontSize: 20));
        case Landed(:final points):
          addScore(points);
          catches.add(e);
          lastCatch = e;
          cardAge = 0;
          buzz(heavy: true);
          sfx(Sfx.success);
          world.add(Burst(at: rodTip - Vector2(0, 20), color: const Color(0xFFDFF4FF), count: 20, speed: 160));
        case Snapped():
          sfx(Sfx.crash, volume: 0.6);
          shake(8);
          buzz(heavy: true);
          world.add(FloatingText('Line snapped!', at: bobber - Vector2(0, 30), color: const Color(0xFFFF6B6B), fontSize: 24));
        case GotAway():
          sfx(Sfx.splash, volume: 0.5);
          world.add(FloatingText('It got away…', at: bobber - Vector2(0, 30), color: const Color(0xFFFFFFFF), fontSize: 22));
        case TimeUp():
          endGame();
      }
    }
  }
}

/// Paints a fish (or prawn) seen from the side, nose to the left, about
/// [length] long.
void drawFish(Canvas canvas, Species s, Offset c, double length) {
  final k = length / 100;
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(k);
  if (s == Species.udangGalah) {
    // Giant freshwater prawn: orange segments and long blue claws.
    final shell = Paint()..color = const Color(0xFFFF8A50);
    for (var i = 0; i < 5; i++) {
      canvas.drawOval(Rect.fromCenter(center: Offset(-10.0 + i * 12, -2.0 + i * 2), width: 22, height: 26 - i * 3.0), shell);
    }
    canvas.drawPath(Path()
      ..moveTo(50, 8)
      ..lineTo(64, -2)
      ..lineTo(64, 18)
      ..close(), shell);
    final claw = Paint()
      ..color = const Color(0xFF2E6FD8)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-18, 4), const Offset(-62, -14), claw);
    canvas.drawLine(const Offset(-18, 8), const Offset(-58, 10), claw);
    canvas.drawLine(const Offset(-20, -6), const Offset(-48, -34), Paint()
      ..color = const Color(0xFFFF8A50)
      ..strokeWidth = 1.5);
    canvas.drawCircle(const Offset(-16, -8), 3, Paint()..color = const Color(0xFF111111));
    canvas.restore();
    return;
  }
  final (body, belly, fin) = switch (s) {
    Species.tilapia => (const Color(0xFF7D8FA6), const Color(0xFFC9D3DE), const Color(0xFF5E6E85)),
    Species.keli => (const Color(0xFF4E3B2E), const Color(0xFF8C7462), const Color(0xFF3A2B20)),
    Species.haruan => (const Color(0xFF3F5B3A), const Color(0xFF9DB08A), const Color(0xFF2E4429)),
    Species.kelah => (const Color(0xFFB0B8C0), const Color(0xFFE8ECEF), const Color(0xFFE5604F)),
    Species.arowana => (const Color(0xFFE8B730), const Color(0xFFFFE89A), const Color(0xFFD48A1E)),
    Species.udangGalah => (const Color(0xFFFF8A50), const Color(0xFFFF8A50), const Color(0xFFFF8A50)),
  };
  final long = s == Species.haruan || s == Species.arowana || s == Species.keli;
  final h = long ? 30.0 : 42.0;
  // Tail and fins.
  canvas.drawPath(Path()
    ..moveTo(36, 0)
    ..lineTo(56, -18)
    ..lineTo(52, 0)
    ..lineTo(56, 18)
    ..close(), Paint()..color = fin);
  canvas.drawPath(Path()
    ..moveTo(-8, -h / 2 + 2)
    ..quadraticBezierTo(10, -h / 2 - 14, 28, -h / 2 + 6)
    ..close(), Paint()..color = fin);
  final rect = Rect.fromCenter(center: Offset.zero, width: 84, height: h);
  canvas.drawOval(rect, Paint()..color = body);
  canvas.drawOval(Rect.fromLTWH(rect.left + 8, 0, rect.width - 16, h / 2 - 2), Paint()..color = belly);
  if (s == Species.haruan) {
    for (var x = -20.0; x < 30; x += 12) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, -4), width: 8, height: 12), Paint()..color = const Color(0xFF243520));
    }
  }
  if (s == Species.arowana || s == Species.kelah) {
    // Big scales.
    final scale = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var x = -22.0; x < 32; x += 9) {
      for (var y = -8.0; y <= 6; y += 8) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 5), -pi / 2, pi, false, scale);
      }
    }
  }
  if (s == Species.keli) {
    final whisker = Paint()
      ..color = const Color(0xFF3A2B20)
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(-40, 4), const Offset(-58, 14), whisker);
    canvas.drawLine(const Offset(-40, 2), const Offset(-60, -2), whisker);
  }
  canvas.drawCircle(const Offset(-28, -4), 5, Paint()..color = const Color(0xFFFFFFFF));
  canvas.drawCircle(const Offset(-29, -4), 2.6, Paint()..color = const Color(0xFF111111));
  canvas.restore();
}

/// Draws the pond, the angler, the float, the line and the catch card.
class PondView extends Component with HasGameReference<FishingPondGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  static final Path _water = () {
    final p = Path();
    for (var a = 0.0; a <= pi * 2 + 0.01; a += 0.1) {
      final r = 1 + sin(a * 3) * 0.05 + cos(a * 5) * 0.03;
      final x = cos(a) * 200 * r;
      final y = -40 + sin(a) * 290 * r;
      a == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }();

  @override
  void render(Canvas canvas) {
    final g = game;
    final pond = g.pond;
    final view = g.camera.visibleWorldRect;

    _drawBanks(canvas, view);
    _drawWater(canvas);
    _drawJetty(canvas);

    // Line from the rod tip to the float.
    if (pond.phase != FishPhase.ready && pond.phase != FishPhase.charging) {
      final tight = pond.phase == FishPhase.reeling ? pond.tension : 0.0;
      final from = FishingPondGame.rodTip.toOffset();
      final to = g.bobber.toOffset();
      final sag = (1 - tight) * 30;
      final mid = Offset((from.dx + to.dx) / 2 + sag, (from.dy + to.dy) / 2);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy),
        Paint()
          ..color = Color.lerp(const Color(0xCCFFFFFF), const Color(0xFFFF5252), tight)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    _drawBobber(canvas, pond, g.bobber.toOffset());
    _drawAngler(canvas, pond);
    if (pond.phase == FishPhase.charging) _drawCharge(canvas, pond);
    if (pond.phase == FishPhase.reeling) _drawTension(canvas, pond);
    if (pond.phase == FishPhase.ready && !pond.sessionOver && g.cardAge > FishingPondGame.cardTime) {
      _text(canvas, 'Hold to cast', const Offset(0, 120), 18, const Color(0xEEFFFFFF));
    }

    // Sunset glow as time runs out.
    final dusk = (1 - pond.timeLeft / 30).clamp(0.0, 1.0);
    if (dusk > 0) {
      canvas.drawRect(view, Paint()..color = Color.lerp(const Color(0x00FF8A3D), const Color(0x55E0602A), dusk)!);
    }

    _drawCard(canvas);
  }

  void _drawBanks(Canvas canvas, Rect view) {
    canvas.drawRect(view, Paint()..color = const Color(0xFF6FB35C));
    final rng = Random(11);
    final tuft = Paint()..color = const Color(0xFF4F9A45);
    for (var i = 0; i < 70; i++) {
      final p = Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * view.height);
      canvas.drawCircle(p, 3 + rng.nextDouble() * 4, tuft);
    }
    // Reeds swaying at the water's edge.
    final reed = Paint()
      ..color = const Color(0xFF3D7A35)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final (x, y) in const [(-185.0, -150.0), (-195.0, -120.0), (180.0, 20.0), (190.0, 50.0), (-170.0, 160.0), (175.0, -250.0)]) {
      for (var k = 0; k < 4; k++) {
        final sway = sin(_time * 1.5 + x + k) * 4;
        canvas.drawLine(Offset(x + k * 5, y), Offset(x + k * 5 + sway, y - 30 - k * 4), reed);
      }
      canvas.drawOval(Rect.fromCenter(center: Offset(x + 8, y - 36), width: 5, height: 12), Paint()..color = const Color(0xFF7A5230));
    }
  }

  void _drawWater(Canvas canvas) {
    canvas.drawPath(_water.shift(const Offset(0, 6)), Paint()..color = const Color(0xFF3F7A3A));
    canvas.drawPath(
      _water,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF4FA3C7), Color(0xFF2F7A9E)],
        ).createShader(const Rect.fromLTRB(-200, -330, 200, 250)),
    );
    canvas.save();
    canvas.clipPath(_water);
    // Gentle ripples.
    final ripple = Paint()
      ..color = const Color(0x22FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 8; i++) {
      final y = -300 + i * 70.0 + sin(_time + i) * 6;
      canvas.drawPath(Path()
        ..moveTo(-200, y)
        ..quadraticBezierTo(-100, y - 6, 0, y)
        ..quadraticBezierTo(100, y + 6, 200, y), ripple);
    }
    // Fish shadows cruising about.
    for (var i = 0; i < 4; i++) {
      final a = _time * (0.25 + i * 0.07) + i * 1.7;
      final p = Offset(cos(a) * (60 + i * 30), -60 + sin(a * 1.3) * (90 + i * 25));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + pi / 2);
      canvas.drawOval(const Rect.fromLTWH(-6, -16, 12, 32), Paint()..color = const Color(0x33103040));
      canvas.drawPath(Path()
        ..moveTo(0, 14)
        ..lineTo(-6, 24)
        ..lineTo(6, 24)
        ..close(), Paint()..color = const Color(0x33103040));
      canvas.restore();
    }
    // Lily pads and lotus flowers.
    for (final (x, y, r) in const [(-120.0, -220.0, 22.0), (130.0, -170.0, 18.0), (-140.0, 40.0, 20.0), (120.0, 90.0, 16.0), (40.0, -280.0, 14.0)]) {
      final bob = sin(_time * 1.2 + x) * 1.5;
      final pad = Path()
        ..moveTo(x, y + bob)
        ..arcTo(Rect.fromCircle(center: Offset(x, y + bob), radius: r), 0.3, pi * 2 - 0.6, false)
        ..close();
      canvas.drawPath(pad, Paint()..color = const Color(0xFF5FAF4A));
      if (r > 18) {
        for (var k = 0; k < 6; k++) {
          final a = k * pi / 3;
          canvas.drawOval(
            Rect.fromCenter(center: Offset(x + cos(a) * 5 - 4, y + bob + sin(a) * 5 - 4), width: 9, height: 9),
            Paint()..color = const Color(0xFFFFB6D0),
          );
        }
        canvas.drawCircle(Offset(x - 4, y + bob - 4), 3, Paint()..color = const Color(0xFFFFE14C));
      }
    }
    canvas.restore();
  }

  void _drawJetty(Canvas canvas) {
    final jetty = Rect.fromLTRB(-45, 205, 45, 400);
    canvas.drawRect(jetty.shift(const Offset(0, 6)), Paint()..color = const Color(0x44000000));
    canvas.drawRect(jetty, Paint()..color = const Color(0xFFA9773F));
    final plank = Paint()
      ..color = const Color(0xFF7A5028)
      ..strokeWidth = 2;
    for (var y = jetty.top; y < jetty.bottom; y += 18) {
      canvas.drawLine(Offset(jetty.left, y), Offset(jetty.right, y), plank);
    }
  }

  void _drawAngler(Canvas canvas, FishingPond pond) {
    const p = Offset(0, 250);
    // Rod: bends when a fish pulls.
    final bend = pond.phase == FishPhase.reeling ? pond.tension * 22 : 0.0;
    final tip = FishingPondGame.rodTip.toOffset();
    canvas.drawPath(
      Path()
        ..moveTo(p.dx + 10, p.dy - 4)
        ..quadraticBezierTo(p.dx + 6 + bend, (p.dy + tip.dy) / 2, tip.dx + bend * 0.6, tip.dy),
      Paint()
        ..color = const Color(0xFF5A3A1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Shirt, arms, then a wide straw hat seen from above.
    canvas.drawOval(Rect.fromCenter(center: p.translate(0, 12), width: 46, height: 30), Paint()..color = const Color(0xFF2E86DE));
    canvas.drawCircle(p, 24, Paint()..color = const Color(0xFFE6C27A));
    final weave = Paint()
      ..color = const Color(0xFFC9A04F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(p, 18, weave);
    canvas.drawCircle(p, 11, weave);
    canvas.drawCircle(p, 5, Paint()..color = const Color(0xFFC9A04F));
  }

  void _drawBobber(Canvas canvas, FishingPond pond, Offset b) {
    if (pond.phase == FishPhase.ready || pond.phase == FishPhase.charging) return;
    var scale = 1.0;
    if (pond.phase == FishPhase.casting) {
      // Rises and falls through the air.
      final t = (pond.phaseTime / FishingPond.castTime).clamp(0.0, 1.0);
      scale = 1 + sin(t * pi) * 0.8;
    }
    if (pond.phase == FishPhase.waiting && pond.nibble > 0) scale = 0.75;
    if (pond.phase == FishPhase.bite) scale = 0.45 + sin(_time * 30).abs() * 0.15;

    final onWater = pond.phase != FishPhase.casting;
    if (onWater) {
      // Ripple rings.
      final ring = Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (var i = 0; i < 2; i++) {
        final t = (_time * 0.8 + i * 0.5) % 1;
        canvas.drawCircle(b, 8 + t * 22, ring..color = Color.fromRGBO(255, 255, 255, 0.4 * (1 - t)));
      }
    }
    if (pond.phase == FishPhase.reeling) {
      // The hooked fish thrashing at the surface.
      final splash = Paint()..color = const Color(0x88FFFFFF);
      for (var i = 0; i < 5; i++) {
        final a = _time * 9 + i * 1.3;
        canvas.drawCircle(b + Offset(cos(a) * 14, sin(a) * 8), 3 + pond.pull * 3, splash);
      }
      return;
    }
    canvas.drawCircle(b, 8 * scale, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawArc(Rect.fromCircle(center: b, radius: 8 * scale), pi, pi, true, Paint()..color = const Color(0xFFE53935));
    if (pond.phase == FishPhase.bite) {
      _text(canvas, '!', b.translate(0, -30), 34, const Color(0xFFFFE14C));
    }
  }

  void _drawCharge(Canvas canvas, FishingPond pond) {
    // Power arc around the angler plus a marker where the float will land.
    const c = Offset(0, 250);
    final power = pond.charge;
    canvas.drawArc(Rect.fromCircle(center: c, radius: 44), pi * 1.15, pi * 0.7, false, Paint()
      ..color = const Color(0x55000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
    canvas.drawArc(Rect.fromCircle(center: c, radius: 44), pi * 1.15, pi * 0.7 * power, false, Paint()
      ..color = Color.lerp(const Color(0xFF7FE07F), const Color(0xFFFFB300), power)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
    final y = 170 - (0.15 + power * 0.85) * 400;
    canvas.drawCircle(Offset(0, y), 12, Paint()
      ..color = const Color(0xAAFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(Offset(0, y), 3, Paint()..color = const Color(0xAAFFFFFF));
    if (power > 0.75) _text(canvas, 'Rare fish out here!', Offset(0, y - 24), 13, const Color(0xFFFFE14C));
  }

  void _drawTension(Canvas canvas, FishingPond pond) {
    final rect = Rect.fromLTWH(170, -170, 18, 260);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(4), const Radius.circular(10)), Paint()..color = const Color(0x88000000));
    double yOf(double v) => rect.bottom - rect.height * v;
    canvas.drawRect(Rect.fromLTRB(rect.left, yOf(1), rect.right, yOf(FishingPond.safeHigh)), Paint()..color = const Color(0xAAE5404F));
    canvas.drawRect(Rect.fromLTRB(rect.left, yOf(FishingPond.safeHigh), rect.right, yOf(FishingPond.safeLow)), Paint()..color = const Color(0xAA3FBF6A));
    canvas.drawRect(Rect.fromLTRB(rect.left, yOf(FishingPond.safeLow), rect.right, rect.bottom), Paint()..color = const Color(0x66FFFFFF));
    final y = yOf(pond.tension.clamp(0.0, 1.0));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(rect.center.dx, y), width: 32, height: 9), const Radius.circular(4)),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _text(canvas, 'LINE', Offset(rect.center.dx, rect.top - 18), 12, const Color(0xFFFFFFFF));

    // Reel-in progress across the bottom of the pond.
    final bar = Rect.fromLTWH(-120, 160, 240, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar.inflate(3), const Radius.circular(8)), Paint()..color = const Color(0x88000000));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * pond.progress, bar.height), const Radius.circular(6)),
      Paint()..color = const Color(0xFFFFE14C),
    );
    if (pond.phaseTime < 1.5) _text(canvas, 'Hold to reel · keep it green', const Offset(0, 136), 14, const Color(0xFFFFFFFF));
  }

  void _drawCard(Canvas canvas) {
    final g = game;
    final c = g.lastCatch;
    if (c == null || g.cardAge > FishingPondGame.cardTime) return;
    final pop = Curves.easeOutBack.transform((g.cardAge / 0.3).clamp(0.0, 1.0));
    final fade = g.cardAge > FishingPondGame.cardTime - 0.3 ? (FishingPondGame.cardTime - g.cardAge) / 0.3 : 1.0;
    canvas.save();
    canvas.translate(0, -60);
    canvas.scale(pop);
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade.clamp(0.0, 1.0)));
    final card = RRect.fromRectAndRadius(const Rect.fromLTWH(-130, -90, 260, 180), const Radius.circular(20));
    canvas.drawRRect(card.shift(const Offset(0, 6)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(card, Paint()..color = const Color(0xFFFFF8E7));
    final rare = c.species.index >= Species.kelah.index;
    if (rare) {
      canvas.drawRRect(card.deflate(4), Paint()
        ..color = const Color(0xFFE8B730)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    drawFish(canvas, c.species, const Offset(0, -20), 120);
    _text(canvas, c.species.label, const Offset(0, 36), 22, const Color(0xFF2B3A4A));
    _text(canvas, '${c.kilos} kg  ·  +${c.points}', const Offset(0, 64), 16, rare ? const Color(0xFFC08A10) : const Color(0xFF5A6B7A));
    canvas.restore();
    canvas.restore();
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          shadows: color.computeLuminance() > 0.5 ? const [Shadow(color: Color(0x88000000), blurRadius: 4)] : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
