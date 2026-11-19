import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'chess_logic.dart';

/// A piece gliding from one square to another.
class ChessSlide {
  ChessSlide(this.move, this.piece);

  final ChessMove move;
  final int piece;
  double t = 0;
  static const double duration = 0.22;
  bool get done => t >= duration;
}

/// Chess against the computer. You play white from the bottom.
class ChessGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ChessGame({Random? rng}) : ai = ChessAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 48;
  static final Vector2 origin = Vector2(-tile * 4, 20 - tile * 4);

  final Chess chess = Chess();
  final ChessAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  int? selected;
  List<ChessMove> legal = [];
  ChessMove? lastMove;
  ChessSlide? slide;
  final List<int> takenByPlayer = [];
  final List<int> takenByComputer = [];
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';
  ChessResult result = ChessResult.none;

  @override
  String get scoreKey => 'chess';

  @override
  Color backgroundColor() => const Color(0xFF1E2A26);

  static Vector2 center(int s) => origin + Vector2(colOf(s) * tile + tile / 2, rowOf(s) * tile + tile / 2);

  bool get playerCanMove => chess.whiteToMove && slide == null && _endTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ChessView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    chess.reset();
    selected = null;
    lastMove = null;
    slide = null;
    takenByPlayer.clear();
    takenByComputer.clear();
    _thinkTimer = 0;
    _endTimer = null;
    banner = '';
    _refresh();
  }

  void _refresh() {
    legal = chess.legalMoves();
    result = chess.result;
    if (chess.whiteToMove) {
      status.value = chess.inCheck ? 'Check! Protect your king' : 'Your turn';
    } else {
      status.value = 'Computer thinking…';
    }
  }

  List<ChessMove> get selectedMoves => selected == null ? [] : legal.where((m) => m.from == selected).toList();

  @override
  void onTapUp(TapUpEvent event) {
    if (!playerCanMove || paused) return;
    final p = camera.globalToLocal(event.canvasPosition) - origin;
    final r = (p.y / tile).floor(), c = (p.x / tile).floor();
    if (!onBoard(r, c)) {
      selected = null;
      return;
    }
    final s = sq(r, c);
    final target = selectedMoves.where((m) => m.to == s).firstOrNull;
    if (target != null) {
      _play(target);
      return;
    }
    selected = chess.board[s] > 0 && legal.any((m) => m.from == s) ? s : null;
    if (selected != null) {
      buzz();
      sfx(Sfx.select, volume: 0.6);
    }
  }

  void _play(ChessMove m) {
    final byPlayer = chess.whiteToMove;
    final piece = chess.board[m.from];
    final captured = chess.play(m);
    slide = ChessSlide(m, m.promo != 0 ? m.promo * piece.sign : piece);
    lastMove = m;
    selected = null;
    sfx(captured != 0 ? Sfx.hit : Sfx.place);

    if (captured != 0) {
      final value = pieceValue[captured.abs()];
      if (byPlayer) {
        takenByPlayer.add(captured.abs());
        addScore(value * 10);
        buzz();
        world.add(FloatingText('+${value * 10}', at: center(m.to) - Vector2(0, 28), color: const Color(0xFFFFD447)));
      } else {
        takenByComputer.add(captured.abs());
        shake(4);
      }
      world.add(Burst(at: center(m.to), color: byPlayer ? const Color(0xFFFFD447) : const Color(0xFFE5404F), count: 14, speed: 140));
    }
    if (m.promo != 0 && byPlayer) {
      addScore(40);
      sfx(Sfx.levelup);
      world.add(FloatingText('Queen! +40', at: center(m.to) - Vector2(0, 48), fontSize: 22));
    }
    _refresh();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final s = slide;
    if (s != null) {
      s.t += dt;
      if (s.done) slide = null;
      return;
    }

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.8) endGame();
      return;
    }

    if (result != ChessResult.none) {
      _finish();
      return;
    }

    if (!chess.whiteToMove) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.45) {
        _thinkTimer = 0;
        _play(ai.choose(chess));
      }
    }
  }

  void _finish() {
    switch (result) {
      case ChessResult.whiteWins:
        addScore(300);
        sfx(Sfx.win);
        banner = 'Checkmate! You win';
        world.add(FloatingText('+300', at: Vector2(0, 70), color: const Color(0xFFFFD447), fontSize: 32, rise: 60, life: 1.4));
      case ChessResult.blackWins:
        banner = 'Checkmate';
        sfx(Sfx.lose);
      case ChessResult.stalemate:
        addScore(50);
        sfx(Sfx.ding);
        banner = 'Stalemate: draw';
      case ChessResult.none:
        return;
      default:
        addScore(50);
        sfx(Sfx.ding);
        banner = 'Draw';
    }
    status.value = banner;
    _endTimer = 0;
  }
}

