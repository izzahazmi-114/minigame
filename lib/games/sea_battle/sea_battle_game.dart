import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'sea_logic.dart';

enum SeaPhase { placing, playerTurn, computerTurn, done }

/// Sea Battle: find and sink the computer's hidden fleet before it sinks
/// yours.
class SeaBattleGame extends FlameGame with TapCallbacks, MiniGame<World> {
  SeaBattleGame({Random? rng}) : _rng = rng ?? Random(), ai = SeaAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double bigCell = 34;
  static const double smallCell = 17;
  static final Offset enemyOrigin = Offset(-bigCell * 5, -228);
  static final Offset homeOrigin = Offset(-smallCell * 5 - 70, 130);
  static const Offset shuffleButton = Offset(-80, 300);
  static const Offset startButton = Offset(80, 300);

  final Random _rng;
  final SeaAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  late Fleet enemy;
  late Fleet home;
  SeaPhase phase = SeaPhase.placing;
  int shots = 0;
  int hitsMade = 0;
  double _aiTimer = 0;
  double? _endTimer;
  String banner = '';

  /// A splash or blast on screen: where, whether it hit, and its age.
  final List<(Offset, bool, double)> marks = [];
  double time = 0;

  @override
  String get scoreKey => 'sea_battle';

  @override
  Color backgroundColor() => const Color(0xFF0B3C5D);

  static Offset enemyCell(int i) => enemyOrigin + Offset((i % 10 + 0.5) * bigCell, (i ~/ 10 + 0.5) * bigCell);
  static Offset homeCell(int i) => homeOrigin + Offset((i % 10 + 0.5) * smallCell, (i ~/ 10 + 0.5) * smallCell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SeaView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    enemy = Fleet.random(_rng);
    home = Fleet.random(_rng);
    phase = SeaPhase.placing;
    shots = 0;
    hitsMade = 0;
    marks.clear();
    _endTimer = null;
    banner = '';
    status.value = 'Your fleet is ready. Shuffle or start!';
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if (phase == SeaPhase.placing) {
      if ((p - shuffleButton).distance < 56) {
        home = Fleet.random(_rng);
        sfx(Sfx.shuffle);
      } else if ((p - startButton).distance < 56) {
        phase = SeaPhase.playerTurn;
        sfx(Sfx.select);
        status.value = 'Your turn: tap the enemy waters';
      }
      return;
    }
    if (phase != SeaPhase.playerTurn) return;
    final local = p - enemyOrigin;
    final c = (local.dx / bigCell).floor(), r = (local.dy / bigCell).floor();
    if (c < 0 || c > 9 || r < 0 || r > 9) return;
    fireAt(r * 10 + c);
  }

  /// You fire at enemy square [cell].
  void fireAt(int cell) {
    final result = enemy.fire(cell);
    if (result == Shot.repeat) {
      sfx(Sfx.error, volume: 0.4);
      return;
    }
    shots++;
    final at = enemyCell(cell);
    _showShot(at, result, enemy.lastSunk, mine: true);
    if (result != Shot.miss) hitsMade++;
    if (enemy.allSunk) {
      final accuracy = hitsMade / shots;
      final pts = 200 + (accuracy * 200).round();
      addScore(pts);
      banner = 'Victory!';
      sfx(Sfx.win);
      world.add(FloatingText('+$pts', at: Vector2(0, -60), color: const Color(0xFFFFE08A), fontSize: 32, rise: 50, life: 1.4));
      _finish();
      return;
    }
    phase = SeaPhase.computerTurn;
    _aiTimer = 0;
    status.value = 'Enemy is aiming…';
  }

