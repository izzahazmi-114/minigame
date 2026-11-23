import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/mini_game.dart';
import 'hockey_logic.dart';

/// Air Hockey: two players on one phone, or you against the computer.
class AirHockeyGame extends FlameGame with DragCallbacks, TapCallbacks, MiniGame<World> {
  AirHockeyGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double goalPause = 1.1;

  static const List<String> menuLabels = ['2 Players', 'vs Computer · Easy', 'vs Computer · Normal', 'vs Computer · Hard'];
  static Offset menuButton(int i) => Offset(0, -40 + i * 76.0);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Null while choosing how to play.
  AirHockey? hockey;
  double time = 0;
  double _pause = 0;
  int? lastGoal;
  double? _endTimer;

  /// Which player each finger is moving.
  final Map<int, int> _fingers = {};

  @override
  String get scoreKey => 'air_hockey';

  @override
  Color backgroundColor() => const Color(0xFF0D1B2A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(AirHockeyView());
    await loadBest();
    resetGame();
  }

  HockeyLevel? _lastMode;
  bool _picked = false;

  @override
  void resetGame() {
    _endTimer = null;
    _fingers.clear();
    lastGoal = null;
    // Play again keeps the same mode.
    if (_picked) {
      start(_lastMode);
    } else {
      hockey = null;
      status.value = 'Choose how to play';
    }
  }

  /// Starts a match: [level] null for two players.
  void start(HockeyLevel? level) {
    _picked = true;
    _lastMode = level;
    hockey = AirHockey(bot: level, rng: rng);
    _pause = 0.8;
    sfx(Sfx.select);
  }

  Offset _local(Vector2 canvasPos) => camera.globalToLocal(canvasPos).toOffset();

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || hockey != null) return;
    final p = _local(event.canvasPosition);
    for (var i = 0; i < menuLabels.length; i++) {
      final b = menuButton(i);
      if ((p.dx - b.dx).abs() < 150 && (p.dy - b.dy).abs() < 30) {
        start(i == 0 ? null : HockeyLevel.values[i - 1]);
        return;
      }
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final h = hockey;
    if (h == null) return;
    final p = _local(event.canvasPosition);
    final player = h.bot != null ? 0 : (p.dy > 0 ? 0 : 1);
    _fingers[event.pointerId] = player;
    h.setTarget(player, p);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final player = _fingers[event.pointerId];
    if (player == null) return;
    hockey?.setTarget(player, _local(event.canvasEndPosition));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _fingers.remove(event.pointerId);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _fingers.remove(event.pointerId);
  }

  /// Moves player [p]'s paddle toward [at] (as a finger would).
  void moveTo(int p, Offset at) => hockey?.setTarget(p, at);

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    final h = hockey;
    if (h == null || isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.8) endGame();
      return;
    }
    if (_pause > 0) {
      _pause = max(0, _pause - dt);
      _status(h);
      return;
    }
    final ev = h.update(min(dt, 1 / 30));
    if (ev.paddleHit) sfx(Sfx.hit, volume: 0.5);
    if (ev.wallHit) sfx(Sfx.click, volume: 0.35);
    final g = ev.goal;
    if (g != null) {
      lastGoal = g;
      _pause = goalPause;
      final mine = h.bot == null || g == 0;
      sfx(mine ? Sfx.cheer : Sfx.error);
      shake(10);
      buzz(heavy: true);
      world.add(Burst(at: Vector2(0, g == 0 ? -AirHockey.halfH : AirHockey.halfH), color: g == 0 ? const Color(0xFF29B6F6) : const Color(0xFFFF5252), count: 36, speed: 240, size: 5));
      if (h.bot != null && g == 0) addScore(50);
      if (h.over) {
        final won = h.winner == 0;
        if (h.bot != null && won) addScore(switch (h.bot!) { HockeyLevel.easy => 300, HockeyLevel.normal => 600, HockeyLevel.hard => 1000 });
        sfx(h.bot == null || won ? Sfx.win : Sfx.lose);
        _endTimer = 0;
      }
    }
    _status(h);
  }

  void _status(AirHockey h) {
    final names = h.bot == null ? ('Blue', 'Red') : ('You', 'Computer');
    if (h.over) {
      status.value = '${h.winner == 0 ? names.$1 : names.$2} wins ${h.score[0]}–${h.score[1]}!';
    } else {
      status.value = '${names.$1} ${h.score[0]} – ${h.score[1]} ${names.$2} · first to ${AirHockey.winScore}';
    }
  }
}

