import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'congkak_logic.dart';

/// Congkak: the Malaysian seed-sowing board game, against the computer.
class CongkakGame extends FlameGame with TapCallbacks, MiniGame<World> {
  CongkakGame({Random? rng}) : ai = CongkakAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double holeRadius = 27;
  static const double rowGap = 66;
  static const double centerY = 30;

  final Congkak board = Congkak();
  final CongkakAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  /// What the screen shows; it catches up with [board] one event at a time.
  final List<int> shown = List.filled(Congkak.pitCount, 0);
  final List<SowEvent> _queue = [];
  double _eventTimer = 0;
  double _thinkTimer = 0;

  /// The hole the computer has chosen, shown glowing for a moment before it
  /// starts sowing so you can see where its move began.
  int? aiPick;
  double _pickTimer = 0;
  double time = 0;
  double? _endTimer;
  bool _finished = false;
  int _scored = 0;

  /// Seeds currently in the hand and where the hand is.
  int inHand = 0;
  Vector2 handPos = Vector2.zero();
  Vector2 handTarget = Vector2.zero();

  /// Which side the hand belongs to, for its colour.
  Side handSide = Side.player;
  String banner = '';

  @override
  String get scoreKey => 'congkak';

  @override
  Color backgroundColor() => const Color(0xFF3B2416);

  bool get animating => _queue.isNotEmpty || inHand > 0;
  bool get playerCanMove => !animating && !board.over && board.turn == Side.player && !isGameOver.value;

  /// Where hole [i] sits on screen.
  static Vector2 pitPos(int i) {
    if (i == Congkak.playerStore) return Vector2(0, centerY - rowGap * 3 - 84);
    if (i == Congkak.computerStore) return Vector2(0, centerY + rowGap * 3 + 84);
    if (i < 7) return Vector2(58, centerY + rowGap * 3 - i * rowGap);
    return Vector2(-58, centerY - rowGap * 3 + (i - 8) * rowGap);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CongkakView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    board.reset();
    shown.setAll(0, board.pits);
    _queue.clear();
    inHand = 0;
    _scored = 0;
    _endTimer = null;
    _finished = false;
    _thinkTimer = 0;
    aiPick = null;
    banner = '';
    handPos = pitPos(3);
    handTarget = handPos.clone();
    _updateStatus();
  }

  void _updateStatus() {
    if (board.over) {
      status.value = switch (board.winner) {
        Side.player => 'You win!',
        Side.computer => 'Computer wins',
        null => 'Draw',
      };
    } else if (animating) {
      status.value = handSide == Side.player ? 'Sowing…' : 'Computer is sowing…';
    } else {
      status.value = board.turn == Side.player ? 'Your turn' : "Computer's turn";
    }
  }