  void _showShot(Offset at, Shot result, Ship? sunk, {required bool mine}) {
    marks.add((at, result != Shot.miss, 0));
    if (result == Shot.miss) {
      sfx(Sfx.splash, volume: 0.6);
      world.add(Burst(at: Vector2(at.dx, at.dy), color: const Color(0xFFB3E5FC), count: 8, speed: 80, size: 3));
    } else {
      sfx(result == Shot.sunk ? Sfx.explosion : Sfx.hit);
      world.add(Burst(at: Vector2(at.dx, at.dy), color: const Color(0xFFFF7043), count: result == Shot.sunk ? 24 : 12, speed: result == Shot.sunk ? 180 : 110));
      if (result == Shot.sunk) {
        shake(mine ? 4 : 8);
        world.add(FloatingText(mine ? '${sunk!.name} sunk!' : 'Your ${sunk!.name.toLowerCase()} sank', at: Vector2(at.dx, at.dy - 24), color: mine ? const Color(0xFFFFE08A) : const Color(0xFFFF8A80), fontSize: 18));
        if (mine) addScore(20);
      } else if (mine) {
        addScore(5);
      }
    }
  }

  void _finish() {
    phase = SeaPhase.done;
    status.value = banner;
    _endTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    for (var i = marks.length - 1; i >= 0; i--) {
      final m = marks[i];
      marks[i] = (m.$1, m.$2, m.$3 + dt);
    }
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 2) endGame();
      return;
    }
    if (phase == SeaPhase.computerTurn) {
      _aiTimer += dt;
      if (_aiTimer > 0.8) {
        final cell = ai.choose();
        final result = home.fire(cell);
        ai.learn(cell, result, home.lastSunk);
        _showShot(homeCell(cell), result, home.lastSunk, mine: false);
        if (home.allSunk) {
          banner = 'Fleet lost';
          sfx(Sfx.lose);
          addScore(hitsMade * 2);
          _finish();
          return;
        }
        phase = SeaPhase.playerTurn;
        status.value = 'Your turn · ${5 - enemy.sunkCount} enemy ships left';
      }
    }
  }
}

class SeaView extends Component with HasGameReference<SeaBattleGame> {
  static const Color sea = Color(0xFF1565C0);
  static const Color seaDark = Color(0xFF0D47A1);

