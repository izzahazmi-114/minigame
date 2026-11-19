import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/dice.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'snakes_logic.dart';

enum SnakesPhase { waitRoll, rolling, moving, done }

/// Snakes and Ladders: race two computer players to square 100.
class SnakesLaddersGame extends FlameGame with TapCallbacks, MiniGame<World> {
  SnakesLaddersGame({Random? rng}) : _rng = rng ?? Random(), board = SnakesLadders(players: 3, rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 38;
  static final Vector2 origin = Vector2(-cell * 5, -20 - cell * 5);
  static final Vector2 diePos = Vector2(0, origin.y + cell * 10 + 92);

  static const List<Color> colours = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047)];
  static const List<String> names = ['You', 'Blue', 'Green'];
  static const double stepTime = 0.16;
  static const double slideTime = 0.6;

  final Random _rng;
  final SnakesLadders board;
  final ValueNotifier<String> status = ValueNotifier('');

  SnakesPhase phase = SnakesPhase.waitRoll;
  double _timer = 0;
  int dieFace = 1;
  int ladders = 0;
  String banner = '';

  /// The piece being animated: who, and the squares it passes through.
  int? movingPlayer;
  List<int> hops = [];
  int? slideTo;
  double _moveTime = 0;
  SnakesTurn? _turn;

  @override
  String get scoreKey => 'snakes_ladders';

  @override
  Color backgroundColor() => const Color(0xFF203A43);

  /// World position of square [n]; 0 is the start, just below square 1.
  static Vector2 squareCenter(int n) {
    if (n <= 0) return origin + Vector2(cell * 0.5, cell * 10.6);
    final (c, r) = SnakesLadders.cellOf(n);
    return origin + Vector2((c + 0.5) * cell, (r + 0.5) * cell);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SnakesView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    board.reset();
    phase = SnakesPhase.waitRoll;
    _timer = 0;
    ladders = 0;
    banner = '';
    movingPlayer = null;
    _announce();
  }

  void _announce() {
    status.value = board.current == 0 ? 'Your turn: tap to roll' : '${names[board.current]} is rolling…';
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value) return;
    if (phase == SnakesPhase.waitRoll && board.current == 0) _startRoll();
  }

  void _startRoll() {
    phase = SnakesPhase.rolling;
    _timer = 0;
    buzz();
    sfx(Sfx.dice);
  }

  void _move() {
    final t = board.takeTurn();
    _turn = t;
    dieFace = t.roll;
    movingPlayer = t.player;
    hops = [];
    var p = t.from;
    var dir = 1;
    for (var i = 0; i < t.roll; i++) {
      if (p == 100) dir = -1;
      p += dir;
      hops.add(p);
    }
    slideTo = t.end != t.landed ? t.end : null;
    _moveTime = 0;
    phase = SnakesPhase.moving;
    if (t.player == 0) status.value = 'You rolled ${t.roll}';
  }

  /// Where the moving piece is right now.
  Vector2 get movingPosition {
    final t = _turn!;
    final hopTotal = hops.length * stepTime;
    if (_moveTime < hopTotal) {
      final i = min((_moveTime / stepTime).floor(), hops.length - 1);
      final f = (_moveTime - i * stepTime) / stepTime;
      final a = squareCenter(i == 0 ? t.from : hops[i - 1]), b = squareCenter(hops[i]);
      return a + (b - a) * f - Vector2(0, sin(f * pi) * 12);
    }
    final end = slideTo;
    if (end == null) return squareCenter(t.landed);
    final f = Curves.easeInOut.transform(((_moveTime - hopTotal) / slideTime).clamp(0.0, 1.0));
    final a = squareCenter(t.landed), b = squareCenter(end);
    return a + (b - a) * f;
  }

  double get _moveDuration => hops.length * stepTime + (slideTo != null ? slideTime : 0);

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    _timer += dt;

    switch (phase) {
      case SnakesPhase.waitRoll:
        if (board.current != 0 && _timer > 0.5) _startRoll();
      case SnakesPhase.rolling:
        if ((_timer * 14).floor() != ((_timer - dt) * 14).floor()) dieFace = _rng.nextInt(6) + 1;
        if (_timer > 0.5) _move();
      case SnakesPhase.moving:
        final before = _moveTime;
        _moveTime += dt;
        final hopTotal = hops.length * stepTime;
        if (before < hopTotal && _moveTime >= hopTotal) _landed();
        if (_moveTime >= _moveDuration) _finishMove();
      case SnakesPhase.done:
        if (_timer > 1.8) endGame();
    }
  }

  void _landed() {
    final t = _turn!;
    final at = squareCenter(t.landed);
    if (t.climbed) {
      sfx(Sfx.powerup);
      world.add(Burst(at: at, color: const Color(0xFFFFD447), count: 12, speed: 120));
      if (t.player == 0) {
        ladders++;
        addScore(10);
        buzz();
        world.add(FloatingText('Ladder! +10', at: at - Vector2(0, 24), color: const Color(0xFFFFD447)));
      }
    } else if (t.slid) {
      sfx(Sfx.whoosh);
      world.add(Burst(at: at, color: const Color(0xFF8BC34A), count: 12, speed: 120));
      if (t.player == 0) {
        shake(6);
        world.add(FloatingText('Snake!', at: at - Vector2(0, 24), color: const Color(0xFFFF8A80)));
      }
    }
  }

  void _finishMove() {
    movingPlayer = null;
    final w = board.winner;
    if (w != null) {
      phase = SnakesPhase.done;
      _timer = 0;
      if (w == 0) {
        final bonus = max(50, 300 - 5 * board.rolls);
        addScore(bonus);
        sfx(Sfx.win);
        banner = 'You win!';
        world.add(FloatingText('+$bonus', at: Vector2(0, 40), color: const Color(0xFFFFD447), fontSize: 32, rise: 60, life: 1.4));
      } else {
        banner = '${names[w]} wins';
        sfx(Sfx.lose);
      }
      status.value = banner;
      return;
    }
    phase = SnakesPhase.waitRoll;
    _timer = 0;
    _announce();
  }
}

