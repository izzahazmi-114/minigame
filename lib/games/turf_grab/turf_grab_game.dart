import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'turf_logic.dart';

/// Turf Grab: paint loops to claim ground from three computer rivals.
class TurfGrabGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  TurfGrabGame({Random? rng}) : turf = Turf(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 13;
  static const double tickTime = 0.11;

  /// Colours by painter id (index 0 unused).
  static const List<Color> colours = [Color(0x00000000), Color(0xFF2F80ED), Color(0xFFFF8A3D), Color(0xFFB45FE0), Color(0xFF2EBD85)];
  static const List<String> names = ['', 'You', 'Orange', 'Violet', 'Mint'];

  final Turf turf;
  final ValueNotifier<String> status = ValueNotifier('');

  late final Vector2 origin = Vector2(-turf.width * cell / 2, 10 - turf.height * cell / 2);

  double _tick = 0;
  double _bestShare = 0;
  int knockouts = 0;
  Vector2 _drag = Vector2.zero();
  double? _endTimer;
  String banner = '';

  /// How far the heads are between their last cell and the next (0–1).
  double get tickFraction => (_tick / tickTime).clamp(0.0, 1.0);

  @override
  String get scoreKey => 'turf_grab';

  @override
  Color backgroundColor() => const Color(0xFF1C2333);

  Vector2 cellCenter(int x, int y) => origin + Vector2((x + 0.5) * cell, (y + 0.5) * cell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(TurfView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    turf.reset();
    _tick = 0;
    _bestShare = turf.share(1);
    knockouts = 0;
    _endTimer = null;
    banner = '';
    _updateStatus();
  }

  double get bestPercent => _bestShare * 100;

  void _updateStatus() => status.value = 'Your ground ${(turf.share(1) * 100).toStringAsFixed(1)}%';

  void steer(Dir d) {
    if (isGameOver.value || paused || _endTimer != null) return;
    turf.steer(turf.player, d);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _drag = Vector2.zero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    _drag += event.canvasDelta;
    if (_drag.length > 22) {
      steer(_dirFor(_drag));
      _drag = Vector2.zero();
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    final p = turf.player;
    final delta = camera.globalToLocal(event.canvasPosition) - cellCenter(p.x, p.y);
    if (delta.length < cell) return;
    steer(_dirFor(delta));
  }

  static Dir _dirFor(Vector2 v) => v.x.abs() > v.y.abs() ? (v.x > 0 ? Dir.right : Dir.left) : (v.y > 0 ? Dir.down : Dir.up);

  static final Map<LogicalKeyboardKey, Dir> _keys = {
    LogicalKeyboardKey.arrowUp: Dir.up,
    LogicalKeyboardKey.arrowDown: Dir.down,
    LogicalKeyboardKey.arrowLeft: Dir.left,
    LogicalKeyboardKey.arrowRight: Dir.right,
    LogicalKeyboardKey.keyW: Dir.up,
    LogicalKeyboardKey.keyS: Dir.down,
    LogicalKeyboardKey.keyA: Dir.left,
    LogicalKeyboardKey.keyD: Dir.right,
  };

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final d = _keys[event.logicalKey];
    if (d == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent) steer(d);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.4) endGame();
      return;
    }

    turf.updateRespawns(dt);
    _tick += dt;
    if (_tick < tickTime) return;
    _tick -= tickTime;

    final ev = turf.tick();
    for (final (victim, by) in ev.knockouts) {
      final p = turf.painters[victim - 1];
      final at = cellCenter(p.prevX, p.prevY);
      world.add(Burst(at: at, color: colours[victim], count: 22, speed: 180, size: 5));
      if (by == 1 && victim != 1) {
        knockouts++;
        addScore(50);
        buzz(heavy: true);
        sfx(Sfx.explosion, volume: 0.6);
        world.add(FloatingText('Knockout! +50', at: at - Vector2(0, 20), color: const Color(0xFFFFFFFF)));
      }
      if (victim == 1) {
        shake(10);
        sfx(Sfx.crash);
        banner = by == 0 ? 'Crashed!' : 'Cut by ${names[by]}!';
        status.value = banner;
        _endTimer = 0;
        return;
      }
    }
    final gained = ev.captured[1];
    if (gained != null) {
      buzz();
      sfx(gained >= 20 ? Sfx.success : Sfx.coin);
      final p = turf.player;
      world.add(FloatingText('+$gained', at: cellCenter(p.x, p.y) - Vector2(0, 18), color: const Color(0xFFFFFFFF), fontSize: 18));
    }

    // Score tracks the most ground you've held: 10 points per percent.
    final share = turf.share(1);
    if (share > _bestShare) {
      final points = (share * 1000).floor() - (_bestShare * 1000).floor();
      if (points > 0) addScore(points);
      _bestShare = share;
    }
    _updateStatus();
  }
}

