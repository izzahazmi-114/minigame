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
import 'four_logic.dart';

enum FourMode { easy, normal, hard, twoPlayer }

/// A disc on its way down a column.
class FallingDisc {
  FallingDisc(this.col, this.row, this.player);

  final int col;
  final int row;
  final int player;
  double t = 0;

  double get duration => 0.12 + 0.05 * row;
  bool get done => t >= duration + 0.12;

  /// 0 at the top of the board to 1 at its row, with a small bounce.
  double get fall {
    if (t < duration) return pow(t / duration, 2).toDouble();
    final b = (t - duration) / 0.12;
    return 1 - sin(b.clamp(0.0, 1.0) * pi) * 0.06;
  }
}

/// Four in a Row: drop discs, line up four. Play the computer or a friend.
class FourInARowGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  FourInARowGame({this.rng, this.firstPlayer});

  /// Who drops first (1 or 2): null picks at random each game.
  final int? firstPlayer;
  late final Random _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 54;
  static final Vector2 origin = Vector2(-cell * FourInARow.cols / 2, 40 - cell * FourInARow.rows / 2);

  static const Color coral = Color(0xFFFF6B6B);
  static const Color gold = Color(0xFFFFC93C);

  /// Randomness for the computer, fixed in tests.
  final Random? rng;
  final FourInARow board = FourInARow();
  final ValueNotifier<String> status = ValueNotifier('');

  /// Null while choosing a mode.
  FourMode? mode;
  FourAi? ai;
  FallingDisc? falling;
  int hoverCol = 3;
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';
  int wins = 0;
  double time = 0;

  @override
  String get scoreKey => 'four_in_a_row';

  @override
  Color backgroundColor() => const Color(0xFF103B3A);

  bool get vsComputer => mode != null && mode != FourMode.twoPlayer;
  bool get computerTurn => vsComputer && board.turn == 2;
  bool get canPlay => mode != null && falling == null && !board.isOver && !computerTurn && _endTimer == null && !isGameOver.value;

  String nameOf(int player) => vsComputer ? (player == 1 ? 'You' : 'Computer') : (player == 1 ? 'Coral' : 'Gold');

  static Vector2 cellCenter(int row, int col) => origin + Vector2((col + 0.5) * cell, (row + 0.5) * cell);

  /// The mode buttons on the start menu.
  static Offset menuButton(int i) => Offset(0, -70 + i * 70.0);
  static const List<String> menuLabels = ['vs Computer · Easy', 'vs Computer · Normal', 'vs Computer · Hard', '2 Players'];

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(FourView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    mode = null;
    board.reset();
    falling = null;
    _endTimer = null;
    banner = '';
    status.value = 'Choose how to play';
  }

  void start(FourMode m) {
    mode = m;
    ai = switch (m) {
      FourMode.easy => FourAi(depth: 1, rng: rng),
      FourMode.normal => FourAi(depth: 3, rng: rng),
      FourMode.hard => FourAi(depth: 5, rng: rng),
      FourMode.twoPlayer => null,
    };
    board.reset();
    board.turn = firstPlayer ?? (_rng.nextBool() ? 1 : 2);
    _thinkTimer = -0.6; // A moment to read who starts.
    world.add(FloatingText('${nameOf(board.turn)} ${vsComputer && board.turn == 1 ? 'go' : 'goes'} first', at: Vector2(0, origin.y - 40), color: board.turn == 1 ? coral : gold, fontSize: 24, rise: 30, life: 1.6));
    _announce();
  }

  void _announce() {
    if (board.isOver) return;
    if (vsComputer) {
      status.value = board.turn == 1 ? 'Your turn' : 'Computer thinking…';
    } else {
      status.value = '${nameOf(board.turn)}’s turn';
    }
  }

  int? _colAt(Vector2 p) {
    final c = ((p.x - origin.x) / cell).floor();
    return c >= 0 && c < FourInARow.cols ? c : null;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition);
    if (mode == null) {
      for (var i = 0; i < menuLabels.length; i++) {
        final b = menuButton(i);
        if ((p.x - b.dx).abs() < 140 && (p.y - b.dy).abs() < 26) {
          buzz();
          sfx(Sfx.select);
          start(FourMode.values[i]);
          return;
        }
      }
      return;
    }
    final c = _colAt(p);
    if (c != null) _tryDrop(c);
  }

  // Dragging slides the preview disc; letting go drops it.
  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final c = _colAt(camera.globalToLocal(event.canvasEndPosition));
    if (c != null) hoverCol = c;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (mode != null) _tryDrop(hoverCol);
  }

  void _tryDrop(int c) {
    hoverCol = c;
    if (!canPlay) return;
    if (!board.canDrop(c)) {
      buzz();
      sfx(Sfx.error, volume: 0.4);
      return;
    }
    _drop(c);
  }

  void _drop(int c) {
    final player = board.turn;
    final row = board.drop(c);
    falling = FallingDisc(c, row, player);
    buzz();
  }

  void _landed() {
    sfx(Sfx.drop);
    final w = board.winner;
    if (w != null) {
      for (final i in board.winLine) {
        world.add(Burst(at: cellCenter(i ~/ FourInARow.cols, i % FourInARow.cols), color: w == 1 ? coral : gold, count: 10, speed: 120));
      }
      if (vsComputer) {
        if (w == 1) {
          final empty = FourInARow.cols * FourInARow.rows - board.moves;
          final bonus = switch (mode!) { FourMode.easy => 50, FourMode.normal => 100, FourMode.hard => 200, FourMode.twoPlayer => 0 };
          final pts = bonus + empty * 2;
          addScore(pts);
          wins++;
          sfx(Sfx.win);
          world.add(FloatingText('+$pts', at: Vector2(0, origin.y - 40), color: gold, fontSize: 30, rise: 50, life: 1.4));
          banner = 'You win!';
        } else {
          banner = 'Computer wins';
          shake(6);
          sfx(Sfx.lose);
        }
      } else {
        banner = '${nameOf(w)} wins!';
        sfx(Sfx.cheer);
      }
      buzz(heavy: true);
      status.value = banner;
      _endTimer = 0;
    } else if (board.isFull) {
      banner = 'Draw';
      sfx(Sfx.ding);
      if (vsComputer) addScore(20);
      status.value = banner;
      _endTimer = 0;
    } else {
      _announce();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;

    final f = falling;
    if (f != null) {
      f.t += dt;
      if (f.done) {
        falling = null;
        _landed();
      }
      return;
    }

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 2.2) endGame();
      return;
    }

    if (computerTurn && !board.isOver) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.9) {
        _thinkTimer = 0;
        final c = ai!.choose(board);
        hoverCol = c;
        _drop(c);
      }
    }
  }
}

