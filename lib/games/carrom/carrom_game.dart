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
import 'carrom_logic.dart';

/// Carrom: flick the striker to pocket your white coins before the
/// computer pockets its black ones.
class CarromGame extends FlameGame with DragCallbacks, MiniGame<World> {
  CarromGame({Random? rng}) : ai = CarromAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardY = -10;
  static const double maxPull = 140;

  final CarromMatch match = CarromMatch();
  final CarromAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  ShotOutcome? _shot;
  bool aiming = false;
  bool sliding = false;
  Vector2? dragStart;
  Vector2? dragNow;
  double _aiTimer = 0;
  double? _endTimer;
  int _knocks = 0;
  String banner = '';
  double time = 0;

  CarromBoard get board => match.board;

  @override
  String get scoreKey => 'carrom';

  @override
  Color backgroundColor() => const Color(0xFF3E2723);

  /// Board space (centred on the board) from world space.
  static Vector2 toBoard(Vector2 w) => Vector2(w.x, w.y - boardY);

  bool get settled => _shot == null && !board.moving;
  bool get yourTurn => match.playerTurn && settled && _endTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CarromView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    match.board.reset();
    match
      ..playerTurn = true
      ..playerCoins = 0
      ..computerCoins = 0
      ..queenOwner = null
      ..queenPending = false;
    _shot = null;
    _endTimer = null;
    banner = '';
    _knocks = 0;
    board.placeStriker(0, bottom: true);
    _announce();
  }

  void _announce() {
    status.value = match.playerTurn ? 'Your turn: slide the striker, then drag back to shoot' : 'Computer is lining up…';
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!yourTurn || paused) return;
    final p = toBoard(camera.globalToLocal(event.canvasPosition));
    dragStart = p;
    dragNow = p.clone();
    if ((p - board.striker.pos).length < CarromBoard.strikerRadius + 18) {
      aiming = true;
    } else if ((p.y - CarromBoard.baseline).abs() < 40) {
      sliding = true;
      board.placeStriker(p.x, bottom: true);
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragStart == null) return;
    final p = toBoard(camera.globalToLocal(event.canvasEndPosition));
    dragNow = p;
    if (sliding) board.placeStriker(p.x, bottom: true);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final a = dragStart, b = dragNow;
    final wasAiming = aiming;
    aiming = sliding = false;
    dragStart = dragNow = null;
    if (!wasAiming || a == null || b == null) return;
    final pull = a - b;
    final power = (pull.length / maxPull).clamp(0.0, 1.0);
    if (power < 0.06) return;
    shoot(pull.normalized() * (power * CarromBoard.maxSpeed));
  }

  /// The aim from the current drag: direction and power 0–1.
  (Vector2, double)? get aim {
    final a = dragStart, b = dragNow;
    if (!aiming || a == null || b == null) return null;
    final pull = a - b;
    if (pull.length < 4) return null;
    return (pull.normalized(), (pull.length / maxPull).clamp(0.0, 1.0));
  }

  void shoot(Vector2 velocity) {
    board.shoot(velocity);
    _shot = ShotOutcome();
    sfx(Sfx.hit);
    buzz();
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 2) endGame();
      return;
    }

    final shot = _shot;
    if (shot != null) {
      final before = shot.pocketed.length + (shot.strikerPocketed ? 1 : 0);
      board.step(min(dt, 1 / 30), shot);
      if (board.knocks > _knocks) {
        _knocks = board.knocks;
        sfx(Sfx.click, volume: 0.5);
      }
      if (shot.pocketed.length + (shot.strikerPocketed ? 1 : 0) > before) {
        sfx(shot.strikerPocketed && shot.pocketed.length == before ? Sfx.error : Sfx.drop);
      }
      if (!board.moving) {
        _shot = null;
        _settle(shot);
      }
      return;
    }

    if (!match.playerTurn) {
      _aiTimer += dt;
      if (_aiTimer > 0.7) {
        _aiTimer = 0;
        final (x, v) = ai.choose(match);
        board.placeStriker(x, bottom: false);
        shoot(v);
      }
    }
  }

  void _settle(ShotOutcome o) {
    final byPlayer = match.playerTurn;
    final coinsBefore = match.playerCoins;
    final queenBefore = match.queenOwner;
    final note = match.settle(o);
    final gained = match.playerCoins - coinsBefore;
    if (gained > 0) addScore(10 * gained);
    if (gained < 0) shake(4);
    if (match.queenOwner == true && queenBefore == null) {
      addScore(30);
      sfx(Sfx.levelup);
    }
    if (note.isNotEmpty) {
      world.add(FloatingText(note, at: Vector2(0, boardY - 20), color: const Color(0xFFFFE08A), fontSize: 22, rise: 40, life: 1.4));
    } else if (byPlayer && o.count(DiscKind.white) > 0) {
      world.add(FloatingText('+${10 * o.count(DiscKind.white)}', at: Vector2(0, boardY - 20), color: const Color(0xFFFFE08A), fontSize: 24));
    }
    final won = match.playerWon;
    if (won != null) {
      banner = won ? 'You win!' : 'Computer wins';
      if (won) {
        addScore(100);
        world.add(Burst(at: Vector2(0, boardY), color: const Color(0xFFFFE08A), count: 40, speed: 240, size: 5));
      }
      sfx(won ? Sfx.win : Sfx.lose);
      status.value = banner;
      _endTimer = 0;
      return;
    }
    board.placeStriker(0, bottom: match.playerTurn);
    _aiTimer = 0;
    _announce();
  }
}

class CarromView extends Component with HasGameReference<CarromGame> {
  static const double h = CarromBoard.half;