  @override
  void render(Canvas canvas) {
    final g = game;
    _grid(canvas, SeaBattleGame.enemyOrigin, SeaBattleGame.bigCell, 'Enemy waters');
    // Your shots on the enemy.
    for (final m in g.enemy.misses) {
      _peg(canvas, SeaBattleGame.enemyCell(m), SeaBattleGame.bigCell, false);
    }
    // Sunk enemy ships are revealed; at the end, all of them.
    for (final s in g.enemy.ships) {
      if (g.enemy.isSunk(s) || g.phase == SeaPhase.done) _ship(canvas, s, SeaBattleGame.enemyCell, SeaBattleGame.bigCell, sunk: g.enemy.isSunk(s), alpha: g.enemy.isSunk(s) ? 0.55 : 0.35);
    }
    for (final h in g.enemy.hits) {
      _peg(canvas, SeaBattleGame.enemyCell(h), SeaBattleGame.bigCell, true);
    }

    _grid(canvas, SeaBattleGame.homeOrigin, SeaBattleGame.smallCell, 'Your fleet');
    for (final s in g.home.ships) {
      _ship(canvas, s, SeaBattleGame.homeCell, SeaBattleGame.smallCell, sunk: g.home.isSunk(s));
    }
    for (final h in g.home.hits) {
      _peg(canvas, SeaBattleGame.homeCell(h), SeaBattleGame.smallCell, true);
    }
    for (final m in g.home.misses) {
      _peg(canvas, SeaBattleGame.homeCell(m), SeaBattleGame.smallCell, false);
    }

    // Fleet status beside your grid.
    final x = SeaBattleGame.homeOrigin.dx + SeaBattleGame.smallCell * 10 + 26;
    drawCenteredText(canvas, 'Enemy ships', Offset(x + 60, SeaBattleGame.homeOrigin.dy + 6), size: 13, color: const Color(0xCCFFFFFF));
    for (var i = 0; i < g.enemy.ships.length; i++) {
      final s = g.enemy.ships[i];
      final y = SeaBattleGame.homeOrigin.dy + 30 + i * 24.0;
      final sunk = g.enemy.isSunk(s);
      for (var k = 0; k < s.cells.length; k++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + k * 16, y - 6, 14, 12), const Radius.circular(3)),
          Paint()..color = sunk ? const Color(0xFFFF7043) : const Color(0xFFB0BEC5),
        );
      }
      if (sunk) {
        canvas.drawLine(Offset(x - 2, y), Offset(x + s.cells.length * 16, y), Paint()
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 2);
      }
    }

    // Splash rings and blasts.
    for (final (at, hit, age) in g.marks) {
      if (age > 0.6) continue;
      final f = age / 0.6;
      canvas.drawCircle(at, 6 + f * 22, Paint()
        ..color = (hit ? const Color(0xFFFF7043) : const Color(0xFFFFFFFF)).withValues(alpha: 1 - f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }

    if (g.phase == SeaPhase.placing) {
      _button(canvas, SeaBattleGame.shuffleButton, 'Shuffle', const Color(0x33FFFFFF));
      _button(canvas, SeaBattleGame.startButton, 'Start', const Color(0xFFFFB300));
    }
    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, const Offset(0, -60), fill: const Color(0xEE0B2A40));
  }

  void _grid(Canvas canvas, Offset o, double cell, String label) {
    final rect = Rect.fromLTWH(o.dx, o.dy, cell * 10, cell * 10);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(6), const Radius.circular(8)), Paint()..color = seaDark);
    canvas.drawRect(rect, Paint()..color = sea);
    // Gentle wave lines.
    final wave = Paint()
      ..color = const Color(0x1AFFFFFF)
      ..strokeWidth = 1;
    for (var y = rect.top + cell / 2; y < rect.bottom; y += cell) {
      final path = Path()..moveTo(rect.left, y);
      for (var x = rect.left; x <= rect.right; x += 6) {
        path.lineTo(x, y + sin(x * 0.08 + game.time * 2 + y) * 1.5);
      }
      canvas.drawPath(path, wave..style = PaintingStyle.stroke);
    }
    final line = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 1;
    for (var k = 0; k <= 10; k++) {
      canvas.drawLine(Offset(o.dx + k * cell, o.dy), Offset(o.dx + k * cell, rect.bottom), line);
      canvas.drawLine(Offset(o.dx, o.dy + k * cell), Offset(rect.right, o.dy + k * cell), line);
    }
    drawCenteredText(canvas, label, Offset(rect.center.dx, rect.top - 18), size: cell > 20 ? 15 : 12, color: const Color(0xDDFFFFFF));
  }

  void _ship(Canvas canvas, Ship s, Offset Function(int) at, double cell, {bool sunk = false, double alpha = 1}) {
    final a = at(s.cells.first), b = at(s.cells.last);
    final rect = Rect.fromPoints(a, b).inflate(cell * 0.38);
    final r = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.38));
    canvas.drawRRect(r, Paint()..color = (sunk ? const Color(0xFF5D4037) : const Color(0xFF90A4AE)).withValues(alpha: alpha));
    canvas.drawRRect(r, Paint()
      ..color = const Color(0xFF37474F).withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  void _peg(Canvas canvas, Offset c, double cell, bool hit) {
    if (hit) {
      canvas.drawCircle(c, cell * 0.28, Paint()..color = const Color(0xFFFF5722));
      canvas.drawCircle(c, cell * 0.14, Paint()..color = const Color(0xFFFFE082));
    } else {
      canvas.drawCircle(c, cell * 0.16, Paint()..color = const Color(0xCCFFFFFF));
    }
  }

  void _button(Canvas canvas, Offset at, String label, Color fill) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 130, height: 48), const Radius.circular(24));
    canvas.drawRRect(r, Paint()..color = fill);
    drawCenteredText(canvas, label, at, size: 18, color: fill.a > 0.9 ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
  }
}
