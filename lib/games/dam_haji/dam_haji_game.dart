import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'dam_logic.dart';

/// A move being animated: the piece slides along its path and the pieces it
/// takes fade away.
class MoveAnim {
  MoveAnim(this.move, this.piece, this.takenPieces);

  final DamMove move;
  final int piece;
  final Map<Square, int> takenPieces;
  double t = 0;

  double get duration => 0.3 * move.path.length;
  bool get done => t >= duration;
}

/// Dam Haji: Malaysian checkers against the computer.
class DamHajiGame extends FlameGame with TapCallbacks, MiniGame<World> {
  DamHajiGame({Random? rng}) : ai = DamAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 48;
  static final Vector2 origin = Vector2(-tile * 4, 20 - tile * 4);

  final DamHaji dam = DamHaji();
  final DamAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  Square? selected;
  List<DamMove> legal = [];
  MoveAnim? anim;

  /// The most recent move, marked on the board so you can see what changed.
  DamMove? lastMove;
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';

  @override
  String get scoreKey => 'dam_haji';

  @override
  Color backgroundColor() => const Color(0xFF2A0E14);

  static Vector2 center(Square s) => origin + Vector2(colOf(s) * tile + tile / 2, rowOf(s) * tile + tile / 2);

  bool get playerCanMove => dam.playerTurn && anim == null && _endTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(DamView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    dam.reset();
    selected = null;
    anim = null;
    lastMove = null;
    _thinkTimer = 0;
    _endTimer = null;
    banner = '';
    _refresh();
  }

  void _refresh() {
    legal = dam.legalMoves();
    if (dam.playerTurn) {
      status.value = legal.any((m) => m.isCapture) ? 'Your turn — you can capture!' : 'Your turn';
    } else {
      status.value = 'Computer thinking…';
    }
  }

  /// Pieces the player could move right now.
  Set<Square> get movable => playerCanMove ? {for (final m in legal) m.from} : {};

  /// Moves for the selected piece.
  List<DamMove> get selectedMoves => selected == null ? [] : legal.where((m) => m.from == selected).toList();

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
    final targets = selectedMoves.where((m) => m.to == s).toList();
    if (targets.isNotEmpty) {
      // If two captures end on the same square, take the bigger one.
      targets.sort((a, b) => b.captured.length.compareTo(a.captured.length));
      _play(targets.first);
      return;
    }
    selected = movable.contains(s) ? s : null;
    if (selected != null) {
      buzz();
      sfx(Sfx.select);
    }
  }

  void _play(DamMove m) {
    final taken = {for (final t in m.captured) t: dam.board[t]};
    final piece = dam.board[m.from];
    final byPlayer = dam.playerTurn;
    final crowned = dam.apply(m);
    anim = MoveAnim(m, piece, taken);
    lastMove = m;
    selected = null;
    sfx(m.isCapture ? Sfx.hit : Sfx.place);

    if (byPlayer) {
      if (m.isCapture) {
        final pts = 10 * m.captured.length;
        addScore(pts);
        buzz();
        world.add(FloatingText('+$pts', at: center(m.to) - Vector2(0, 28), color: const Color(0xFFFFD447)));
      }
      if (crowned) {
        addScore(15);
        sfx(Sfx.levelup);
        world.add(FloatingText('Haji! +15', at: center(m.to) - Vector2(0, 48), color: const Color(0xFFFFFFFF), fontSize: 24));
      }
    } else if (m.isCapture) {
      shake(4);
    }
    for (final t in m.captured) {
      world.add(Burst(at: center(t), color: byPlayer ? const Color(0xFFFFD447) : const Color(0xFFE5404F), count: 12, speed: 130));
    }
    _refresh();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final a = anim;
    if (a != null) {
      a.t += dt;
      if (a.done) anim = null;
      return;
    }

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.6) endGame();
      return;
    }

    if (dam.isOver) {
      _finish();
      return;
    }

    if (!dam.playerTurn) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.9) {
        _thinkTimer = 0;
        _play(ai.choose(dam));
      }
    }
  }

  void _finish() {
    final won = dam.playerWon;
    if (won == true) {
      final bonus = 100 + 10 * dam.count(player: true);
      addScore(bonus);
      sfx(Sfx.win);
      banner = 'You win!';
      world.add(FloatingText('+$bonus', at: Vector2(0, 60), color: const Color(0xFFFFD447), fontSize: 32, rise: 60, life: 1.4));
    } else if (won == false) {
      banner = 'Computer wins';
      sfx(Sfx.lose);
    } else {
      addScore(30);
      sfx(Sfx.ding);
      banner = 'Draw';
    }
    status.value = banner;
    _endTimer = 0;
  }
}

