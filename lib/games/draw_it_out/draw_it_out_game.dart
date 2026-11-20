import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_forge2d/flame_forge2d.dart' show initializeForge2D;
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/high_scores.dart';
import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'draw_levels.dart';
import 'draw_logic.dart';

/// Draw It Out: draw lines that turn into real objects to solve each
/// physics puzzle, on a page of notebook paper.
class DrawItOutGame extends FlameGame with DragCallbacks, TapCallbacks, MiniGame<World> {
  DrawItOutGame({List<DrawLevel>? levels}) : levels = levels ?? buildLevels();

  static final Vector2 viewSize = Vector2(420, 760);

  /// Pixels per meter of the physics world.
  static const double scale = 40;
  static const double buttonY = 345;
  static const int setSize = 8;
  static const List<String> setNames = ['Basics', 'Tricky', 'Brain teasers', 'Expert'];

  /// The level picker shows this many sets per page.
  static const int setsPerPage = 3;
  static const Offset prevPage = Offset(-168, -226);
  static const Offset nextPage = Offset(168, -226);

  final List<DrawLevel> levels;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Best stars per level, 0 when unsolved.
  late final List<int> stars = List.filled(levels.length, 0);

  DrawPuzzle? puzzle;
  int levelIndex = 0;

  /// Which page of the level picker is showing.
  int pickerPage = 0;
  int get pageCount => ((levels.length / setSize).ceil() / setsPerPage).ceil();
  bool onPage(int i) => i ~/ setSize ~/ setsPerPage == pickerPage;

  /// Seconds the hint ghost has left on screen.
  double hintTime = 0;
  double levelAge = 0;
  double? _solvedAt;
  double? _failedAt;
  int earned = 0;
  bool levelBest = false;
  double _accumulator = 0;
  double time = 0;

  @override
  String get scoreKey => 'draw_it_out';

  @override
  Color backgroundColor() => const Color(0xFFFBF8EF);

  static String levelKey(int i) => 'draw_it_out_L$i';

  int get totalStars => stars.fold(0, (a, b) => a + b);
  int get solvedCount => stars.where((s) => s > 0).length;
  bool isUnlocked(int i) => i <= solvedCount + 2;
  bool get selecting => puzzle == null;
  bool get solved => _solvedAt != null;

  @override
  Future<void> onLoad() async {
    // On the web the physics engine loads as WebAssembly and must be ready
    // before any level creates its world. Elsewhere this finishes at once.
    await initializeForge2D();
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(DrawView());
    await loadBest();
    for (var i = 0; i < levels.length; i++) {
      stars[i] = await HighScores.best(levelKey(i));
    }
    resetGame();
  }

  @override
  void onRemove() {
    puzzle?.dispose();
    super.onRemove();
  }

  @override
  void resetGame() {
    _closeLevel();
    score.value = totalStars * 100;
    status.value = 'Choose a level · ★ $totalStars/${levels.length * 3}';
  }

  void _closeLevel() {
    puzzle?.dispose();
    puzzle = null;
    pickerPage = levelIndex ~/ setSize ~/ setsPerPage;
    _solvedAt = null;
    _failedAt = null;
    hintTime = 0;
  }

  void openLevel(int i) {
    _closeLevel();
    levelIndex = i;
    puzzle = DrawPuzzle(levels[i]);
    levelAge = 0;
    _accumulator = 0;
    _updateStatus();
  }

  void _updateStatus() {
    final p = puzzle;
    if (p == null) return;
    final limit = p.level.maxStrokes;
    final strokes = limit == null ? '' : ' · ${limit - p.strokesUsed} line${limit - p.strokesUsed == 1 ? '' : 's'} left';
    status.value = 'Level ${levelIndex + 1}/${levels.length}$strokes';
  }

  // ---- Coordinates ----

  static Vector2 toMeters(Vector2 px) => px / scale;
  static Offset toPx(Vector2 m) => Offset(m.x * scale, m.y * scale);

  // ---- Buttons ----

  /// The four buttons along the bottom while playing, and the two on the
  /// solved card.
  static const List<String> playButtons = ['Undo', 'Restart', 'Hint', 'Levels'];
  static Offset playButton(int i) => Offset(-150 + i * 100.0, buttonY);
  static const Offset nextButton = Offset(70, 60);
  static const Offset retryButton = Offset(-70, 60);