class TurfView extends Component with HasGameReference<TurfGrabGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.turf;
    const c = TurfGrabGame.cell;
    final o = g.origin;
    final field = Rect.fromLTWH(o.x, o.y, t.width * c, t.height * c);

    canvas.drawRRect(RRect.fromRectAndRadius(field.inflate(8), const Radius.circular(12)), Paint()..color = const Color(0xFF0F1420));
    canvas.drawRect(field, Paint()..color = const Color(0xFFEDEFF5));
    final dots = Paint()..color = const Color(0xFFD9DCE6);
    for (var y = 0; y < t.height; y += 2) {
      for (var x = 0; x < t.width; x += 2) {
        canvas.drawCircle(g.cellCenter(x, y).toOffset(), 1.2, dots);
      }
    }

    // Ground, then trails.
    final ground = [for (final col in TurfGrabGame.colours) Paint()..color = col];
    for (var i = 0; i < t.owner.length; i++) {
      final id = t.owner[i];
      if (id == 0) continue;
      canvas.drawRect(Rect.fromLTWH(o.x + (i % t.width) * c, o.y + (i ~/ t.width) * c, c + 0.5, c + 0.5), ground[id]);
    }
    for (var i = 0; i < t.trailOf.length; i++) {
      final id = t.trailOf[i];
      if (id == 0) continue;
      final r = Rect.fromLTWH(o.x + (i % t.width) * c, o.y + (i ~/ t.width) * c, c, c).deflate(2);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = TurfGrabGame.colours[id].withValues(alpha: 0.55));
    }

    // Heads glide between cells.
    final f = g.tickFraction;
    for (final p in t.painters) {
      if (!p.alive) continue;
      final a = g.cellCenter(p.prevX, p.prevY), b = g.cellCenter(p.x, p.y);
      // Draw one step behind the logic so motion is smooth and continuous.
      final pos = (a + (b - a) * f).toOffset();
      final col = TurfGrabGame.colours[p.id];
      canvas.drawCircle(pos.translate(0, 2), c * 0.75, Paint()..color = const Color(0x44000000));
      canvas.drawCircle(pos, c * 0.75, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(pos, c * 0.58, Paint()..color = col);
      final ex = p.dir.dx * 2.5, ey = p.dir.dy * 2.5;
      for (final s in [-1, 1]) {
        final eye = pos + Offset(ex + p.dir.dy * 3.0 * s, ey + p.dir.dx * 3.0 * s);
        canvas.drawCircle(eye, 2, Paint()..color = const Color(0xFFFFFFFF));
      }
      if (p.id == 1) {
        canvas.drawCircle(pos, c * 0.95 + sin(_time * 6), Paint()
          ..color = const Color(0xAAFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      }
    }

    // Leaderboard above the field.
    final ranks = [for (final p in t.painters) (p.id, t.share(p.id))]..sort((a, b) => b.$2.compareTo(a.$2));
    for (var k = 0; k < ranks.length; k++) {
      final (id, share) = ranks[k];
      final x = field.left + 48 + k * (field.width - 96) / max(1, ranks.length - 1);
      final y = field.top - 26;
      canvas.drawCircle(Offset(x - 26, y), 6, Paint()..color = TurfGrabGame.colours[id]);
      drawCenteredText(canvas, '${(share * 100).toStringAsFixed(0)}%', Offset(x + 2, y),
          color: id == 1 ? const Color(0xFFFFFFFF) : const Color(0xAAFFFFFF), size: 14);
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, field.center);
  }
}
