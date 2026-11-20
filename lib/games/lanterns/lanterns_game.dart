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
import 'lantern_logic.dart';

/// Lantern Lights: tap a lantern to flip it and its neighbours. Put every
/// lantern out. Ten nights per game.
class LanternsGame extends FlameGame with TapCallbacks, MiniGame<World> {
  LanternsGame({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const int levels = 10;
  static const Offset gridCenter = Offset(0, 10);
  static const Offset hintButton = Offset(-80, 300);
  static const Offset restartButton = Offset(80, 300);

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late LanternGrid grid;
  late List<bool> startLit;
  int level = 1;
  int moves = 0;
  int par = 0;
  int? hintCell;
  int hintsUsed = 0;
  final Map<int, double> flicker = {};
  double? _doneTimer;
  double time = 0;

  @override
  String get scoreKey => 'lanterns';

  @override
  Color backgroundColor() => const Color(0xFF0E1530);

  double get cell => min(300 / grid.size, 82);

  Offset cellCenter(int i) {
    final n = grid.size;
    return gridCenter + Offset((i % n - (n - 1) / 2) * cell, (i ~/ n - (n - 1) / 2) * cell);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LanternView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    hintsUsed = 0;
    _newLevel();
  }

  void _newLevel() {
    final (size, taps) = LanternGrid.levelSpec(level);
    grid = LanternGrid.generate(size, taps, _rng);
    startLit = List.of(grid.lit);
    par = grid.solve()!.length;
    moves = 0;
    hintCell = null;
    _doneTimer = null;
    flicker.clear();
    _updateStatus();
  }

  void _restartLevel() {
    grid.lit.setAll(0, startLit);
    moves = 0;
    hintCell = null;
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Night $level/$levels · moves $moves · best $par';

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value || _doneTimer != null) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if ((p - hintButton).distance < 50) {
      final answer = grid.solve();
      if (answer != null && answer.isNotEmpty) {
        hintCell = answer.first;
        hintsUsed++;
        sfx(Sfx.ding, volume: 0.5);
      }
      return;
    }
    if ((p - restartButton).distance < 50) {
      sfx(Sfx.flip);
      _restartLevel();
      return;
    }
    for (var i = 0; i < grid.lit.length; i++) {
      if ((p - cellCenter(i)).distance < cell * 0.45) {
        press(i);
        return;
      }
    }
  }

  /// Taps lantern [i].
  void press(int i) {
    grid.press(i);
    moves++;
    if (hintCell == i) hintCell = null;
    for (final j in grid.affected(i)) {
      flicker[j] = 0;
    }
    sfx(Sfx.click, volume: 0.6);
    buzz();
    _updateStatus();
    if (grid.solved) _solved();
  }

  void _solved() {
    final extra = max(0, moves - par);
    final pts = max(20, 100 + 10 * level - 10 * extra);
    addScore(pts);
    sfx(extra == 0 ? Sfx.cheer : Sfx.success);
    world.add(FloatingText(extra == 0 ? 'Perfect! +$pts' : '+$pts', at: Vector2(gridCenter.dx, gridCenter.dy - 40), color: const Color(0xFFFFD27A), fontSize: 30, rise: 60, life: 1.4));
    world.add(Burst(at: Vector2(gridCenter.dx, gridCenter.dy), color: const Color(0xFFFFD27A), count: 30, speed: 200, size: 4));
    status.value = 'All dark! Night $level done';
    _doneTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    for (final k in flicker.keys.toList()) {
      flicker[k] = flicker[k]! + dt;
      if (flicker[k]! > 0.3) flicker.remove(k);
    }
    if (isGameOver.value) return;
    final done = _doneTimer;
    if (done != null) {
      _doneTimer = done + dt;
      if (_doneTimer! > 1.5) {
        if (level >= levels) {
          endGame();
        } else {
          level++;
          _newLevel();
        }
      }
    }
  }
}

class LanternView extends Component with HasGameReference<LanternsGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    canvas.drawRect(view, Paint()..shader = ui.Gradient.linear(view.topCenter, view.bottomCenter, [const Color(0xFF0E1530), const Color(0xFF2A1F4A)]));
    final rng = Random(4);
    for (var i = 0; i < 50; i++) {
      final p = Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * view.height * 0.5);
      final tw = 0.5 + 0.5 * sin(g.time * 2 + i);
      canvas.drawCircle(p, 1.2, Paint()..color = Color.fromRGBO(255, 255, 255, 0.3 + 0.5 * tw));
    }
    canvas.drawCircle(Offset(view.right - 70, view.top + 210), 26, Paint()..color = const Color(0xFFFFF3C4));

    // A string the lanterns hang from on each row.
    final n = g.grid.size;
    for (var r = 0; r < n; r++) {
      final y = g.cellCenter(r * n).dy - g.cell * 0.42;
      final path = Path()..moveTo(g.cellCenter(r * n).dx - g.cell * 0.6, y - 6);
      path.quadraticBezierTo(LanternsGame.gridCenter.dx, y + 6, g.cellCenter(r * n + n - 1).dx + g.cell * 0.6, y - 6);
      canvas.drawPath(path, Paint()
        ..color = const Color(0x66C9B8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
    for (var i = 0; i < g.grid.lit.length; i++) {
      _lantern(canvas, g.cellCenter(i), g.cell, g.grid.lit[i], g.flicker[i], hint: g.hintCell == i);
    }

    _button(canvas, LanternsGame.hintButton, 'Hint');
    _button(canvas, LanternsGame.restartButton, 'Restart');
  }

  void _lantern(Canvas canvas, Offset c, double cell, bool lit, double? flick, {bool hint = false}) {
    final g = game;
    final w = cell * 0.56, h = cell * 0.68;
    final pop = flick == null ? 1.0 : 1 + sin(flick / 0.3 * pi) * 0.12;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(pop);
    canvas.rotate(sin(g.time * 1.6 + c.dx * 0.03 + c.dy * 0.02) * 0.04);
    if (lit) {
      canvas.drawCircle(Offset.zero, cell * 0.55, Paint()
        ..shader = ui.Gradient.radial(Offset.zero, cell * 0.55, [const Color(0x88FFB347), const Color(0x00FFB347)]));
    }
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(w * 0.45));
    canvas.drawRRect(body, Paint()..color = lit ? const Color(0xFFFF8A3D) : const Color(0xFF4A3B5C));
    // Ribs.
    final rib = Paint()
      ..color = lit ? const Color(0x55A33A00) : const Color(0x33000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final f in [-0.25, 0.0, 0.25]) {
      canvas.drawLine(Offset(w * f, -h / 2 + 3), Offset(w * f, h / 2 - 3), rib);
    }
    if (lit) canvas.drawOval(Rect.fromCenter(center: const Offset(0, 2), width: w * 0.45, height: h * 0.5), Paint()..color = const Color(0xAAFFE7A0));
    // Caps.
    final cap = Paint()..color = lit ? const Color(0xFFB8452B) : const Color(0xFF2E243A);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -h / 2), width: w * 0.5, height: 6), cap);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, h / 2), width: w * 0.5, height: 6), cap);
    // Tassel.
    canvas.drawLine(Offset(0, h / 2 + 3), Offset(0, h / 2 + 12), Paint()
      ..color = lit ? const Color(0xFFFFD27A) : const Color(0xFF6B5A7E)
      ..strokeWidth = 2);
    canvas.restore();
    if (hint) {
      canvas.drawCircle(c, cell * 0.46 + sin(g.time * 7) * 2, Paint()
        ..color = const Color(0xFF7CFFCB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  void _button(Canvas canvas, Offset at, String label) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 120, height: 46), const Radius.circular(23));
    canvas.drawRRect(r, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(r, Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    drawCenteredText(canvas, label, at, size: 17);
  }
}
