import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'potato_logic.dart';

enum PotatoPhase { menu, playing, boom, over }

/// Hot Potato: a pass-the-phone party game for 2–8 players.
class HotPotatoGame extends FlameGame with TapCallbacks, MiniGame<World> {
  HotPotatoGame({Random? rng}) : rng = rng ?? Random(), match = PotatoMatch(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double potatoRadius = 58;

  /// Seconds after a boom before a tap can start the next round.
  static const double boomPause = 1.4;
  static const double winnerTime = 2.4;

  static const List<Color> playerColors = [
    Color(0xFFFF6B6B),
    Color(0xFF4FC3F7),
    Color(0xFF66D17A),
    Color(0xFFFFC94A),
    Color(0xFFB98CFF),
    Color(0xFFFF8FCF),
    Color(0xFFFF9F43),
    Color(0xFF4DD6C1),
  ];

  final Random rng;
  final PotatoMatch match;
  final ValueNotifier<String> status = ValueNotifier('');

  PotatoPhase phase = PotatoPhase.menu;
  double phaseTime = 0;
  int playerCount = 4;

  Vector2 potatoAt = Vector2(0, 20);

  /// Time since the potato was last tapped or passed, for its bounce.
  double tapAge = 9;
  double passAge = 9;
  double _tickIn = 0;

  @override
  String get scoreKey => 'hot_potato';

  @override
  Color backgroundColor() => const Color(0xFF2A1B3D);

  String nameOf(int p) => 'Player ${p + 1}';
  Color colorOf(int p) => playerColors[p % playerColors.length];

  // Menu layout.
  static const Rect minusButton = Rect.fromLTWH(-150, -70, 70, 70);
  static const Rect plusButton = Rect.fromLTWH(80, -70, 70, 70);
  static const Rect startButton = Rect.fromLTWH(-110, 60, 220, 64);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(PotatoView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    _setPhase(PotatoPhase.menu);
  }

  void _setPhase(PotatoPhase p) {
    phase = p;
    phaseTime = 0;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = switch (phase) {
      PotatoPhase.menu => 'How many players?',
      PotatoPhase.playing => 'Round ${match.round} · ${match.aliveCount} left · ${match.passes} passes',
      PotatoPhase.boom => 'BOOM! ${nameOf(match.burnedPlayer!)} got burned',
      PotatoPhase.over => '${nameOf(match.winner ?? 0)} wins!',
    };
  }

  void changePlayers(int delta) {
    final n = (playerCount + delta).clamp(PotatoMatch.minPlayers, PotatoMatch.maxPlayers);
    if (n == playerCount) return;
    playerCount = n;
    sfx(Sfx.select);
    buzz();
  }

  void startMatch() {
    match.start(playerCount);
    score.value = 0;
    _beginRound();
  }

  void _beginRound() {
    _movePotato(center: true);
    _tickIn = 0;
    passAge = 0;
    sfx(Sfx.fuse, volume: 0.6);
    _setPhase(PotatoPhase.playing);
  }

  void _movePotato({bool center = false}) {
    if (center) {
      potatoAt = Vector2(0, 20);
      return;
    }
    // Jump somewhere new, not too close to where it was.
    for (var i = 0; i < 20; i++) {
      final next = Vector2(-130 + rng.nextDouble() * 260, -120 + rng.nextDouble() * 240);
      if (next.distanceTo(potatoAt) > 110) {
        potatoAt = next;
        return;
      }
    }
  }

  bool hitsPotato(Vector2 p) => p.distanceTo(potatoAt) <= potatoRadius + 14;

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused) return;
    final p = camera.globalToLocal(event.canvasPosition);
    switch (phase) {
      case PotatoPhase.menu:
        if (minusButton.contains(p.toOffset())) changePlayers(-1);
        if (plusButton.contains(p.toOffset())) changePlayers(1);
        if (startButton.contains(p.toOffset())) startMatch();
      case PotatoPhase.playing:
        if (hitsPotato(p)) tapPotato();
      case PotatoPhase.boom:
        if (phaseTime >= boomPause) nextRound();
      case PotatoPhase.over:
        break;
    }
  }

  /// The holder taps the potato.
  void tapPotato() {
    if (phase != PotatoPhase.playing) return;
    final from = match.holder;
    final passed = match.tap();
    tapAge = 0;
    if (passed) {
      addScore(1);
      passAge = 0;
      sfx(Sfx.whoosh);
      buzz(heavy: true);
      world.add(FloatingText('Pass to ${nameOf(match.holder)}!', at: potatoAt.clone(), color: colorOf(match.holder), fontSize: 22, rise: 40, life: 0.9));
      world.add(Burst(at: potatoAt.clone(), color: colorOf(from), count: 10, speed: 140, size: 4));
      _movePotato(center: true);
      _updateStatus();
    } else {
      sfx(Sfx.pop, volume: 0.7);
      buzz();
      _movePotato();
    }
  }

  void nextRound() {
    if (phase != PotatoPhase.boom) return;
    match.newRound(match.burnedPlayer!);
    _beginRound();
  }

  void _explode() {
    sfx(Sfx.explosion);
    shake(22);
    buzz(heavy: true);
    world.add(Burst(at: potatoAt.clone(), color: const Color(0xFFFF7A2F), count: 40, speed: 320, size: 7));
    world.add(Burst(at: potatoAt.clone(), color: const Color(0xFFFFD166), count: 24, speed: 220, size: 5));
    _setPhase(match.winner != null ? PotatoPhase.over : PotatoPhase.boom);
  }

  @override
  void update(double dt) {
    super.update(dt);
    phaseTime += dt;
    tapAge += dt;
    passAge += dt;
    if (isGameOver.value) return;
    switch (phase) {
      case PotatoPhase.playing:
        _tickIn -= dt;
        if (_tickIn <= 0) {
          _tickIn = match.tickGap;
          sfx(Sfx.tick, volume: 0.4 + 0.5 * match.heat);
        }
        if (match.burn(dt)) _explode();
      case PotatoPhase.over:
        if (phaseTime >= winnerTime) {
          sfx(Sfx.win);
          endGame();
        }
      case PotatoPhase.menu:
      case PotatoPhase.boom:
        break;
    }
  }
}