class FourView extends Component with HasGameReference<FourInARowGame> {
  static const Color board = Color(0xFF1F8A84);
  static const Color boardDark = Color(0xFF136862);

  @override
  void render(Canvas canvas) {
    final g = game;
    if (g.mode == null) {
      _menu(canvas);
      return;
    }
    const c = FourInARowGame.cell;
    final o = FourInARowGame.origin;
    final rect = Rect.fromLTWH(o.x, o.y, c * FourInARow.cols, c * FourInARow.rows);

    // Hole backs, then the discs, then the board face with holes cut out,
    // so falling discs show through the holes.
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(10), const Radius.circular(18)), Paint()..color = const Color(0xFF0B2A29));
    for (var r = 0; r < FourInARow.rows; r++) {
      for (var col = 0; col < FourInARow.cols; col++) {
        final v = g.board.cells[FourInARow.idx(r, col)];
        final f = g.falling;
        if (v == 0 || (f != null && f.row == r && f.col == col)) continue;
        _disc(canvas, FourInARowGame.cellCenter(r, col).toOffset(), v);
      }
    }
    final f = g.falling;
    if (f != null) {
      final top = FourInARowGame.cellCenter(0, f.col).y - c;
      final end = FourInARowGame.cellCenter(f.row, f.col).y;
      _disc(canvas, Offset(FourInARowGame.cellCenter(0, f.col).x, top + (end - top) * f.fall), f.player);
    }

    final face = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(RRect.fromRectAndRadius(rect.inflate(10), const Radius.circular(18)));
    for (var r = 0; r < FourInARow.rows; r++) {
      for (var col = 0; col < FourInARow.cols; col++) {
        face.addOval(Rect.fromCircle(center: FourInARowGame.cellCenter(r, col).toOffset(), radius: c * 0.4));
      }
    }
    canvas.drawPath(face.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
    canvas.drawPath(face, Paint()..color = board);
    for (var r = 0; r < FourInARow.rows; r++) {
      for (var col = 0; col < FourInARow.cols; col++) {
        canvas.drawCircle(FourInARowGame.cellCenter(r, col).toOffset(), c * 0.4, Paint()
          ..color = boardDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
    }
    // Legs.
    for (final x in [rect.left + 6, rect.right - 6]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 9, rect.bottom + 6, 18, 34), const Radius.circular(6)), Paint()..color = boardDark);
    }

    // The winning line glows.
    if (g.board.winLine.isNotEmpty && g.falling == null) {
      final pulse = 0.6 + 0.4 * sin(g.time * 8);
      for (final i in g.board.winLine) {
        final p = FourInARowGame.cellCenter(i ~/ FourInARow.cols, i % FourInARow.cols).toOffset();
        canvas.drawCircle(p, c * 0.46, Paint()
          ..color = Color.fromRGBO(255, 255, 255, pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
      }
    }

    // Preview disc above the board.
    if (g.canPlay) {
      final x = FourInARowGame.cellCenter(0, g.hoverCol).x;
      final y = rect.top - 40 + sin(g.time * 4) * 3;
      _disc(canvas, Offset(x, y), g.board.turn, alpha: g.board.canDrop(g.hoverCol) ? 1 : 0.35);
    }

    // Who's who.
    _player(canvas, 1, Offset(-100, rect.bottom + 76));
    _player(canvas, 2, Offset(100, rect.bottom + 76));

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, Offset(0, rect.top - 40), fill: const Color(0xEE0B2A29));
  }

  void _player(Canvas canvas, int p, Offset at) {
    final g = game;
    final active = !g.board.isOver && g.board.turn == p;
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 150, height: 40), const Radius.circular(20));
    canvas.drawRRect(pill, Paint()..color = active ? const Color(0x33FFFFFF) : const Color(0x14FFFFFF));
    if (active) {
      canvas.drawRRect(pill, Paint()
        ..color = p == 1 ? FourInARowGame.coral : FourInARowGame.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    _disc(canvas, at.translate(-50, 0), p, radius: 12);
    drawCenteredText(canvas, g.nameOf(p), at.translate(14, 0), size: 16, color: active ? const Color(0xFFFFFFFF) : const Color(0xAAFFFFFF));
  }

  void _disc(Canvas canvas, Offset c, int player, {double alpha = 1, double? radius}) {
    final r = radius ?? FourInARowGame.cell * 0.4 - 2;
    final base = player == 1 ? FourInARowGame.coral : FourInARowGame.gold;
    final dark = Color.lerp(base, const Color(0xFF000000), 0.25)!;
    canvas.drawCircle(c, r, Paint()..color = dark.withValues(alpha: alpha));
    canvas.drawCircle(c, r * 0.82, Paint()..color = base.withValues(alpha: alpha));
    canvas.drawCircle(c, r * 0.55, Paint()
      ..color = dark.withValues(alpha: 0.5 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08);
    canvas.drawCircle(c.translate(-r * 0.3, -r * 0.3), r * 0.18, Paint()..color = Color.fromRGBO(255, 255, 255, 0.45 * alpha));
  }

  void _menu(Canvas canvas) {
    final g = game;
    drawCenteredText(canvas, 'Four in a Row', const Offset(0, -200), size: 34);
    for (var i = 0; i < 4; i++) {
      _disc(canvas, Offset(-63 + i * 42.0, -150 + sin(g.time * 3 + i) * 4), i.isEven ? 1 : 2, radius: 16);
    }
    for (var i = 0; i < FourInARowGame.menuLabels.length; i++) {
      final at = FourInARowGame.menuButton(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 280, height: 52), const Radius.circular(26));
      canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = i == 3 ? FourInARowGame.gold : board);
      drawCenteredText(canvas, FourInARowGame.menuLabels[i], at, size: 18, color: i == 3 ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
    }
    drawCenteredText(canvas, 'Line up four in a row, across, down or diagonally.', const Offset(0, 230), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
  }
}