/// Draws the board, pieces and move hints.
class ChessView extends Component with HasGameReference<ChessGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    const t = ChessGame.tile;
    final o = ChessGame.origin;
    final boardRect = Rect.fromLTWH(o.x, o.y, t * 8, t * 8);

    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(14), const Radius.circular(10)), Paint()..color = const Color(0xFF5B3A22));
    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(6), const Radius.circular(4)), Paint()..color = const Color(0xFF3B2414));

    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final dark = (r + c).isOdd;
        canvas.drawRect(Rect.fromLTWH(o.x + c * t, o.y + r * t, t, t), Paint()..color = dark ? const Color(0xFF6F8F5E) : const Color(0xFFEDE6CF));
      }
    }
    // File letters and rank numbers.
    for (var i = 0; i < 8; i++) {
      drawCenteredText(canvas, String.fromCharCode(97 + i), Offset(o.x + i * t + t / 2, boardRect.bottom + 10), color: const Color(0xFFD9C7A8), size: 10);
      drawCenteredText(canvas, '${8 - i}', Offset(boardRect.left - 10, o.y + i * t + t / 2), color: const Color(0xFFD9C7A8), size: 10);
    }

    final last = g.lastMove;
    if (last != null) {
      final hl = Paint()..color = const Color(0x55F5D547);
      for (final s in [last.from, last.to]) {
        canvas.drawRect(Rect.fromCenter(center: ChessGame.center(s).toOffset(), width: t, height: t), hl);
      }
    }

    if (g.chess.inCheck && g.slide == null) {
      final k = g.chess.kingSquare(g.chess.whiteToMove);
      if (k >= 0) {
        canvas.drawCircle(ChessGame.center(k).toOffset(), t * 0.55, Paint()
          ..shader = ui.Gradient.radial(ChessGame.center(k).toOffset(), t * 0.55, [const Color(0xDDFF3B30), const Color(0x00FF3B30)]));
      }
    }

    final sel = g.selected;
    if (sel != null) {
      canvas.drawRect(Rect.fromCenter(center: ChessGame.center(sel).toOffset(), width: t, height: t), Paint()..color = const Color(0x8854C7EC));
    }

    final sl = g.slide;
    for (var s = 0; s < 64; s++) {
      final p = g.chess.board[s];
      if (p == 0 || (sl != null && s == sl.move.to)) continue;
      drawChessPiece(canvas, ChessGame.center(s).toOffset(), p, 19);
    }

    if (sel != null) {
      for (final m in g.selectedMoves) {
        final c = ChessGame.center(m.to).toOffset();
        if (g.chess.board[m.to] != 0) {
          canvas.drawCircle(c, t * 0.44, Paint()
            ..color = const Color(0xAA1E2A26)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4);
        } else {
          canvas.drawCircle(c, 7 + sin(_time * 6) * 1.5, Paint()..color = const Color(0x881E2A26));
        }
      }
    }

    if (sl != null) {
      final f = Curves.easeInOut.transform((sl.t / ChessSlide.duration).clamp(0.0, 1.0));
      final a = ChessGame.center(sl.move.from), b = ChessGame.center(sl.move.to);
      final pos = a + (b - a) * f;
      drawChessPiece(canvas, pos.toOffset().translate(0, -sin(f * pi) * 8), sl.piece, 19);
    }

    // Captured pieces next to each side's name.
    _taken(canvas, 'Computer', g.takenByComputer, true, boardRect.top - 42);
    _taken(canvas, 'You', g.takenByPlayer, false, boardRect.bottom + 42);

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, Offset(0, boardRect.center.dy));
  }

  /// [pieces] were taken by this side, so they are drawn in the other colour.
  void _taken(Canvas canvas, String name, List<int> pieces, bool computer, double y) {
    drawCenteredText(canvas, name, Offset(-150, y), color: const Color(0xFFEDE6CF), size: 15);
    final sorted = [...pieces]..sort((a, b) => b.compareTo(a));
    for (var i = 0; i < sorted.length; i++) {
      final piece = computer ? sorted[i] : -sorted[i];
      drawChessPiece(canvas, Offset(-100 + i * 17.0, y), piece, 9);
    }
  }
}