  void play(int pit) {
    final mover = board.turn;
    _queue.addAll(board.move(pit));
    handSide = mover;
    handPos = pitPos(pit);
    if (!board.over && board.turn == mover) {
      _queue.add(const SowEvent(SowKind.sweep, -1, count: 0)); // Marker: go again.
    }
    _updateStatus();
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!playerCanMove || paused) return;
    final p = camera.globalToLocal(event.canvasPosition);
    for (final i in Congkak.holesOf(Side.player)) {
      if (pitPos(i).distanceTo(p) < holeRadius + 10) {
        if (board.pits[i] > 0) {
          buzz();
          sfx(Sfx.select);
          play(i);
        }
        return;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;

    handPos += (handTarget - handPos) * min(1.0, dt * 18);

    if (_queue.isNotEmpty) {
      _eventTimer -= dt;
      while (_eventTimer <= 0 && _queue.isNotEmpty) {
        _apply(_queue.removeAt(0));
      }
      if (_queue.isEmpty) _updateStatus();
      return;
    }

    final total = shown[Congkak.playerStore];
    if (total > _scored) {
      addScore(total - _scored);
      _scored = total;
    }

    if (board.over) {
      if (!_finished) {
        _finished = true;
        _finish();
      }
      final t = _endTimer = (_endTimer ?? 0) + dt;
      if (t > 1.6) endGame();
      return;
    }

    if (board.turn == Side.computer) {
      final pick = aiPick;
      if (pick != null) {
        _pickTimer += dt;
        if (_pickTimer > 0.8) {
          aiPick = null;
          play(pick);
        }
        return;
      }
      _thinkTimer += dt;
      if (_thinkTimer > 0.9) {
        _thinkTimer = 0;
        _pickTimer = 0;
        aiPick = ai.choose(board);
        sfx(Sfx.select, volume: 0.5);
        status.value = 'Computer picks a hole…';
      }
    }
  }

  void _finish() {
    final winner = board.winner;
    final bonus = winner == Side.player ? 50 : (winner == null ? 20 : 0);
    banner = switch (winner) {
      Side.player => 'You win!',
      Side.computer => 'Computer wins',
      null => 'Draw!',
    };
    sfx(winner == Side.player ? Sfx.win : (winner == null ? Sfx.ding : Sfx.lose));
    if (bonus > 0) {
      addScore(bonus);
      world.add(FloatingText('+$bonus', at: pitPos(Congkak.playerStore) + Vector2(0, 50), color: const Color(0xFFFFD447), fontSize: 30));
    }
    _updateStatus();
  }

  void _apply(SowEvent e) {
    // The computer sows slower, so its moves can be followed.
    final slow = handSide == Side.computer ? 1.7 : 1.0;
    final pace = (_queue.length > 50 ? 0.06 : 0.12) * slow;
    switch (e.kind) {
      case SowKind.pickup:
        shown[e.pit] = 0;
        inHand = e.count;
        handTarget = pitPos(e.pit);
        sfx(Sfx.shuffle, volume: 0.5);
        _eventTimer += 0.3 * slow;
      case SowKind.drop:
        shown[e.pit]++;
        inHand--;
        sfx(Sfx.click, volume: 0.45);
        handTarget = pitPos(e.pit);
        _eventTimer += pace;
      case SowKind.capture:
        final from = e.from!;
        shown[from] = 0;
        shown[e.pit] += e.count;
        handTarget = pitPos(e.pit);
        if (e.count > 1) {
          world.add(Burst(at: pitPos(from), color: const Color(0xFFFFD447), count: 14, speed: 140));
          world.add(FloatingText('Tembak! +${e.count + 1}', at: pitPos(from) - Vector2(0, 30), color: const Color(0xFFFFD447)));
          if (handSide == Side.player) buzz();
          sfx(Sfx.coin);
        }
        _eventTimer += 0.4 * slow;
      case SowKind.sweep:
        if (e.pit < 0) {
          // Last seed in the store: show "go again" and keep the turn.
          world.add(FloatingText('Go again!', at: pitPos(Congkak.storeOf(handSide)) + Vector2(0, 46), color: const Color(0xFFB6F09C)));
          _eventTimer += 0.4 * slow;
          break;
        }
        shown[e.from!] = 0;
        shown[e.pit] += e.count;
        _eventTimer += 0.3 * slow;
    }
  }
}

/// Draws the carved board, the holes, every seed and the hand.
class CongkakView extends Component with HasGameReference<CongkakGame> {
  double _time = 0;

  static const _seedColors = [
    Color(0xFFF5E6C8),
    Color(0xFFE8C9A0),
    Color(0xFFFFF3DD),
    Color(0xFFD9B48A),
  ];

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final top = CongkakGame.pitPos(Congkak.playerStore);
    final bottom = CongkakGame.pitPos(Congkak.computerStore);

