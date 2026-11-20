import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'snack_levels.dart';
import 'snack_logic.dart';

/// Kucing Snack: swipe to snip the strings so the fish snack swings and
/// drops into the hungry cat's mouth. Grab the stars on the way.
class KucingSnackGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  KucingSnackGame({List<SnackLevel>? levels}) : levels = levels ?? buildSnackLevels();

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset restartButton = Offset(-80, 330);
  static const Offset hintButton = Offset(80, 330);

  final List<SnackLevel> levels;
  final ValueNotifier<String> status = ValueNotifier('');

  late SnackPuzzle puzzle;
  int levelIndex = 0;
  int totalStars = 0;
  double _acc = 0;
  double? _wonAt;
  double? _lostAt;
  double time = 0;

  /// The finger's recent path while swiping, for the trail.
  final List<(Vector2, double)> swipeTrail = [];

  /// Ropes that were just cut, for a fading snip effect: anchor, end, age.
  final List<(Vector2, Vector2, double)> snips = [];
  final Set<int> _starsSeen = {};
  bool _wasCarried = false;

  @override
  String get scoreKey => 'kucing_snack';

  @override
  Color backgroundColor() => const Color(0xFFF6E7C8);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SnackView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    levelIndex = 0;
    totalStars = 0;
    _open(0);
  }

  void _open(int i) {
    levelIndex = i;
    puzzle = SnackPuzzle(levels[i]);
    _acc = 0;
    _wonAt = null;
    _lostAt = null;
    swipeTrail.clear();
    snips.clear();
    _starsSeen.clear();
    _wasCarried = false;
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Level ${levelIndex + 1}/${levels.length} · ★ ${puzzle.stars}/3';

  bool get playing => _wonAt == null && _lostAt == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value) return;
    final p = camera.globalToLocal(event.canvasPosition);
    final o = p.toOffset();
    if ((o - restartButton).distance < 50) {
      sfx(Sfx.flip);
      _open(levelIndex);
      return;
    }
    if ((o - hintButton).distance < 50) {
      sfx(Sfx.ding, volume: 0.5);
      world.add(FloatingText(levels[levelIndex].hint, at: Vector2(0, 280), color: const Color(0xFF5D4037), fontSize: 15, life: 3, rise: 20));
      return;
    }
    if (playing && puzzle.tap(p)) {
      sfx(Sfx.pop);
      buzz();
      world.add(Burst(at: puzzle.pos.clone(), color: const Color(0xFFB3E5FC), count: 14, speed: 140));
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    swipeTrail.add((camera.globalToLocal(event.canvasPosition), time));
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final a = camera.globalToLocal(event.canvasStartPosition);
    final b = camera.globalToLocal(event.canvasEndPosition);
    swipeTrail.add((b, time));
    if (!playing || paused) return;
    final before = [for (final r in puzzle.ropes) r.cut];
    if (puzzle.swipe(a, b) > 0) {
      sfx(Sfx.swing);
      buzz();
      for (var i = 0; i < puzzle.ropes.length; i++) {
        if (puzzle.ropes[i].cut && !before[i]) snips.add((puzzle.ropes[i].anchor.clone(), puzzle.pos.clone(), 0));
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    swipeTrail.removeWhere((e) => time - e.$2 > 0.25);
    for (var i = snips.length - 1; i >= 0; i--) {
      final s = snips[i];
      if (s.$3 > 0.6) {
        snips.removeAt(i);
      } else {
        snips[i] = (s.$1, s.$2, s.$3 + dt);
      }
    }
    if (isGameOver.value) return;

    final won = _wonAt;
    if (won != null) {
      _wonAt = won + dt;
      if (_wonAt! > 1.8) {
        if (levelIndex + 1 >= levels.length) {
          endGame();
        } else {
          _open(levelIndex + 1);
        }
      }
      return;
    }
    final lost = _lostAt;
    if (lost != null) {
      _lostAt = lost + dt;
      if (_lostAt! > 1.2) _open(levelIndex);
      return;
    }

    _acc += min(dt, 0.1);
    while (_acc >= 1 / 60 && !puzzle.done) {
      final hooksBefore = puzzle.hooks.where((h) => h.used).length;
      puzzle.step(1 / 60);
      _acc -= 1 / 60;
      if (puzzle.hooks.where((h) => h.used).length > hooksBefore) sfx(Sfx.place);
    }
    if (puzzle.carrying != null && !_wasCarried) sfx(Sfx.bounce, volume: 0.5);
    _wasCarried = puzzle.carrying != null;
    for (final s in puzzle.starsTaken) {
      if (_starsSeen.add(s)) {
        sfx(Sfx.star);
        final at = levels[levelIndex].stars[s];
        world.add(Burst(at: at.clone(), color: const Color(0xFFFFC94A), count: 12, speed: 120));
        _updateStatus();
      }
    }
    if (puzzle.eaten) {
      _wonAt = 0;
      final stars = puzzle.stars;
      totalStars += stars;
      addScore(50 + 100 * stars);
      sfx(stars == 3 ? Sfx.cheer : Sfx.eat);
      buzz(heavy: true);
      world.add(FloatingText('Nyam! +${50 + 100 * stars}', at: levels[levelIndex].cat - Vector2(0, 70), color: const Color(0xFFE65100), fontSize: 28, rise: 50, life: 1.6));
      status.value = 'Nyam nyam! ★ $stars/3';
    } else if (puzzle.lost) {
      _lostAt = 0;
      sfx(Sfx.error);
      shake(5);
      status.value = 'Oops! Try again';
    }
  }
}

class SnackView extends Component with HasGameReference<KucingSnackGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final p = g.puzzle;
    final level = p.level;
    final view = g.camera.visibleWorldRect;

    // Kitchen wall with tiles and a shelf line.
    canvas.drawRect(view, Paint()..color = const Color(0xFFF6E7C8));
    final tile = Paint()
      ..color = const Color(0x18A0522D)
      ..strokeWidth = 1;
    for (var x = (view.left / 40).floor() * 40.0; x < view.right; x += 40) {
      canvas.drawLine(Offset(x, view.top), Offset(x, view.bottom), tile);
    }
    for (var y = (view.top / 40).floor() * 40.0; y < view.bottom; y += 40) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), tile);
    }
    canvas.drawRect(Rect.fromLTRB(view.left, 285, view.right, view.bottom), Paint()..color = const Color(0xFFBF8F5F));

    for (final s in level.spikes) {
      _spikes(canvas, s);
    }
    for (final h in p.hooks) {
      if (!h.used) {
        canvas.drawCircle(h.pos.toOffset(), h.reach, Paint()
          ..color = const Color(0x22795548)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
      _nail(canvas, h.pos.toOffset(), const Color(0xFF8D6E63));
    }
    for (var i = 0; i < level.stars.length; i++) {
      if (!p.starsTaken.contains(i)) _star(canvas, level.stars[i].toOffset(), 13 + sin(g.time * 4 + i) * 1.5);
    }

    _cat(canvas, level.cat.toOffset(), p.pos.toOffset(), p.eaten);

    for (final r in p.ropes) {
      if (!r.cut) _rope(canvas, r.anchor.toOffset(), p.pos.toOffset(), r.length);
      _nail(canvas, r.anchor.toOffset(), const Color(0xFFE53935));
    }
    for (final (a, b, age) in g.snips) {
      final fade = (1 - age / 0.6).clamp(0.0, 1.0);
      final mid = Offset.lerp(a.toOffset(), b.toOffset(), 0.5)!;
      final drop = age * age * 400;
      canvas.drawLine(a.toOffset(), mid.translate(-6, drop), Paint()
        ..color = Color.fromRGBO(121, 85, 72, fade)
        ..strokeWidth = 3);
    }

    if (!p.eaten) _snack(canvas, p.pos.toOffset(), g.time);
    for (final b in p.bubbles) {
      if (b.popped) continue;
      final c = b.pos.toOffset();
      canvas.drawCircle(c, b.radius, Paint()..color = const Color(0x3381D4FA));
      canvas.drawCircle(c, b.radius, Paint()
        ..color = const Color(0xAA4FC3F7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      canvas.drawCircle(c.translate(-b.radius * 0.35, -b.radius * 0.35), b.radius * 0.2, Paint()..color = const Color(0x88FFFFFF));
    }

    // Swipe trail.
    final trail = g.swipeTrail;
    for (var i = 1; i < trail.length; i++) {
      final age = g.time - trail[i].$2;
      canvas.drawLine(trail[i - 1].$1.toOffset(), trail[i].$1.toOffset(), Paint()
        ..color = Color.fromRGBO(255, 255, 255, (1 - age / 0.25).clamp(0.0, 1.0))
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);
    }

    _button(canvas, KucingSnackGame.restartButton, 'Restart');
    _button(canvas, KucingSnackGame.hintButton, 'Hint');
  }

  void _rope(Canvas canvas, Offset a, Offset b, double length) {
    final dist = (b - a).distance;
    final slack = max(0.0, length - dist);
    final mid = Offset.lerp(a, b, 0.5)!.translate(0, slack * 0.6);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFF795548)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    canvas.drawPath(path, Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  void _nail(Canvas canvas, Offset c, Color colour) {
    canvas.drawCircle(c.translate(1, 2), 7, Paint()..color = const Color(0x33000000));
    canvas.drawCircle(c, 7, Paint()..color = colour);
    canvas.drawCircle(c.translate(-2, -2), 2.5, Paint()..color = const Color(0x88FFFFFF));
  }

  /// A little ikan bilis-style fish.
  void _snack(Canvas canvas, Offset c, double time) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(sin(time * 3) * 0.15);
    final body = Path()
      ..moveTo(-16, 0)
      ..quadraticBezierTo(-4, -11, 12, 0)
      ..quadraticBezierTo(-4, 11, -16, 0)
      ..close();
    canvas.drawPath(body.shift(const Offset(1, 2)), Paint()..color = const Color(0x33000000));
    canvas.drawPath(body, Paint()..color = const Color(0xFFB0BEC5));
    canvas.drawPath(
      Path()
        ..moveTo(12, 0)
        ..lineTo(20, -7)
        ..lineTo(20, 7)
        ..close(),
      Paint()..color = const Color(0xFF90A4AE),
    );
    canvas.drawCircle(const Offset(-9, -2), 2, Paint()..color = const Color(0xFF263238));
    canvas.drawLine(const Offset(-4, -5), const Offset(-4, 5), Paint()
      ..color = const Color(0x66546E7A)
      ..strokeWidth = 1.2);
    canvas.restore();
  }

  void _cat(Canvas canvas, Offset c, Offset snack, bool eaten) {
    final g = game;
    const orange = Color(0xFFFFA040), dark = Color(0xFFE07B20);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, 36), width: 90, height: 18), Paint()..color = const Color(0x33000000));
    // Body and tail.
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, 26), width: 74, height: 46), Paint()..color = orange);
    canvas.drawLine(c.translate(32, 30), c.translate(52 + sin(g.time * 3) * 6, 0), Paint()
      ..color = orange
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round);
    // Head and ears.
    for (final s in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + s * 26, c.dy - 10)
          ..lineTo(c.dx + s * 22, c.dy - 36)
          ..lineTo(c.dx + s * 6, c.dy - 22)
          ..close(),
        Paint()..color = orange,
      );
    }
    canvas.drawCircle(c, 28, Paint()..color = orange);
    for (final dy in [-14.0, -6.0]) {
      canvas.drawLine(c.translate(-6, dy), c.translate(6, dy), Paint()
        ..color = dark
        ..strokeWidth = 2.5);
    }
    // Eyes follow the snack.
    final look = snack - c;
    final dir = look.distance == 0 ? Offset.zero : look / look.distance * 2.5;
    for (final s in [-1.0, 1.0]) {
      final eye = c.translate(s * 11, -4);
      canvas.drawCircle(eye, 6, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(eye + dir, 3, Paint()..color = const Color(0xFF263238));
    }
    // Mouth opens wider as the snack gets close.
    final near = (1 - (look.distance / 200)).clamp(0.0, 1.0);
    final open = eaten ? 4.0 : 3 + near * 10;
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, 12), width: 14 + near * 6, height: open), Paint()..color = const Color(0xFF5D1F1F));
    for (final s in [-1.0, 1.0]) {
      for (final dy in [8.0, 13.0]) {
        canvas.drawLine(c.translate(s * 14, dy), c.translate(s * 30, dy - 2 + (dy - 10)), Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = 1.2);
      }
    }
    if (eaten) {
      final hc = c.translate(0, -52 - sin(g.time * 6) * 4);
      const s = 9.0;
      canvas.drawPath(
        Path()
          ..moveTo(hc.dx, hc.dy + s)
          ..cubicTo(hc.dx - s * 1.6, hc.dy - s * 0.1, hc.dx - s * 0.8, hc.dy - s * 1.3, hc.dx, hc.dy - s * 0.45)
          ..cubicTo(hc.dx + s * 0.8, hc.dy - s * 1.3, hc.dx + s * 1.6, hc.dy - s * 0.1, hc.dx, hc.dy + s)
          ..close(),
        Paint()..color = const Color(0xFFE53935),
      );
    }
  }

  void _spikes(Canvas canvas, Spikes s) {
    final a = s.a.toOffset(), b = s.b.toOffset();
    final d = b - a;
    final n = (d.distance / 16).floor();
    final up = Offset(d.dy, -d.dx) / d.distance;
    final paint = Paint()..shader = ui.Gradient.linear(a, a + up * 14, [const Color(0xFF78909C), const Color(0xFFCFD8DC)]);
    for (var k = 0; k < n; k++) {
      final p0 = a + d * (k / n), p1 = a + d * ((k + 1) / n);
      final tip = Offset.lerp(p0, p1, 0.5)! + up * 14;
      canvas.drawPath(Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(p1.dx, p1.dy)
        ..close(), paint);
    }
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFC94A));
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFFE0A100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  void _button(Canvas canvas, Offset at, String label) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 120, height: 44), const Radius.circular(22));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFF8E7));
    drawCenteredText(canvas, label, at, size: 16, color: const Color(0xFF5D4037));
  }
}
