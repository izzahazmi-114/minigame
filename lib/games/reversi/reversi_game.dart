import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'reversi_logic.dart';

/// Reversi against the computer. You play the dark discs and go first.
class ReversiGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ReversiGame({Random? rng}) : ai = ReversiAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 46;
  static final Vector2 origin = Vector2(-tile * 4, 20 - tile * 4);
  static const double flipTime = 0.32;

  final Reversi reversi = Reversi();
  final ReversiAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Time since each square's disc was placed or flipped, for animation.
  final Map<int, double> anim = {};
  int? lastPlaced;
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';

  @override
  String get scoreKey => 'reversi';

  @override
  Color backgroundColor() => const Color(0xFF0F2A22);

  static Vector2 center(int s) => origin + Vector2((s % 8) * tile + tile / 2, (s ~/ 8) * tile + tile / 2);

  bool get busy => anim.values.any((t) => t < flipTime + 0.15);
  bool get playerCanMove => reversi.turn == 1 && !busy && _endTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ReversiView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    reversi.reset();
    anim.clear();
    lastPlaced = null;
    _thinkTimer = 0;
    _endTimer = null;
    banner = '';
    _refresh();
  }

  void _refresh() {
    if (reversi.isOver) return;
    status.value = reversi.turn == 1 ? 'Your turn' : 'Computer thinking…';
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!playerCanMove || paused) return;
    final p = camera.globalToLocal(event.canvasPosition) - origin;
    final r = (p.y / tile).floor(), c = (p.x / tile).floor();
    if (r < 0 || r > 7 || c < 0 || c > 7) return;
    final s = r * 8 + c;
    if (reversi.flips(s, 1).isEmpty) return;
    _play(s);
  }

  void _play(int s) {
    final byPlayer = reversi.turn == 1;
    final flipped = reversi.play(s);
    anim[s] = 0;
    for (var i = 0; i < flipped.length; i++) {
      // Flip in a ripple outward from the new disc.
      anim[flipped[i]] = -0.04 * (i + 1);
    }
    lastPlaced = s;
    sfx(flipped.length >= 4 ? Sfx.shuffle : Sfx.place);
    if (byPlayer) {
      addScore(flipped.length);
      buzz();
      if (flipped.length >= 4) {
        world.add(FloatingText('+${flipped.length}', at: center(s) - Vector2(0, 30), color: const Color(0xFFFFD447)));
      }
    }
    if ([0, 7, 56, 63].contains(s)) {
      world.add(Burst(at: center(s), color: byPlayer ? const Color(0xFFFFD447) : const Color(0xFFE5404F), count: 16, speed: 150));
    }
    final next = reversi.turn;
    if (!reversi.isOver && next == (byPlayer ? 1 : -1)) {
      status.value = byPlayer ? 'Computer has no move. Go again!' : 'You have no move. Computer goes again';
    } else {
      _refresh();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    for (final k in anim.keys.toList()) {
      anim[k] = anim[k]! + dt;
    }
    if (busy) return;

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.8) endGame();
      return;
    }

    if (reversi.isOver) {
      _finish();
      return;
    }

    if (reversi.turn == -1) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.9) {
        _thinkTimer = 0;
        _play(ai.choose(reversi));
      }
    }
  }

  void _finish() {
    final mine = reversi.count(1), theirs = reversi.count(-1);
    if (mine > theirs) {
      final bonus = 100 + 2 * (mine - theirs);
      addScore(bonus);
      sfx(Sfx.win);
      banner = 'You win $mine–$theirs';
      world.add(FloatingText('+$bonus', at: Vector2(0, 70), color: const Color(0xFFFFD447), fontSize: 32, rise: 60, life: 1.4));
    } else if (mine < theirs) {
      banner = 'Computer wins $theirs–$mine';
      sfx(Sfx.lose);
    } else {
      addScore(30);
      sfx(Sfx.ding);
      banner = 'Draw $mine–$theirs';
    }
    status.value = banner;
    _endTimer = 0;
  }
}

class ReversiView extends Component with HasGameReference<ReversiGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    const t = ReversiGame.tile;
    final o = ReversiGame.origin;
    final boardRect = Rect.fromLTWH(o.x, o.y, t * 8, t * 8);

    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(14), const Radius.circular(14)), Paint()..color = const Color(0xFF3B2A1A));
    canvas.drawRect(boardRect, Paint()..color = const Color(0xFF1F8A5B));
    final grid = Paint()
      ..color = const Color(0xFF14613F)
      ..strokeWidth = 2;
    for (var i = 0; i <= 8; i++) {
      canvas.drawLine(Offset(o.x + i * t, o.y), Offset(o.x + i * t, boardRect.bottom), grid);
      canvas.drawLine(Offset(o.x, o.y + i * t), Offset(boardRect.right, o.y + i * t), grid);
    }
    for (final (r, c) in const [(2, 2), (2, 6), (6, 2), (6, 6)]) {
      canvas.drawCircle(Offset(o.x + c * t, o.y + r * t), 4, Paint()..color = const Color(0xFF14613F));
    }

    // Where you can play.
    if (g.playerCanMove) {
      for (final s in g.reversi.legalMoves) {
        canvas.drawCircle(ReversiGame.center(s).toOffset(), 6 + sin(_time * 5) * 1.2, Paint()..color = const Color(0x66000000));
      }
    }

    for (var s = 0; s < 64; s++) {
      final side = g.reversi.board[s];
      if (side == 0) continue;
      final a = g.anim[s];
      var shown = side;
      var squeeze = 1.0;
      var scale = 1.0;
      if (a != null && s == g.lastPlaced && a < 0.18) {
        scale = Curves.easeOutBack.transform((a / 0.18).clamp(0.0, 1.0));
      } else if (a != null && s != g.lastPlaced && a < ReversiGame.flipTime) {
        final f = (a / ReversiGame.flipTime).clamp(0.0, 1.0);
        squeeze = (cos(f * pi)).abs();
        if (f < 0.5) shown = -side;
      }
      _disc(canvas, ReversiGame.center(s).toOffset(), shown, squeeze, scale, highlight: s == g.lastPlaced);
    }

    final mine = g.reversi.count(1), theirs = g.reversi.count(-1);
    _counter(canvas, 'Computer', theirs, -1, boardRect.top - 44, g.reversi.turn == -1);
    _counter(canvas, 'You', mine, 1, boardRect.bottom + 44, g.reversi.turn == 1);

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, Offset(0, boardRect.center.dy));
  }

  void _counter(Canvas canvas, String name, int n, int side, double y, bool active) {
    _disc(canvas, Offset(-60, y), side, 1, 0.7);
    drawCenteredText(canvas, '$name  $n', Offset(10, y), color: active ? const Color(0xFFFFFFFF) : const Color(0x99FFFFFF), size: 17);
  }

  void _disc(Canvas canvas, Offset c, int side, double squeeze, double scale, {bool highlight = false}) {
    const r = 19.0;
    final w = r * 2 * max(0.06, squeeze) * scale, h = r * 2 * scale;
    final dark = side == 1;
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, 3), width: w, height: h), Paint()..color = const Color(0x55000000));
    canvas.drawOval(Rect.fromCenter(center: c, width: w, height: h), Paint()..color = dark ? const Color(0xFF1C1C22) : const Color(0xFFF5F2E8));
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(-w * 0.12, -h * 0.14), width: w * 0.5, height: h * 0.4),
      Paint()..color = dark ? const Color(0x22FFFFFF) : const Color(0x88FFFFFF),
    );
    if (highlight) {
      canvas.drawCircle(c, 4, Paint()..color = const Color(0xFFE5404F));
    }
  }
}
