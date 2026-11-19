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
import 'ludo_logic.dart';

enum LudoPhase { waitRoll, rolling, choose, moving, passing, done }

/// A token hopping along its route.
class LudoHop {
  LudoHop(this.colour, this.token, this.points);

  final int colour;
  final int token;

  /// Where the token starts, then each square it hops onto.
  final List<Vector2> points;
  double t = 0;
  static const double stepTime = 0.13;
  double get duration => stepTime * (points.length - 1);

  /// The token's position now, with a little hop between squares.
  Vector2 get position {
    final steps = points.length - 1;
    final progress = (t / stepTime).clamp(0.0, steps.toDouble());
    final i = min(progress.floor(), steps - 1);
    final f = progress - i;
    return points[i] + (points[i + 1] - points[i]) * f - Vector2(0, sin(f * pi) * 10);
  }
  bool get done => t >= duration;
}

/// Ludo: you (red) against three computer players.
class LudoGame extends FlameGame with TapCallbacks, MiniGame<World> {
  LudoGame({Random? rng}) : _rng = rng ?? Random(), ludo = Ludo(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 26;
  static final Vector2 origin = Vector2(-cell * 7.5, -10 - cell * 7.5);
  static final Vector2 diePos = Vector2(0, origin.y + cell * 15 + 78);

  static const List<Color> colours = [Color(0xFFE53935), Color(0xFF43A047), Color(0xFFFDD835), Color(0xFF1E88E5)];
  static const List<String> names = ['You', 'Green', 'Yellow', 'Blue'];

  final Random _rng;
  final Ludo ludo;
  final ValueNotifier<String> status = ValueNotifier('');

  LudoPhase phase = LudoPhase.waitRoll;
  double _timer = 0;
  int dieFace = 6;
  LudoHop? hop;
  String banner = '';
  int captures = 0;

  @override
  String get scoreKey => 'ludo';

  @override
  Color backgroundColor() => const Color(0xFF263238);

  static Vector2 spot(int colour, int progress, int token) {
    final (x, y) = Ludo.spotOf(colour, progress, token);
    return origin + Vector2(x * cell, y * cell);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LudoView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    ludo.reset();
    phase = LudoPhase.waitRoll;
    _timer = 0;
    hop = null;
    banner = '';
    captures = 0;
    _announce();
  }

  void _announce() {
    if (ludo.current == 0) {
      status.value = 'Your turn: tap to roll';
    } else {
      status.value = '${names[ludo.current]} is playing…';
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (ludo.current != 0 || paused || isGameOver.value) return;
    if (phase == LudoPhase.waitRoll) {
      _startRoll();
      return;
    }
    if (phase != LudoPhase.choose) return;
    final p = camera.globalToLocal(event.canvasPosition);
    int? best;
    var bestDist = cell * 0.9;
    for (final i in ludo.movable) {
      final d = p.distanceTo(spot(0, ludo.tokens[0][i], i));
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    if (best != null) _move(best);
  }

  void _startRoll() {
    phase = LudoPhase.rolling;
    _timer = 0;
    buzz();
    sfx(Sfx.dice);
  }

  void _afterRoll() {
    final options = ludo.movable;
    if (options.isEmpty) {
      phase = LudoPhase.passing;
      _timer = 0;
      if (ludo.current == 0) {
        status.value = ludo.sixes >= 3 ? 'Three 6s! Turn lost' : 'No move with a ${ludo.roll}';
      }
      return;
    }
    if (options.length == 1 || ludo.current != 0) {
      phase = LudoPhase.choose;
      _timer = 0;
      if (ludo.current == 0) status.value = 'You rolled ${ludo.roll}';
      return;
    }
    phase = LudoPhase.choose;
    _timer = 0;
    status.value = 'You rolled ${ludo.roll}: tap a token';
  }

  void _move(int token) {
    final colour = ludo.current;
    final roll = ludo.roll!;
    final m = ludo.move(token);
    final route = m.from < 0 ? [0] : [for (var p = m.from + 1; p <= m.to; p++) p];
    hop = LudoHop(colour, token, [spot(colour, m.from, token), for (final p in route) spot(colour, p, token)]);
    phase = LudoPhase.moving;

    final at = spot(colour, m.to, token);
    if (colour == 0) {
      addScore(m.from < 0 ? 5 : roll);
      if (m.captured.isNotEmpty) {
        captures += m.captured.length;
        addScore(20 * m.captured.length);
      }
      if (m.to == Ludo.home) addScore(30);
    }
    sfx(Sfx.slide, volume: 0.5);
    _pendingEffects = () {
      sfx(m.captured.isNotEmpty ? Sfx.hit : (m.to == Ludo.home ? Sfx.ding : Sfx.place));
      if (m.captured.isNotEmpty) {
        world.add(Burst(at: at, color: colours[colour], count: 18, speed: 160));
        world.add(FloatingText(colour == 0 ? 'Captured! +20' : 'Captured!', at: at - Vector2(0, 26), color: colours[colour]));
        colour == 0 ? buzz() : shake(5);
      }
      if (m.to == Ludo.home) {
        world.add(Burst(at: at, color: const Color(0xFFFFFFFF), count: 16, speed: 140));
        if (colour == 0) world.add(FloatingText('Home! +30', at: at - Vector2(0, 26), color: const Color(0xFFFFFFFF)));
      }
    };
  }

  void Function()? _pendingEffects;

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    _timer += dt;

    switch (phase) {
      case LudoPhase.waitRoll:
        if (ludo.current != 0 && _timer > 0.45) _startRoll();
      case LudoPhase.rolling:
        if ((_timer * 14).floor() != ((_timer - dt) * 14).floor()) dieFace = _rng.nextInt(6) + 1;
        if (_timer > 0.5) {
          dieFace = ludo.rollDie();
          _afterRoll();
        }
      case LudoPhase.choose:
        final options = ludo.movable;
        if (ludo.current != 0 && _timer > 0.35) {
          _move(ludoAiChoose(ludo));
        } else if (ludo.current == 0 && options.length == 1 && _timer > 0.35) {
          _move(options.single);
        }
      case LudoPhase.moving:
        final h = hop!;
        h.t += dt;
        if (h.done) {
          hop = null;
          _pendingEffects?.call();
          _pendingEffects = null;
          _nextTurn();
        }
      case LudoPhase.passing:
        if (_timer > 0.8) {
          ludo.pass();
          _nextTurn();
        }
      case LudoPhase.done:
        if (_timer > 1.8) endGame();
    }
  }

  void _nextTurn() {
    final w = ludo.winner;
    if (w != null) {
      phase = LudoPhase.done;
      _timer = 0;
      if (w == 0) {
        addScore(200);
        sfx(Sfx.win);
        banner = 'You win!';
        world.add(FloatingText('+200', at: Vector2(0, 60), color: const Color(0xFFFFD447), fontSize: 32, rise: 60, life: 1.4));
      } else {
        banner = '${names[w]} wins';
        sfx(Sfx.lose);
      }
      status.value = banner;
      return;
    }
    phase = LudoPhase.waitRoll;
    _timer = 0;
    _announce();
  }
}

class LudoView extends Component with HasGameReference<LudoGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  static const _white = Color(0xFFFFFFFF);
  static const _line = Color(0xFFB0BEC5);

  @override
  void render(Canvas canvas) {
    final g = game;
    const c = LudoGame.cell;
    final o = LudoGame.origin;
    Rect cellRect(int x, int y) => Rect.fromLTWH(o.x + x * c, o.y + y * c, c, c);

    final board = Rect.fromLTWH(o.x, o.y, c * 15, c * 15);
    canvas.drawRRect(RRect.fromRectAndRadius(board.inflate(8), const Radius.circular(12)), Paint()..color = const Color(0xFF37474F));
    canvas.drawRect(board, Paint()..color = _white);

    // Yards.
    for (var col = 0; col < 4; col++) {
      final (cx, cy) = Ludo.yardCentre(col);
      final yard = Rect.fromCenter(center: Offset(o.x + cx * c, o.y + cy * c), width: c * 6, height: c * 6);
      canvas.drawRect(yard, Paint()..color = LudoGame.colours[col]);
      canvas.drawRRect(RRect.fromRectAndRadius(yard.deflate(c * 0.8), const Radius.circular(10)), Paint()..color = _white);
      for (var i = 0; i < 4; i++) {
        final (x, y) = Ludo.spotOf(col, -1, i);
        canvas.drawCircle(Offset(o.x + x * c, o.y + y * c), c * 0.55, Paint()..color = LudoGame.colours[col].withValues(alpha: 0.3));
      }
      if (col == g.ludo.current && g.phase != LudoPhase.done) {
        canvas.drawRect(yard.deflate(2), Paint()
          ..color = _white.withValues(alpha: 0.5 + 0.4 * sin(_time * 5))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
      }
    }

    // Track squares.
    final border = Paint()
      ..color = _line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 52; i++) {
      final (x, y) = ludoTrack[i];
      final r = cellRect(x, y);
      final starter = Ludo.startIndex.indexOf(i);
      if (starter >= 0) canvas.drawRect(r, Paint()..color = LudoGame.colours[starter]);
      canvas.drawRect(r, border);
      if (Ludo.safeSquares.contains(i) && starter < 0) _star(canvas, r.center, c * 0.32, const Color(0xFF90A4AE));
      if (starter >= 0) _star(canvas, r.center, c * 0.32, _white.withValues(alpha: 0.8));
    }
    // Home columns.
    for (var col = 0; col < 4; col++) {
      for (var p = 51; p <= 55; p++) {
        final (x, y) = Ludo.spotOf(col, p, 0);
        final r = Rect.fromCenter(center: Offset(o.x + x * c, o.y + y * c), width: c, height: c);
        canvas.drawRect(r, Paint()..color = LudoGame.colours[col]);
        canvas.drawRect(r, border);
      }
    }
    // Centre triangles.
    final mid = Offset(o.x + 7.5 * c, o.y + 7.5 * c);
    final tl = Offset(o.x + 6 * c, o.y + 6 * c), tr = Offset(o.x + 9 * c, o.y + 6 * c);
    final bl = Offset(o.x + 6 * c, o.y + 9 * c), br = Offset(o.x + 9 * c, o.y + 9 * c);
    for (final (col, a, b) in [(0, bl, br), (1, tl, bl), (2, tl, tr), (3, tr, br)]) {
      canvas.drawPath(Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(mid.dx, mid.dy)
        ..close(), Paint()..color = LudoGame.colours[col]);
    }

    // Tokens. Group by spot so stacked tokens fan out a little.
    final h = g.hop;
    final groups = <String, List<(int, int)>>{};
    for (var col = 0; col < 4; col++) {
      for (var i = 0; i < 4; i++) {
        if (h != null && h.colour == col && h.token == i) continue;
        final s = LudoGame.spot(col, g.ludo.tokens[col][i], i);
        groups.putIfAbsent('${s.x.round()},${s.y.round()}', () => []).add((col, i));
      }
    }
    final movable = g.ludo.current == 0 && g.phase == LudoPhase.choose ? g.ludo.movable.toSet() : <int>{};
    for (final group in groups.values) {
      for (var k = 0; k < group.length; k++) {
        final (col, i) = group[k];
        var s = LudoGame.spot(col, g.ludo.tokens[col][i], i).toOffset();
        if (group.length > 1) s = s.translate((k - (group.length - 1) / 2) * 6, -k * 2.0);
        _token(canvas, s, col, highlight: col == 0 && movable.contains(i), small: group.length > 1);
      }
    }
    if (h != null) _token(canvas, h.position.toOffset(), h.colour);

    _die(canvas, g);

    // Home counts.
    for (var col = 0; col < 4; col++) {
      final (cx, cy) = Ludo.yardCentre(col);
      final above = cy < 7;
      final p = Offset(o.x + cx * c, above ? board.top - 20 : board.bottom + 20);
      drawCenteredText(canvas, '${LudoGame.names[col]}  ${g.ludo.homeCount(col)}/4', p, color: LudoGame.colours[col], size: 13);
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, mid);
  }

  void _die(Canvas canvas, LudoGame g) {
    final p = LudoGame.diePos.toOffset();
    final rolling = g.phase == LudoPhase.rolling;
    final wobble = rolling ? sin(_time * 40) * 0.25 : 0.0;
    final waiting = g.phase == LudoPhase.waitRoll && g.ludo.current == 0;
    final size = 58.0 + (waiting ? sin(_time * 6) * 3 : 0);
    drawDie(canvas, p, size, rolling ? g.dieFace : (g.ludo.roll ?? g.dieFace), border: LudoGame.colours[g.ludo.current], angle: wobble);
  }

  void _token(Canvas canvas, Offset p, int col, {bool highlight = false, bool small = false}) {
    final r = LudoGame.cell * (small ? 0.36 : 0.42);
    canvas.drawCircle(p.translate(0, 3), r, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(p, r, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(p, r * 0.78, Paint()..color = LudoGame.colours[col]);
    canvas.drawCircle(p.translate(-r * 0.25, -r * 0.25), r * 0.25, Paint()..color = const Color(0x66FFFFFF));
    if (highlight) {
      canvas.drawCircle(p, r + 4 + sin(_time * 7) * 2, Paint()
        ..color = const Color(0xFF263238)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final pt = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }
}