  static bool _hit(Vector2 p, Offset c, double w, double h) => (p.x - c.dx).abs() <= w / 2 && (p.y - c.dy).abs() <= h / 2;

  /// Where level tile [i] sits on the picker.
  static Offset tileCenter(int i) {
    final set = i ~/ setSize % setsPerPage, k = i % setSize;
    final row = k ~/ 4, col = k % 4;
    return Offset(-138 + col * 92.0, -186 + set * 184.0 + 46 + row * 80.0);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value) return;
    final p = camera.globalToLocal(event.canvasPosition);
    if (selecting) {
      if (pickerPage > 0 && _hit(p, prevPage, 60, 60)) {
        pickerPage--;
        sfx(Sfx.flip);
        return;
      }
      if (pickerPage < pageCount - 1 && _hit(p, nextPage, 60, 60)) {
        pickerPage++;
        sfx(Sfx.flip);
        return;
      }
      for (var i = 0; i < levels.length; i++) {
        if (!onPage(i)) continue;
        if (_hit(p, tileCenter(i), 76, 76)) {
          if (isUnlocked(i)) {
            openLevel(i);
            buzz();
            sfx(Sfx.select);
          } else {
            buzz(heavy: true);
            sfx(Sfx.error, volume: 0.5);
          }
          return;
        }
      }
      return;
    }
    if (solved) {
      if (_hit(p, nextButton, 120, 46) && levelIndex + 1 < levels.length) {
        openLevel(levelIndex + 1);
      } else if (_hit(p, nextButton, 120, 46)) {
        resetGame();
      } else if (_hit(p, retryButton, 120, 46)) {
        openLevel(levelIndex);
      }
      return;
    }
    for (var i = 0; i < playButtons.length; i++) {
      if (!_hit(p, playButton(i), 90, 40)) continue;
      switch (i) {
        case 0:
          if (puzzle!.undo()) {
            buzz();
            sfx(Sfx.slide);
          }
        case 1:
          sfx(Sfx.flip);
          openLevel(levelIndex);
        case 2:
          sfx(Sfx.ding, volume: 0.5);
          hintTime = 4;
          world.add(FloatingText(levels[levelIndex].hint, at: Vector2(0, buttonY - 50), color: const Color(0xFF3A3A44), fontSize: 15, life: 3, rise: 20));
        case 3:
          resetGame();
      }
      _updateStatus();
      return;
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final p = puzzle;
    if (p == null || paused || solved || _failedAt != null) return;
    final at = camera.globalToLocal(event.canvasPosition);
    if (at.y > buttonY - 26) return;
    p.beginStroke(toMeters(at));
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    puzzle?.extendStroke(toMeters(camera.globalToLocal(event.canvasEndPosition)));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final p = puzzle;
    if (p == null) return;
    if (p.endStroke() != null) {
      buzz();
      sfx(Sfx.place, volume: 0.6);
      _updateStatus();
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    puzzle?.drawing.clear();
  }

  // ---- Simulation ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    hintTime = max(0, hintTime - dt);
    final p = puzzle;
    if (p == null) return;
    levelAge += dt;

    final failed = _failedAt;
    if (failed != null) {
      _failedAt = failed + dt;
      if (_failedAt! > 1.6) openLevel(levelIndex);
      return;
    }
    final solvedAt = _solvedAt;
    if (solvedAt != null) {
      _solvedAt = solvedAt + dt;
      // Keep the world moving so the win plays out.
      _stepPhysics(p, dt);
      return;
    }

    _stepPhysics(p, dt);
    if (p.solved) _onSolved(p);
    if (p.failed) {
      _failedAt = 0;
      shake(8);
      sfx(Sfx.crash, volume: 0.6);
      buzz(heavy: true);
      final egg = p.things.values.firstOrNull;
      if (egg != null) world.add(Burst(at: Vector2(egg.position.x, egg.position.y) * scale, color: const Color(0xFFFFE08A), count: 20, speed: 160));
    }
  }