/// Draws a chess piece centred on [c]. [s] is half its height.
void drawChessPiece(Canvas canvas, Offset c, int piece, double s) {
  final white = piece > 0;
  final fill = Paint()..color = white ? const Color(0xFFFFFBF0) : const Color(0xFF2B2B33);
  final line = Paint()
    ..color = white ? const Color(0xFF4A3B2A) : const Color(0xFFE9E1CC)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.0, s * 0.08)
    ..strokeJoin = StrokeJoin.round;
  Offset p(double x, double y) => c + Offset(x * s, y * s);
  Path poly(List<(double, double)> pts) {
    final path = Path()..moveTo(p(pts[0].$1, pts[0].$2).dx, p(pts[0].$1, pts[0].$2).dy);
    for (final (x, y) in pts.skip(1)) {
      path.lineTo(p(x, y).dx, p(x, y).dy);
    }
    return path..close();
  }

  void draw(Path path) {
    canvas.drawPath(path, fill);
    canvas.drawPath(path, line);
  }

  void ball(double x, double y, double r) {
    canvas.drawCircle(p(x, y), r * s, fill);
    canvas.drawCircle(p(x, y), r * s, line);
  }

  // Soft shadow and the shared base.
  canvas.drawOval(Rect.fromCenter(center: p(0, 0.86), width: s * 1.5, height: s * 0.3), Paint()..color = const Color(0x40000000));
  final base = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(p(-0.62, 0.58).dx, p(0, 0.58).dy, p(0.62, 0).dx, p(0, 0.84).dy), Radius.circular(s * 0.1)));

  switch (piece.abs()) {
    case pawn:
      draw(poly([(-0.26, -0.15), (0.26, -0.15), (0.42, 0.6), (-0.42, 0.6)]));
      ball(0, -0.42, 0.3);
    case rook:
      draw(poly([(-0.4, -0.35), (0.4, -0.35), (0.44, 0.6), (-0.44, 0.6)]));
      draw(poly([
        (-0.56, -0.3), (-0.56, -0.82), (-0.33, -0.82), (-0.33, -0.62), (-0.11, -0.62), (-0.11, -0.82), //
        (0.11, -0.82), (0.11, -0.62), (0.33, -0.62), (0.33, -0.82), (0.56, -0.82), (0.56, -0.3),
      ]));
    case knight:
      final h = Path()
        ..moveTo(p(-0.42, 0.6).dx, p(-0.42, 0.6).dy)
        ..lineTo(p(-0.28, 0.02).dx, p(-0.28, 0.02).dy)
        ..lineTo(p(-0.62, -0.12).dx, p(-0.62, -0.12).dy)
        ..lineTo(p(-0.58, -0.4).dx, p(-0.58, -0.4).dy)
        ..lineTo(p(-0.12, -0.74).dx, p(-0.12, -0.74).dy)
        ..lineTo(p(-0.02, -0.96).dx, p(-0.02, -0.96).dy)
        ..lineTo(p(0.14, -0.74).dx, p(0.14, -0.74).dy)
        ..quadraticBezierTo(p(0.66, -0.52).dx, p(0.66, -0.52).dy, p(0.46, 0.6).dx, p(0.46, 0.6).dy)
        ..close();
      draw(h);
      canvas.drawCircle(p(-0.14, -0.46), s * 0.07, Paint()..color = line.color);
    case bishop:
      final b = Path()
        ..moveTo(p(0, -0.8).dx, p(0, -0.8).dy)
        ..quadraticBezierTo(p(0.5, -0.32).dx, p(0.5, -0.32).dy, p(0.3, 0.6).dx, p(0.3, 0.6).dy)
        ..lineTo(p(-0.3, 0.6).dx, p(-0.3, 0.6).dy)
        ..quadraticBezierTo(p(-0.5, -0.32).dx, p(-0.5, -0.32).dy, p(0, -0.8).dx, p(0, -0.8).dy)
        ..close();
      draw(b);
      canvas.drawLine(p(0.05, -0.45), p(0.22, -0.2), line);
      ball(0, -0.88, 0.12);
    case queen:
      draw(poly([(-0.42, 0.6), (-0.62, -0.48), (-0.26, -0.1), (0, -0.66), (0.26, -0.1), (0.62, -0.48), (0.42, 0.6)]));
      ball(-0.62, -0.56, 0.12);
      ball(0, -0.76, 0.12);
      ball(0.62, -0.56, 0.12);
    case king:
      draw(poly([(-0.44, 0.6), (-0.56, -0.3), (0.56, -0.3), (0.44, 0.6)]));
      draw(poly([(-0.08, -0.98), (0.08, -0.98), (0.08, -0.82), (0.24, -0.82), (0.24, -0.66), (0.08, -0.66), (0.08, -0.3), (-0.08, -0.3), (-0.08, -0.66), (-0.24, -0.66), (-0.24, -0.82), (-0.08, -0.82)]));
  }
  draw(base);
}