class SnakesView extends Component with HasGameReference<SnakesLaddersGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  static const _tiles = [Color(0xFFFFF3C4), Color(0xFFFFD9A0), Color(0xFFCDEBC5), Color(0xFFBFE3F2), Color(0xFFF7C6D9)];

  @override
  void render(Canvas canvas) {
    final g = game;
    const c = SnakesLaddersGame.cell;
    final o = SnakesLaddersGame.origin;
    final rect = Rect.fromLTWH(o.x, o.y, c * 10, c * 10);

    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(10), const Radius.circular(12)), Paint()..color = const Color(0xFF6D4C41));
    for (var n = 1; n <= 100; n++) {
      final (col, row) = SnakesLadders.cellOf(n);
      final r = Rect.fromLTWH(o.x + col * c, o.y + row * c, c, c);
      canvas.drawRect(r, Paint()..color = _tiles[(col + row * 3) % _tiles.length]);
      final tp = TextPainter(
        text: TextSpan(text: '$n', style: const TextStyle(color: Color(0x995D4037), fontSize: 9, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, r.topLeft + const Offset(3, 2));
    }
    drawCenteredText(canvas, '★', SnakesLaddersGame.squareCenter(100).toOffset().translate(0, 4), color: const Color(0xFFE0A100), size: 20);

    for (final e in SnakesLadders.ladders.entries) {
      _ladder(canvas, SnakesLaddersGame.squareCenter(e.key).toOffset(), SnakesLaddersGame.squareCenter(e.value).toOffset());
    }
    var i = 0;
    for (final e in SnakesLadders.snakes.entries) {
      _snake(canvas, SnakesLaddersGame.squareCenter(e.key).toOffset(), SnakesLaddersGame.squareCenter(e.value).toOffset(), i++);
    }

    // Pieces, fanned out when they share a square.
    final groups = <int, List<int>>{};
    for (var p = 0; p < g.board.players; p++) {
      if (p == g.movingPlayer) continue;
      groups.putIfAbsent(g.board.positions[p], () => []).add(p);
    }
    for (final e in groups.entries) {
      for (var k = 0; k < e.value.length; k++) {
        final at = SnakesLaddersGame.squareCenter(e.key).toOffset();
        final spread = e.key == 0 ? 26.0 : 9.0;
        _piece(canvas, at.translate((k - (e.value.length - 1) / 2) * spread, 0), e.value[k]);
      }
    }
    final m = g.movingPlayer;
    if (m != null) _piece(canvas, g.movingPosition.toOffset(), m);

    _die(canvas, g);

    // Where everyone is.
    for (var p = 0; p < g.board.players; p++) {
      final at = Offset(-130 + p * 130.0, rect.top - 26);
      canvas.drawCircle(at.translate(-34, 0), 7, Paint()..color = SnakesLaddersGame.colours[p]);
      drawCenteredText(canvas, '${SnakesLaddersGame.names[p]} ${g.board.positions[p]}', at.translate(6, 0),
          color: p == g.board.current ? const Color(0xFFFFFFFF) : const Color(0x99FFFFFF), size: 14);
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, rect.center);
  }

  void _ladder(Canvas canvas, Offset a, Offset b) {
    final d = b - a;
    final len = d.distance;
    final n = Offset(-d.dy / len, d.dx / len) * 8;
    final rail = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final shadow = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 4;
    canvas.drawLine(a + n + const Offset(2, 3), b + n + const Offset(2, 3), shadow);
    canvas.drawLine(a - n + const Offset(2, 3), b - n + const Offset(2, 3), shadow);
    final rung = Paint()
      ..color = const Color(0xFFBCAAA4)
      ..strokeWidth = 3;
    final steps = (len / 14).floor();
    for (var i = 1; i < steps; i++) {
      final p = a + d * (i / steps);
      canvas.drawLine(p + n, p - n, rung);
    }
    canvas.drawLine(a + n, b + n, rail);
    canvas.drawLine(a - n, b - n, rail);
  }

  static const _snakeColours = [Color(0xFF7CB342), Color(0xFF26A69A), Color(0xFFAB47BC), Color(0xFFEF6C00), Color(0xFF5C6BC0)];

  void _snake(Canvas canvas, Offset head, Offset tail, int index) {
    final d = tail - head;
    final len = d.distance;
    final n = Offset(-d.dy / len, d.dx / len);
    final waves = max(1.5, len / 70);
    final path = Path()..moveTo(head.dx, head.dy);
    const segments = 30;
    for (var i = 1; i <= segments; i++) {
      final f = i / segments;
      final wiggle = sin(f * waves * 2 * pi + _time * 1.5) * 10 * (1 - f * 0.5);
      final p = head + d * f + n * wiggle;
      path.lineTo(p.dx, p.dy);
    }
    final colour = _snakeColours[index % _snakeColours.length];
    canvas.drawPath(path, Paint()
      ..color = const Color(0x33000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(path, Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(path, Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(head, 9, Paint()..color = colour);
    final dir = d / len;
    final side = Offset(-dir.dy, dir.dx);
    for (final s in [-1.0, 1.0]) {
      final eye = head - dir * 2 + side * 4 * s;
      canvas.drawCircle(eye, 2.6, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(eye, 1.3, Paint()..color = const Color(0xFF000000));
    }
    final tongue = head - dir * 9;
    canvas.drawLine(head - dir * 7, tongue - dir * (2 + sin(_time * 8) * 2), Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = 2);
  }

  void _piece(Canvas canvas, Offset p, int player) {
    const r = 10.0;
    canvas.drawOval(Rect.fromCenter(center: p.translate(0, 9), width: 20, height: 7), Paint()..color = const Color(0x55000000));
    canvas.drawCircle(p, r, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(p, r - 2.5, Paint()..color = SnakesLaddersGame.colours[player]);
    canvas.drawCircle(p.translate(-3, -3), 2.5, Paint()..color = const Color(0x88FFFFFF));
  }

  void _die(Canvas canvas, SnakesLaddersGame g) {
    final p = SnakesLaddersGame.diePos.toOffset();
    final rolling = g.phase == SnakesPhase.rolling;
    final waiting = g.phase == SnakesPhase.waitRoll && g.board.current == 0;
    final size = 58.0 + (waiting ? sin(_time * 6) * 3 : 0);
    drawDie(canvas, p, size, g.dieFace, border: SnakesLaddersGame.colours[g.movingPlayer ?? g.board.current], angle: rolling ? sin(_time * 40) * 0.25 : 0);
  }
}