class AirHockeyView extends Component with HasGameReference<AirHockeyGame> {
  static const Color blue = Color(0xFF29B6F6);
  static const Color red = Color(0xFFFF5252);
  static const Color ink = Color(0xFFFFFFFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    final h = g.hockey;
    _table(canvas);
    if (h == null) {
      _menu(canvas);
      return;
    }
    // Big scores in each half, facing each player.
    canvas.save();
    canvas.translate(-140, -40);
    canvas.rotate(pi);
    drawCenteredText(canvas, '${h.score[1]}', Offset.zero, size: 48, color: red.withValues(alpha: 0.35));
    canvas.restore();
    drawCenteredText(canvas, '${h.score[0]}', const Offset(140, 40), size: 48, color: blue.withValues(alpha: 0.35));

    // Puck with a soft shadow.
    canvas.drawCircle(h.puck.translate(3, 5), AirHockey.puckR, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(h.puck, AirHockey.puckR, Paint()..color = const Color(0xFF212121));
    canvas.drawCircle(h.puck, AirHockey.puckR - 5, Paint()
      ..color = const Color(0xFFFFD54F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    for (var p = 0; p < 2; p++) {
      final c = h.paddles[p];
      final col = p == 0 ? blue : red;
      canvas.drawCircle(c.translate(3, 6), AirHockey.paddleR, Paint()..color = const Color(0x55000000));
      canvas.drawCircle(c, AirHockey.paddleR, Paint()..color = col);
      canvas.drawCircle(c, AirHockey.paddleR - 9, Paint()..color = Color.lerp(col, const Color(0xFF000000), 0.25)!);
      canvas.drawCircle(c, 12, Paint()..color = Color.lerp(col, const Color(0xFFFFFFFF), 0.4)!);
    }

    if (g._pause > 0 && g.lastGoal != null && !h.over) {
      drawBanner(canvas, 'GOAL!', Offset.zero, color: g.lastGoal == 0 ? blue : red);
    } else if (g._pause > 0 && g.lastGoal == null) {
      drawCenteredText(canvas, h.bot == null ? 'Each player drags a paddle' : 'Drag your blue paddle', const Offset(0, 40), size: 18, color: ink);
    }
    if (h.over) {
      final names = h.bot == null ? ('Blue wins!', 'Red wins!') : ('You win!', 'Computer wins');
      drawBanner(canvas, h.winner == 0 ? names.$1 : names.$2, Offset.zero, color: h.winner == 0 ? blue : red);
    }
  }

  void _table(Canvas canvas) {
    const w = AirHockey.halfW, hh = AirHockey.halfH;
    final rink = RRect.fromRectAndRadius(const Rect.fromLTRB(-w, -hh, w, hh), const Radius.circular(40));
    canvas.drawRRect(rink.inflate(10), Paint()..color = const Color(0xFF455A64));
    canvas.drawRRect(rink, Paint()..color = const Color(0xFFE3F2FD));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawLine(const Offset(-w, 0), const Offset(w, 0), line..color = const Color(0x55E53935));
    canvas.drawCircle(Offset.zero, 60, line..color = const Color(0x55E53935));
    // Goal creases and mouths.
    for (final s in [-1.0, 1.0]) {
      final col = s > 0 ? blue : red;
      canvas.drawArc(Rect.fromCircle(center: Offset(0, s * hh), radius: 80), s > 0 ? pi : 0, pi, false, line..color = col.withValues(alpha: 0.5));
      canvas.drawRect(Rect.fromCenter(center: Offset(0, s * (hh + 5)), width: AirHockey.goalHalf * 2, height: 12), Paint()..color = const Color(0xFF263238));
    }
    // Air holes.
    final dot = Paint()..color = const Color(0x22000000);
    for (var x = -w + 20; x < w; x += 30) {
      for (var y = -hh + 20; y < hh; y += 30) {
        canvas.drawCircle(Offset(x, y), 1.5, dot);
      }
    }
  }

  void _menu(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTRB(-210, -380, 210, 380), Paint()..color = const Color(0xAA0D1B2A));
    drawCenteredText(canvas, '🏒', const Offset(0, -230), size: 70);
    drawCenteredText(canvas, 'Air Hockey', const Offset(0, -160), size: 38, color: ink);
    drawCenteredText(canvas, 'First to ${AirHockey.winScore} goals wins', const Offset(0, -118), size: 16, color: ink.withValues(alpha: 0.8), weight: FontWeight.w600);
    for (var i = 0; i < AirHockeyGame.menuLabels.length; i++) {
      final at = AirHockeyGame.menuButton(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 290, height: 58), const Radius.circular(29));
      canvas.drawRRect(r, Paint()..color = i == 0 ? const Color(0xFFFFD54F) : blue.withValues(alpha: 0.85 - i * 0.1));
      drawCenteredText(canvas, AirHockeyGame.menuLabels[i], at, size: 18, color: i == 0 ? const Color(0xFF3E2723) : ink);
    }
  }
}