    // A boat-shaped wooden board.
    final boardRect = Rect.fromLTRB(-118, top.y - 54, 118, bottom.y + 54);
    final shape = RRect.fromRectAndRadius(boardRect, const Radius.circular(110));
    canvas.drawRRect(shape.shift(const Offset(0, 10)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFB0703A), Color(0xFF8A4F24), Color(0xFFB0703A)],
        ).createShader(boardRect),
    );
    // Wood grain.
    final grain = Paint()
      ..color = const Color(0x22000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var x = -100.0; x <= 100; x += 14) {
      final path = Path()..moveTo(x, boardRect.top + 40);
      for (var y = boardRect.top + 40; y < boardRect.bottom - 40; y += 20) {
        path.lineTo(x + sin(y / 40 + x) * 3, y);
      }
      canvas.drawPath(path, grain);
    }
    canvas.drawRRect(
      shape.deflate(6),
      Paint()
        ..color = const Color(0xFFE0A86A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Side labels.
    _label(canvas, 'YOU', Offset(150, CongkakGame.centerY), const Color(0xFF7FE0C8), 14, rotate: pi / 2);
    _label(canvas, 'COMPUTER', Offset(-150, CongkakGame.centerY), const Color(0xFFFF9C8A), 14, rotate: -pi / 2);

    for (var i = 0; i < Congkak.pitCount; i++) {
      _drawPit(canvas, i);
    }

    // The hole the computer is about to sow from.
    final pick = g.aiPick;
    if (pick != null) {
      final at = CongkakGame.pitPos(pick).toOffset();
      canvas.drawCircle(at, CongkakGame.holeRadius + 6 + sin(g.time * 10) * 2, Paint()
        ..color = const Color(0xFFFF9C8A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
    }

    // The hand carrying seeds.
    if (g.inHand > 0) {
      final p = g.handPos.toOffset().translate(0, -34);
      final color = g.handSide == Side.player ? const Color(0xFF2BB39A) : const Color(0xFFE5604F);
      canvas.drawCircle(p.translate(0, 3), 18, Paint()..color = const Color(0x55000000));
      canvas.drawCircle(p, 18, Paint()..color = color);
      canvas.drawCircle(p, 18, Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      _label(canvas, '${g.inHand}', p, const Color(0xFFFFFFFF), 16);
    }

    if (g.board.over && g.banner.isNotEmpty) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 30), width: 260, height: 70), const Radius.circular(20));
      canvas.drawRRect(r, Paint()..color = const Color(0xDD2A170C));
      _label(canvas, g.banner, const Offset(0, 30), const Color(0xFFFFD447), 30);
    }
  }

  void _drawPit(Canvas canvas, int i) {
    final g = game;
    final c = CongkakGame.pitPos(i).toOffset();
    final store = Congkak.isStore(i);
    final rect = store
        ? Rect.fromCenter(center: c, width: 150, height: 72)
        : Rect.fromCircle(center: c, radius: CongkakGame.holeRadius);

    // Carved hollow: dark rim, lighter bottom.
    canvas.drawOval(rect.inflate(3), Paint()..color = const Color(0xFF5A2F12));
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.3),
          colors: const [Color(0xFF6E3A17), Color(0xFF3E1E0A)],
        ).createShader(rect),
    );

    final side = Congkak.sideOf(i);
    final mine = side == Side.player || i == Congkak.playerStore;
    if (!store && side == Side.player && g.playerCanMove && g.shown[i] > 0) {
      final pulse = 3 + sin(_time * 5) * 2;
      canvas.drawOval(rect.inflate(pulse + 3), Paint()
        ..color = const Color(0xFF7FE0C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }

    // Seeds, scattered the same way every frame.
    final n = g.shown[i];
    final rng = Random(i * 97 + 13);
    final shown = min(n, store ? 60 : 24);
    final seed = Paint();
    for (var k = 0; k < shown; k++) {
      final a = rng.nextDouble() * pi * 2;
      final d = sqrt(rng.nextDouble());
      final ox = cos(a) * d * (rect.width / 2 - 8);
      final oy = sin(a) * d * (rect.height / 2 - 8);
      final p = c.translate(ox, oy);
      seed.color = _seedColors[k % _seedColors.length];
      canvas.drawOval(Rect.fromCenter(center: p.translate(0, 1.5), width: 9, height: 7), Paint()..color = const Color(0x55000000));
      canvas.drawOval(Rect.fromCenter(center: p, width: 9, height: 7), seed);
      canvas.drawLine(p.translate(-2.5, 0), p.translate(2.5, 0), Paint()
        ..color = const Color(0x66704A28)
        ..strokeWidth = 1);
    }

    // Count, outside the board for holes and inside for stores.
    if (store) {
      _label(canvas, '$n', c.translate(0, mine ? -48 : 48), mine ? const Color(0xFF7FE0C8) : const Color(0xFFFF9C8A), 22);
    } else {
      final dx = side == Side.player ? 52.0 : -52.0;
      _label(canvas, '$n', c.translate(dx, 0), const Color(0xFFF5E6C8), 15);
    }
  }

  void _label(Canvas canvas, String text, Offset at, Color color, double size, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: rotate == 0 ? 0 : 3),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }
}