/// Draws the songket-coloured board, pieces, hints and moves.
class DamView extends Component with HasGameReference<DamHajiGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    const t = DamHajiGame.tile;
    final o = DamHajiGame.origin;
    final boardRect = Rect.fromLTWH(o.x, o.y, t * 8, t * 8);

    // Gold frame with a simple repeating motif.
    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(16), const Radius.circular(10)), Paint()..color = const Color(0xFFC9A227));
    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(10), const Radius.circular(6)), Paint()..color = const Color(0xFF5A1220));
    final motif = Paint()..color = const Color(0xFFE8C766);
    for (var i = 0; i < 16; i++) {
      final f = (i + 0.5) / 16;
      for (final p in [
        Offset(boardRect.left + boardRect.width * f, boardRect.top - 13),
        Offset(boardRect.left + boardRect.width * f, boardRect.bottom + 13),
        Offset(boardRect.left - 13, boardRect.top + boardRect.height * f),
        Offset(boardRect.right + 13, boardRect.top + boardRect.height * f),
      ]) {
        _diamond(canvas, p, 3.5, motif);
      }
    }

    // Squares.
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final dark = (r + c).isOdd;
        final rect = Rect.fromLTWH(o.x + c * t, o.y + r * t, t, t);
        canvas.drawRect(rect, Paint()..color = dark ? const Color(0xFF7A1F33) : const Color(0xFFF3DFA2));
        if (dark) _diamond(canvas, rect.center, 4, Paint()..color = const Color(0x22F3DFA2));
      }
    }

    // Last-moved highlight and selection.
    final a = g.anim;
    final last = g.lastMove;
    if (last != null) {
      for (final s in [last.from, ...last.path]) {
        canvas.drawRect(Rect.fromCenter(center: DamHajiGame.center(s).toOffset(), width: t, height: t), Paint()..color = const Color(0x40FFD447));
      }
      canvas.drawRect(Rect.fromCenter(center: DamHajiGame.center(last.to).toOffset(), width: t - 3, height: t - 3), Paint()
        ..color = const Color(0xAAFFD447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    final sel = g.selected;
    if (sel != null) {
      canvas.drawRect(Rect.fromCenter(center: DamHajiGame.center(sel).toOffset(), width: t, height: t), Paint()..color = const Color(0x66FFD447));
      for (final m in g.selectedMoves) {
        final p = DamHajiGame.center(m.to).toOffset();
        canvas.drawCircle(p, 9 + sin(_time * 6) * 2, Paint()..color = m.isCapture ? const Color(0xCCFF7043) : const Color(0xCC7FE0C8));
        if (m.path.length > 1) {
          // Show the route of a chain capture.
          final route = Path()..moveTo(DamHajiGame.center(m.from).x, DamHajiGame.center(m.from).y);
          for (final s in m.path) {
            route.lineTo(DamHajiGame.center(s).x, DamHajiGame.center(s).y);
          }
          canvas.drawPath(route, Paint()
            ..color = const Color(0x88FF7043)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
        }
      }
    }

    // Pieces that are not animating.
    for (var s = 0; s < 64; s++) {
      final piece = g.dam.board[s];
      if (piece == 0) continue;
      if (a != null && s == a.move.to) continue;
      final hint = g.movable.contains(s) && sel == null;
      _piece(canvas, DamHajiGame.center(s).toOffset(), piece, hint: hint, selected: s == sel);
    }

    if (a != null) {
      // Taken pieces fade out.
      final fade = (1 - a.t / a.duration).clamp(0.0, 1.0);
      for (final e in a.takenPieces.entries) {
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
        _piece(canvas, DamHajiGame.center(e.key).toOffset(), e.value);
        canvas.restore();
      }
      // The moving piece hops along its path.
      final points = [DamHajiGame.center(a.move.from), ...a.move.path.map(DamHajiGame.center)];
      final progress = (a.t / 0.2).clamp(0.0, a.move.path.length.toDouble());
      final i = min(progress.floor(), a.move.path.length - 1);
      final f = progress - i;
      final pos = points[i] + (points[i + 1] - points[i]) * f;
      final hop = sin(f * pi) * 12;
      _piece(canvas, pos.toOffset().translate(0, -hop), a.piece, lifted: hop);
    }

    // Piece counts above and below the board.
    _text(canvas, 'Computer  ${g.dam.count(player: false)}', Offset(0, boardRect.top - 44), const Color(0xFFF3DFA2), 15);
    _text(canvas, 'You  ${g.dam.count(player: true)}', Offset(0, boardRect.bottom + 44), const Color(0xFFF3DFA2), 15);

    if (g.banner.isNotEmpty) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 20), width: 260, height: 70), const Radius.circular(20));
      canvas.drawRRect(r, Paint()..color = const Color(0xE62A0E14));
      _text(canvas, g.banner, const Offset(0, 20), const Color(0xFFFFD447), 30);
    }
  }

  void _piece(Canvas canvas, Offset p, int piece, {bool hint = false, bool selected = false, double lifted = 0}) {
    const r = 19.0;
    final player = piece > 0;
    final base = player ? const Color(0xFFF7F1E3) : const Color(0xFF2B2B2B);
    final edge = player ? const Color(0xFFCBBF9F) : const Color(0xFF111111);
    canvas.drawCircle(p.translate(0, 4 + lifted * 0.5), r, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(p.translate(0, 3), r, Paint()..color = edge);
    canvas.drawCircle(p, r, Paint()..color = base);
    canvas.drawCircle(p, r * 0.68, Paint()
      ..color = player ? const Color(0x22000000) : const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    if (piece.abs() == 2) {
      // A haji: gold band and a little white cap.
      canvas.drawCircle(p, r * 0.68, Paint()
        ..color = const Color(0xFFE0B23A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      final cap = Rect.fromCenter(center: p.translate(0, -1), width: 18, height: 12);
      canvas.drawRRect(RRect.fromRectAndCorners(cap, topLeft: const Radius.circular(9), topRight: const Radius.circular(9)), Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawLine(Offset(cap.left, cap.bottom), Offset(cap.right, cap.bottom), Paint()
        ..color = const Color(0xFFE0B23A)
        ..strokeWidth = 2);
    }
    if (hint) {
      canvas.drawCircle(p, r + 4 + sin(_time * 5) * 1.5, Paint()
        ..color = const Color(0xFF7FE0C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
    if (selected) {
      canvas.drawCircle(p, r + 5, Paint()
        ..color = const Color(0xFFFFD447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5);
    }
  }

  static void _diamond(Canvas canvas, Offset c, double r, Paint paint) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close(),
      paint,
    );
  }

  void _text(Canvas canvas, String text, Offset center, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