  void _stepPhysics(DrawPuzzle p, double dt) {
    _accumulator += min(dt, 0.1);
    while (_accumulator >= 1 / 60) {
      p.step(1 / 60);
      _accumulator -= 1 / 60;
    }
  }

  void _onSolved(DrawPuzzle p) {
    _solvedAt = 0;
    earned = p.stars;
    levelBest = earned > stars[levelIndex];
    buzz(heavy: true);
    sfx(earned == 3 ? Sfx.cheer : Sfx.success);
    world.add(Burst(at: Vector2(0, -20), color: const Color(0xFF2E86DE), count: 30, speed: 220, size: 5));
    world.add(Burst(at: Vector2(0, -20), color: const Color(0xFFE5404F), count: 20, speed: 180, size: 4));
    if (levelBest) {
      final gained = earned - stars[levelIndex];
      stars[levelIndex] = earned;
      HighScores.save(levelKey(levelIndex), earned);
      addScore(gained * 100);
      if (score.value > best.value) {
        best.value = score.value;
        HighScores.save(scoreKey, score.value);
      }
    }
    status.value = 'Level ${levelIndex + 1} solved!';
  }
}

/// Draws the notebook page, the level, the ink and the menus.
class DrawView extends Component with HasGameReference<DrawItOutGame> {
  static const Color pencil = Color(0xFF3A3A44);
  static const Color ink = Color(0xFF1E4FD8);
  static const Color red = Color(0xFFE5404F);
  static const double s = DrawItOutGame.scale;

  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    _paper(canvas, view);
    final p = g.puzzle;
    if (p == null) {
      _picker(canvas);
    } else {
      _level(canvas, p);
    }
  }

  void _paper(Canvas canvas, Rect view) {
    final line = _stroke(const Color(0xFFBFD7EA), 1);
    for (var y = (view.top / 28).floor() * 28.0; y < view.bottom; y += 28) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), line);
    }
    final margin = view.left + 34;
    canvas.drawLine(Offset(margin, view.top), Offset(margin, view.bottom), _stroke(const Color(0x66E5404F), 1.5));
  }

  // ---- Level picker ----

  void _picker(Canvas canvas) {
    final g = game;
    _text(canvas, 'Draw It Out', const Offset(0, -226), 30, pencil);
    for (var set = 0; set < DrawItOutGame.setNames.length; set++) {
      if (set ~/ DrawItOutGame.setsPerPage != g.pickerPage) continue;
      final y = -186 + set % DrawItOutGame.setsPerPage * 184.0;
      _text(canvas, DrawItOutGame.setNames[set], Offset(-150, y), 18, const Color(0xFF7A7A86), align: TextAlign.left);
    }
    // Page arrows.
    if (g.pickerPage > 0) _text(canvas, '‹', DrawItOutGame.prevPage, 44, pencil);
    if (g.pickerPage < g.pageCount - 1) {
      _text(canvas, '›', DrawItOutGame.nextPage, 44, pencil);
      _text(canvas, 'more', DrawItOutGame.nextPage.translate(0, 26), 11, const Color(0xFF7A7A86));
    }
    for (var i = 0; i < g.levels.length; i++) {
      if (!g.onPage(i)) continue;
      final c = DrawItOutGame.tileCenter(i);
      final open = g.isUnlocked(i);
      final tilt = sin(i * 1.7) * 0.05;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(tilt);
      final note = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 72, height: 72), const Radius.circular(5));
      canvas.drawRRect(note.shift(const Offset(3, 4)), Paint()..color = const Color(0x22000000));
      canvas.drawRRect(note, Paint()..color = open ? (g.stars[i] > 0 ? const Color(0xFFD9F2C4) : const Color(0xFFFFF3A3)) : const Color(0xFFE6E2D6));
      canvas.drawRRect(note, _stroke(pencil, 1.4));
      if (open) {
        _text(canvas, '${i + 1}', const Offset(0, -8), 28, pencil);
        for (var k = 0; k < 3; k++) {
          _star(canvas, Offset((k - 1) * 18.0, 22), 7, k < g.stars[i]);
        }
      } else {
        _lock(canvas, Offset.zero);
      }
      canvas.restore();
    }
  }

  void _lock(Canvas canvas, Offset c) {
    canvas.drawArc(Rect.fromCenter(center: c.translate(0, -6), width: 20, height: 22), pi, pi, false, _stroke(const Color(0xFF9A9AA6), 3));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, 6), width: 26, height: 20), const Radius.circular(4)), Paint()..color = const Color(0xFF9A9AA6));
  }

  // ---- Playing ----

  void _level(Canvas canvas, DrawPuzzle p) {
    final g = game;
    final level = p.level;

    // Goal zone, dashed green.
    final goal = level.goal;
    if (goal is ReachGoal) {
      final r = Rect.fromLTRB(goal.left * s, goal.top * s, goal.right * s, goal.bottom * s);
      canvas.drawRect(r, Paint()..color = const Color(0x2245B649));
      _dashedRect(canvas, r, const Color(0xFF45B649));
    }

    for (var i = 0; i < level.lines.length; i++) {
      final line = level.lines[i];
      for (var k = 1; k < line.points.length; k++) {
        if (line.tag == 'red') {
          _marker(canvas, line.points[k - 1], line.points[k]);
        } else {
          _sketch(canvas, line.points[k - 1], line.points[k], i * 7 + k);
        }
      }
    }
    for (final pin in level.pins) {
      final c = DrawItOutGame.toPx(pin);
      canvas.drawCircle(c.translate(1.5, 2), 7, Paint()..color = const Color(0x33000000));
      canvas.drawCircle(c, 7, Paint()..color = red);
      canvas.drawCircle(c.translate(-2, -2), 2.4, Paint()..color = const Color(0xAAFFFFFF));
      canvas.drawCircle(c, 7, _stroke(pencil, 1.2));
    }

    if (g.hintTime > 0) {
      final fade = min(1.0, g.hintTime);
      for (final stroke in level.solution) {
        _dashedPath(canvas, stroke, Color.fromRGBO(30, 79, 216, 0.45 * fade));
      }
    }

    for (final t in level.things) {
      final body = p.things[t.id]!;
      _thing(canvas, t, DrawItOutGame.toPx(body.position), body.angle);
    }

    for (final st in p.strokes) {
      if (!st.body.isValid) continue;
      final pos = st.body.position, a = st.body.angle;
      final ca = cos(a), sa = sin(a);
      final pts = [for (final l in st.local) Vector2(pos.x + l.x * ca - l.y * sa, pos.y + l.x * sa + l.y * ca)];
      _inkLine(canvas, pts, ink);
    }
    if (p.drawing.isNotEmpty) _inkLine(canvas, p.drawing, const Color(0xFF4F7BEA));

    _stickyNote(canvas, p);
    if (!g.solved) {
      for (var i = 0; i < DrawItOutGame.playButtons.length; i++) {
        _button(canvas, DrawItOutGame.playButton(i), DrawItOutGame.playButtons[i], 88);
      }
    }
    if (g._failedAt != null) _text(canvas, 'Oops! Try again', const Offset(0, -20), 30, red);
    if (g.solved) _solvedCard(canvas);
  }

  void _thing(Canvas canvas, Thing t, Offset c, double angle) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    switch (t.kind) {
      case ThingKind.ball:
        final r = t.size * s;
        final fill = switch (t.id) {
          'pal' => const Color(0xFFFFB3C7),
          _ when t.id.startsWith('rock') => const Color(0xFFB8B8C2),
          _ => const Color(0xFF8EC5FF),
        };
        canvas.drawCircle(const Offset(2, 3), r, Paint()..color = const Color(0x22000000));
        canvas.drawCircle(Offset.zero, r, Paint()..color = fill);
        canvas.drawCircle(Offset.zero, r, _stroke(pencil, 2));
        // A stripe so you can see it roll.
        canvas.drawLine(Offset(-r * 0.7, 0), Offset(r * 0.7, 0), _stroke(const Color(0x663A3A44), 1.6));
        if (t.id == 'pal' || t.id == 'ball') {
          canvas.drawCircle(Offset(-r * 0.3, -r * 0.3), r * 0.12, Paint()..color = pencil);
          canvas.drawCircle(Offset(r * 0.3, -r * 0.3), r * 0.12, Paint()..color = pencil);
          canvas.drawArc(Rect.fromCircle(center: Offset(0, r * 0.05), radius: r * 0.4), 0.4, pi - 0.8, false, _stroke(pencil, 1.4));
        }
      case ThingKind.egg:
        final r = t.size * s;
        final egg = Rect.fromCenter(center: Offset.zero, width: r * 1.9, height: r * 2.2);
        canvas.drawOval(egg.shift(const Offset(2, 3)), Paint()..color = const Color(0x22000000));
        canvas.drawOval(egg, Paint()..color = const Color(0xFFFFF8E8));
        canvas.drawOval(egg, _stroke(pencil, 2));
        for (final d in const [Offset(-4, -5), Offset(5, 2), Offset(-2, 6)]) {
          canvas.drawCircle(d, 1.4, Paint()..color = const Color(0xFFC9B48A));
        }
      case ThingKind.box || ThingKind.plank:
        final r = Rect.fromCenter(center: Offset.zero, width: t.size * 2 * s, height: t.halfHeight * 2 * s);
        final wood = t.kind == ThingKind.plank;
        canvas.drawRect(r.shift(const Offset(2, 3)), Paint()..color = const Color(0x22000000));
        canvas.drawRect(r, Paint()..color = wood ? const Color(0xFFE8C9A0) : const Color(0xFFFFD59E));
        // Pencil hatching.
        final hatch = _stroke(const Color(0x333A3A44), 1);
        canvas.save();
        canvas.clipRect(r);
        for (var x = r.left - r.height; x < r.right; x += 8) {
          canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
        }
        canvas.restore();
        canvas.drawRect(r, _stroke(pencil, 2));
        if (t.pivot) {
          canvas.drawCircle(Offset.zero, 5, Paint()..color = pencil);
          canvas.drawCircle(Offset.zero, 2, Paint()..color = const Color(0xFFFBF8EF));
        }
    }
    canvas.restore();
  }

  void _stickyNote(Canvas canvas, DrawPuzzle p) {
    final g = game;
    final inT = Curves.easeOutBack.transform((g.levelAge / 0.4).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -196 - 120 * (1 - inT));
    canvas.rotate(-0.02);
    final note = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 340, height: 64), const Radius.circular(6));
    canvas.drawRRect(note.shift(const Offset(3, 5)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF3A3));
    canvas.drawRRect(note, _stroke(pencil, 1.4));
    canvas.drawRect(Rect.fromCenter(center: const Offset(0, -32), width: 60, height: 14), Paint()..color = const Color(0x99BFD7EA));
    _text(canvas, p.level.title, const Offset(0, -10), 15, pencil, maxWidth: 320);
    // Ink meter.
    final frac = (p.inkLeft / p.level.inkLimit).clamp(0.0, 1.0);
    const bar = Rect.fromLTWH(-110, 14, 180, 8);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(4)), _stroke(pencil, 1.2));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(4)),
      Paint()..color = frac < 0.2 ? red : ink,
    );
    _text(canvas, 'ink', const Offset(-134, 18), 12, const Color(0xFF7A7A86));
    final progress = p.progress;
    if (progress > 0 && progress < 1) _text(canvas, '${(progress * 100).round()}%', const Offset(110, 18), 13, const Color(0xFF45B649));
    canvas.restore();
  }

  void _solvedCard(Canvas canvas) {
    final g = game;
    final t = Curves.easeOutBack.transform(((g._solvedAt ?? 0) / 0.4).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -10);
    canvas.scale(0.6 + 0.4 * t);
    final card = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 300, height: 190), const Radius.circular(8));
    canvas.drawRRect(card.shift(const Offset(4, 6)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(card, Paint()..color = const Color(0xFFFFFDF6));
    canvas.drawRRect(card, _stroke(pencil, 1.6));
    _text(canvas, 'Solved!', const Offset(0, -62), 34, ink);
    for (var k = 0; k < 3; k++) {
      final lit = k < g.earned && (g._solvedAt ?? 0) > 0.3 + k * 0.2;
      _star(canvas, Offset((k - 1) * 44.0, -12), 17, lit);
    }
    if (g.levelBest) _text(canvas, 'New best!', const Offset(0, 22), 14, const Color(0xFF45B649));
    canvas.restore();
    _button(canvas, DrawItOutGame.retryButton, 'Retry', 116);
    _button(canvas, DrawItOutGame.nextButton, g.levelIndex + 1 < g.levels.length ? 'Next' : 'Levels', 116, filled: true);
  }

  // ---- Pencil and ink helpers ----

  void _sketch(Canvas canvas, Vector2 a, Vector2 b, int seed) {
    final rng = Random(seed * 31 + (a.x * 10).toInt() * 7 + (b.y * 10).toInt());
    final pa = DrawItOutGame.toPx(a), pb = DrawItOutGame.toPx(b);
    final d = pb - pa;
    final len = d.distance;
    if (len == 0) return;
    final n = Offset(-d.dy / len, d.dx / len);
    final paint = _stroke(pencil, 2.6)..strokeCap = StrokeCap.round;
    for (var pass = 0; pass < 2; pass++) {
      final mid = pa + d / 2 + n * (rng.nextDouble() * 3 - 1.5);
      final path = Path()
        ..moveTo(pa.dx + rng.nextDouble() * 2 - 1, pa.dy + rng.nextDouble() * 2 - 1)
        ..quadraticBezierTo(mid.dx, mid.dy, pb.dx + rng.nextDouble() * 2 - 1, pb.dy + rng.nextDouble() * 2 - 1);
      canvas.drawPath(path, paint..strokeWidth = pass == 0 ? 3.2 : 1.6);
    }
  }

  void _marker(Canvas canvas, Vector2 a, Vector2 b) {
    final pa = DrawItOutGame.toPx(a), pb = DrawItOutGame.toPx(b);
    canvas.drawLine(pa, pb, Paint()
      ..color = const Color(0x55E5404F)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(pa, pb, Paint()
      ..color = red
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round);
  }

  void _inkLine(Canvas canvas, List<Vector2> pts, Color color) {
    if (pts.isEmpty) return;
    final path = Path()..moveTo(pts.first.x * s, pts.first.y * s);
    for (final p in pts.skip(1)) {
      path.lineTo(p.x * s, p.y * s);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawPuzzle.inkRadius * 2 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (pts.length == 1) {
      canvas.drawCircle(DrawItOutGame.toPx(pts.first), DrawPuzzle.inkRadius * s, Paint()..color = color);
      return;
    }
    canvas.drawPath(path, paint);
    canvas.drawPath(path, Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  void _dashedPath(Canvas canvas, List<Vector2> pts, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < pts.length; i++) {
      final a = DrawItOutGame.toPx(pts[i - 1]), b = DrawItOutGame.toPx(pts[i]);
      final len = (b - a).distance;
      for (var t = 0.0; t < len; t += 14) {
        final f0 = t / len, f1 = min(1.0, (t + 7) / len);
        canvas.drawLine(Offset.lerp(a, b, f0)!, Offset.lerp(a, b, f1)!, paint);
      }
    }
  }

  void _dashedRect(Canvas canvas, Rect r, Color color) {
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    final paint = _stroke(color, 2);
    for (var i = 0; i < 4; i++) {
      final a = corners[i], b = corners[(i + 1) % 4];
      final len = (b - a).distance;
      for (var t = 0.0; t < len; t += 10) {
        canvas.drawLine(Offset.lerp(a, b, t / len)!, Offset.lerp(a, b, min(1.0, (t + 5) / len))!, paint);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, bool lit) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    if (lit) canvas.drawPath(path, Paint()..color = const Color(0xFFFFC94A));
    canvas.drawPath(path, _stroke(pencil, 1.4));
  }

  void _button(Canvas canvas, Offset c, String label, double width, {bool filled = false}) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: width, height: 40), const Radius.circular(10));
    canvas.drawRRect(r.shift(const Offset(2, 3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(r, Paint()..color = filled ? const Color(0xFFD9F2C4) : const Color(0xFFFFFDF6));
    canvas.drawRRect(r, _stroke(pencil, 1.6));
    _text(canvas, label, c, 16, pencil);
  }

  void _text(Canvas canvas, String text, Offset at, double size, Color color, {TextAlign align = TextAlign.center, double maxWidth = 400}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 2,
    )..layout(maxWidth: maxWidth);
    final dx = align == TextAlign.left ? at.dx : at.dx - tp.width / 2;
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
}