  @override
  void render(Canvas canvas) {
    final g = game;
    canvas.save();
    canvas.translate(0, CarromGame.boardY);
    _board(canvas);
    for (final d in g.board.discs) {
      if (d.pocketed) continue;
      _disc(canvas, d);
    }
    _aim(canvas);
    canvas.restore();
    _scores(canvas);
    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, const Offset(0, CarromGame.boardY), fill: const Color(0xEE3E2723));
  }

  void _board(Canvas canvas) {
    final frame = Rect.fromCenter(center: Offset.zero, width: h * 2 + 36, height: h * 2 + 36);
    canvas.drawRRect(RRect.fromRectAndRadius(frame.shift(const Offset(0, 6)), const Radius.circular(14)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(RRect.fromRectAndRadius(frame, const Radius.circular(14)), Paint()..color = const Color(0xFF5D4037));
    final play = Rect.fromCenter(center: Offset.zero, width: h * 2, height: h * 2);
    canvas.drawRect(play, Paint()..color = const Color(0xFFF3D9A4));
    final ink = Paint()
      ..color = const Color(0xFF6D4C41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    // Baselines on all four sides, with red circles at the ends.
    for (var side = 0; side < 4; side++) {
      canvas.save();
      canvas.rotate(side * pi / 2);
      const y = CarromBoard.baseline;
      canvas.drawLine(const Offset(-CarromBoard.baselineHalf, y - 9), const Offset(CarromBoard.baselineHalf, y - 9), ink);
      canvas.drawLine(const Offset(-CarromBoard.baselineHalf, y + 9), const Offset(CarromBoard.baselineHalf, y + 9), ink);
      for (final x in [-CarromBoard.baselineHalf, CarromBoard.baselineHalf]) {
        canvas.drawCircle(Offset(x, y), 9, Paint()..color = const Color(0xFFC62828));
        canvas.drawCircle(Offset(x, y), 9, ink);
      }
      // Corner arrows toward the pockets.
      canvas.drawLine(const Offset(h - 60, h - 60), const Offset(h - 110, h - 110), ink);
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, 50, ink);
    canvas.drawCircle(Offset.zero, 12, ink);
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      canvas.drawLine(Offset(cos(a) * 14, sin(a) * 14), Offset(cos(a) * 46, sin(a) * 46), Paint()
        ..color = const Color(0x33C62828)
        ..strokeWidth = 4);
    }
    for (final p in CarromBoard.pockets) {
      canvas.drawCircle(p.toOffset(), CarromBoard.pocketRadius + 2, Paint()..color = const Color(0xFF3E2723));
      canvas.drawCircle(p.toOffset(), CarromBoard.pocketRadius - 2, Paint()..color = const Color(0xFF1B0F0B));
    }
  }

  void _disc(Canvas canvas, Disc d) {
    final c = d.pos.toOffset();
    final r = d.radius;
    final (fill, ring) = switch (d.kind) {
      DiscKind.white => (const Color(0xFFFFF8E1), const Color(0xFFD7C9A0)),
      DiscKind.black => (const Color(0xFF3B3B3B), const Color(0xFF1C1C1C)),
      DiscKind.queen => (const Color(0xFFE53935), const Color(0xFFB71C1C)),
      DiscKind.striker => (const Color(0xFFFFFDF6), const Color(0xFF1565C0)),
    };
    canvas.drawCircle(c.translate(1.5, 2.5), r, Paint()..color = const Color(0x44000000));
    canvas.drawCircle(c, r, Paint()..color = fill);
    canvas.drawCircle(c, r * 0.68, Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = d.kind == DiscKind.striker ? 2.5 : 1.5);
    canvas.drawCircle(c, r, Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2);
    if (d.kind == DiscKind.striker && game.yourTurn) {
      canvas.drawCircle(c, r + 5 + sin(game.time * 5) * 1.5, Paint()
        ..color = const Color(0xAA1565C0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  void _aim(Canvas canvas) {
    final a = game.aim;
    if (a == null) return;
    final (dir, power) = a;
    final s = game.board.striker.pos.toOffset();
    final colour = Color.lerp(const Color(0xFF2E7D32), const Color(0xFFC62828), power)!;
    final len = 60 + power * 220;
    for (var t = 22.0; t < len; t += 10) {
      canvas.drawCircle(s + dir.toOffset() * t, 2.6, Paint()..color = colour);
    }
    // Pull-back band.
    canvas.drawLine(s, s - dir.toOffset() * (power * 50), Paint()
      ..color = const Color(0x886D4C41)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round);
  }

  void _scores(Canvas canvas) {
    final g = game;
    final m = g.match;
    _row(canvas, 'Computer', m.computerCoins, const Color(0xFF3B3B3B), CarromGame.boardY - h - 52, !m.playerTurn, queen: m.queenOwner == false);
    _row(canvas, 'You', m.playerCoins, const Color(0xFFFFF8E1), CarromGame.boardY + h + 52, m.playerTurn, queen: m.queenOwner == true);
  }

  void _row(Canvas canvas, String name, int coins, Color colour, double y, bool active, {bool queen = false}) {
    drawCenteredText(canvas, name, Offset(-150, y), size: 16, color: active ? const Color(0xFFFFE08A) : const Color(0xCCFFFFFF));
    for (var k = 0; k < 9; k++) {
      final c = Offset(-100 + k * 22.0, y);
      canvas.drawCircle(c, 8, Paint()..color = k < coins ? colour : const Color(0x22FFFFFF));
    }
    if (queen) canvas.drawCircle(Offset(-100 + 9 * 22.0 + 6, y), 8, Paint()..color = const Color(0xFFE53935));
  }
}