/// Draws the menu, the potato, the prompt and everyone's hearts.
class PotatoView extends Component with HasGameReference<HotPotatoGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    switch (g.phase) {
      case PotatoPhase.menu:
        _menu(canvas);
      case PotatoPhase.playing:
        _playing(canvas);
        _hearts(canvas);
      case PotatoPhase.boom:
        _boom(canvas);
        _hearts(canvas);
      case PotatoPhase.over:
        _over(canvas);
        _hearts(canvas);
    }
  }

  void _menu(Canvas canvas) {
    final g = game;
    _potato(canvas, const Offset(0, -220), 64, 0.2);
    _text(canvas, 'Hot Potato', const Offset(0, -120), 38, const Color(0xFFFFFFFF));
    _button(canvas, HotPotatoGame.minusButton, '−', g.playerCount > PotatoMatch.minPlayers);
    _button(canvas, HotPotatoGame.plusButton, '+', g.playerCount < PotatoMatch.maxPlayers);
    _text(canvas, '${g.playerCount}', HotPotatoGame.minusButton.center.translate(115, -4), 54, const Color(0xFFFFC94A));
    _text(canvas, 'players', HotPotatoGame.minusButton.center.translate(115, 34), 16, const Color(0xAAFFFFFF));
    _button(canvas, HotPotatoGame.startButton, 'Start', true, fill: const Color(0xFFFF7A2F));
    _text(canvas, 'Sit in a circle and pass the phone', const Offset(0, 170), 16, const Color(0xAAFFFFFF));
    _text(canvas, 'to the next player on your left.', const Offset(0, 194), 16, const Color(0xAAFFFFFF));
  }

  void _playing(Canvas canvas) {
    final g = game;
    final m = g.match;
    final color = g.colorOf(m.holder);
    // The background warms up as the fuse burns.
    final heat = m.heat;
    canvas.drawRect(
      const Rect.fromLTRB(-260, -420, 260, 420),
      Paint()..color = Color.lerp(const Color(0x00000000), const Color(0x66FF3B1F), heat * heat)!,
    );

    // Whose turn: slides in fresh on each pass.
    final slide = Curves.easeOutBack.transform((g.passAge / 0.35).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -300);
    canvas.scale(0.6 + 0.4 * slide);
    final banner = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 280, height: 58), const Radius.circular(29));
    canvas.drawRRect(banner, Paint()..color = color);
    _text(canvas, g.nameOf(m.holder), Offset.zero, 28, const Color(0xFF2A1B3D));
    canvas.restore();

    _text(canvas, m.prompt, const Offset(0, -232), 22, const Color(0xFFFFFFFF));

    // The potato shakes harder as it heats up.
    final jitter = heat * heat * 6;
    final wobble = Offset(sin(_time * 50) * jitter, cos(_time * 43) * jitter);
    final bounce = g.tapAge < 0.18 ? 1 - sin(g.tapAge / 0.18 * pi) * 0.15 : 1.0;
    _potato(canvas, g.potatoAt.toOffset() + wobble, HotPotatoGame.potatoRadius * bounce, heat);

    // Taps still needed, as dots under the potato.
    final dots = m.tapsNeeded;
    for (var i = 0; i < dots; i++) {
      final done = i < m.tapsNeeded - m.tapsLeft;
      final c = g.potatoAt.toOffset() + Offset((i - (dots - 1) / 2) * 20, HotPotatoGame.potatoRadius + 24);
      canvas.drawCircle(c, 6, Paint()..color = done ? color : const Color(0x55FFFFFF));
    }
  }

  void _boom(Canvas canvas) {
    final g = game;
    final p = g.match.burnedPlayer!;
    final pop = Curves.elasticOut.transform((g.phaseTime / 0.8).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -150);
    canvas.scale(pop);
    _text(canvas, 'BOOM!', Offset.zero, 72, const Color(0xFFFF7A2F));
    canvas.restore();
    _text(canvas, '${g.nameOf(p)} got burned!', const Offset(0, -60), 26, g.colorOf(p));
    final left = g.match.lives[p];
    _text(canvas, left == 0 ? 'Out of the game' : '$left ${left == 1 ? 'heart' : 'hearts'} left', const Offset(0, -24), 18, const Color(0xAAFFFFFF));
    _potato(canvas, const Offset(0, 90), 50, 1, burnt: true);
    if (g.phaseTime >= HotPotatoGame.boomPause) {
      final a = 0.5 + 0.5 * sin(_time * 4);
      _text(canvas, '${g.nameOf(g.match.burnedPlayer!)}, tap to start the next round', const Offset(0, 200), 17, Color.fromRGBO(255, 255, 255, 0.5 + 0.5 * a));
    }
  }

  void _over(Canvas canvas) {
    final g = game;
    final w = g.match.winner ?? 0;
    _text(canvas, 'BOOM!', const Offset(0, -220), 56, const Color(0xFFFF7A2F));
    final pop = Curves.easeOutBack.transform((g.phaseTime / 0.6).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -90);
    canvas.scale(pop);
    _text(canvas, '${g.nameOf(w)} wins!', Offset.zero, 40, g.colorOf(w));
    canvas.restore();
    _text(canvas, '${g.match.passes} passes in ${g.match.round} rounds', const Offset(0, -40), 18, const Color(0xAAFFFFFF));
  }

  /// Every player's hearts along the bottom; the holder's chip is lit.
  void _hearts(Canvas canvas) {
    final g = game;
    final m = g.match;
    final n = m.players;
    final perRow = n <= 4 ? n : (n + 1) ~/ 2;
    const w = 96.0, h = 50.0;
    for (var p = 0; p < n; p++) {
      final row = p ~/ perRow, col = p % perRow;
      final inRow = row == 0 ? perRow : n - perRow;
      final cx = (col - (inRow - 1) / 2) * (w + 6);
      final cy = 270 + row * (h + 8);
      final rect = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
      final holding = g.phase == PotatoPhase.playing && m.holder == p;
      final out = !m.alive(p);
      final color = g.colorOf(p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        Paint()..color = holding ? color.withValues(alpha: 0.35) : const Color(0x22FFFFFF),
      );
      if (holding) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(12)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = color,
        );
      }
      _text(canvas, 'P${p + 1}', Offset(cx, cy - 11), 14, out ? const Color(0x55FFFFFF) : color);
      for (var i = 0; i < PotatoMatch.startLives; i++) {
        _heart(canvas, Offset(cx + (i - 1) * 18, cy + 11), 6, i < m.lives[p] ? const Color(0xFFFF5470) : const Color(0x33FFFFFF));
      }
    }
  }

  void _potato(Canvas canvas, Offset c, double r, double heat, {bool burnt = false}) {
    final base = burnt ? const Color(0xFF3B2A22) : Color.lerp(const Color(0xFFC8925A), const Color(0xFFE5532D), heat)!;
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, r * 0.85), width: r * 1.6, height: r * 0.3), Paint()..color = const Color(0x33000000));
    if (!burnt && heat > 0.3) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: r * 2.6, height: r * 2.1),
        Paint()
          ..color = const Color(0xFFFF6A2B).withValues(alpha: (heat - 0.3) * 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35),
      );
    }
    final body = Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.7);
    canvas.drawOval(body, Paint()..color = base);
    // Eyes on the potato's skin.
    final spot = Paint()..color = Color.lerp(base, const Color(0xFF000000), 0.25)!;
    for (final (dx, dy, s) in const [(-0.5, -0.25, 0.09), (0.35, -0.4, 0.07), (0.55, 0.2, 0.08), (-0.2, 0.35, 0.06), (0.05, -0.05, 0.05)]) {
      canvas.drawCircle(c.translate(dx * r, dy * r), s * r, spot);
    }
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(-r * 0.4, -r * 0.45), width: r * 0.6, height: r * 0.28),
      Paint()..color = const Color(0x44FFFFFF),
    );
    // Steam once it's hot.
    if (!burnt && heat > 0.5) {
      final steam = Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = -1; i <= 1; i++) {
        final x = c.dx + i * r * 0.4;
        final rise = (_time * 1.5 + i * 0.3) % 1;
        final y = c.dy - r * 0.9 - rise * r * 0.6;
        final path = Path()
          ..moveTo(x, y + 12)
          ..quadraticBezierTo(x + 6, y + 6, x, y)
          ..quadraticBezierTo(x - 6, y - 6, x, y - 12);
        canvas.drawPath(path, steam..color = Color.fromRGBO(255, 255, 255, 0.5 * (1 - rise)));
      }
    }
  }

  void _button(Canvas canvas, Rect rect, String label, bool enabled, {Color? fill}) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(rr, Paint()..color = enabled ? (fill ?? const Color(0xFF4A3466)) : const Color(0xFF35264A));
    _text(canvas, label, rect.center, 30, enabled ? const Color(0xFFFFFFFF) : const Color(0x55FFFFFF));
  }

  void _heart(Canvas canvas, Offset c, double s, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(c.dx - s * 1.6, c.dy - s * 0.2, c.dx - s * 0.7, c.dy - s * 1.3, c.dx, c.dy - s * 0.45)
      ..cubicTo(c.dx + s * 0.7, c.dy - s * 1.3, c.dx + s * 1.6, c.dy - s * 0.2, c.dx, c.dy + s);
    canvas.drawPath(path, Paint()..color = color);
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 380);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
