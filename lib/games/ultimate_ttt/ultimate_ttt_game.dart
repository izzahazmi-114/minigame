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
import 'ultimate_logic.dart';

enum UltimateMode { easy, normal, hard, twoPlayer }

/// Ultimate Tic-Tac-Toe: nine boards in one. Your move picks the board your
/// opponent must play in next. Play the computer or a friend.
class UltimateTttGame extends FlameGame with TapCallbacks, MiniGame<World> {
  UltimateTttGame({this.rng, this.firstPlayer});

  /// Who plays first (1 or 2): null picks at random each game.
  final int? firstPlayer;
  late final Random _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 38;
  static const double gap = 12;
  static const double boardSize = cell * 3;
  static const double total = boardSize * 3 + gap * 2;
  static const Offset origin = Offset(-total / 2, -total / 2 + 10);

  static const Color xColor = Color(0xFFFF6B6B);
  static const Color oColor = Color(0xFF4FC3F7);

  /// Randomness for the computer, fixed in tests.
  final Random? rng;
  final UltimateTtt board = UltimateTtt();
  final ValueNotifier<String> status = ValueNotifier('');

  /// Null while choosing a mode.
  UltimateMode? mode;
  UltimateAi? ai;
  double _thinkTimer = 0;
  double? _endTimer;
  String banner = '';
  int wins = 0;
  double time = 0;

  /// How long ago each cell was placed, for the pop-in animation.
  final Map<int, double> placedAt = {};

  @override
  String get scoreKey => 'ultimate_ttt';

  @override
  Color backgroundColor() => const Color(0xFF1B1F3B);

  bool get vsComputer => mode != null && mode != UltimateMode.twoPlayer;
  bool get computerTurn => vsComputer && board.turn == 2;
  bool get canPlay => mode != null && !board.isOver && !computerTurn && _endTimer == null && !isGameOver.value;

  String nameOf(int player) => vsComputer ? (player == 1 ? 'You' : 'Computer') : (player == 1 ? 'X' : 'O');

  static Offset boardOrigin(int b) => origin + Offset((b % 3) * (boardSize + gap), (b ~/ 3) * (boardSize + gap));
  static Rect boardRect(int b) => boardOrigin(b) & const Size(boardSize, boardSize);
  static Offset cellCenter(int i) => boardOrigin(i ~/ 9) + Offset((i % 3 + 0.5) * cell, ((i % 9) ~/ 3 + 0.5) * cell);

  /// The cell under [p], or null.
  static int? cellAt(Offset p) {
    for (var b = 0; b < 9; b++) {
      final r = boardRect(b);
      if (!r.contains(p)) continue;
      final cx = ((p.dx - r.left) / cell).floor().clamp(0, 2);
      final cy = ((p.dy - r.top) / cell).floor().clamp(0, 2);
      return b * 9 + cy * 3 + cx;
    }
    return null;
  }

  static Offset menuButton(int i) => Offset(0, -60 + i * 70.0);
  static const List<String> menuLabels = ['vs Computer · Easy', 'vs Computer · Normal', 'vs Computer · Hard', '2 Players'];

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(UltimateView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    mode = null;
    board.reset();
    placedAt.clear();
    _endTimer = null;
    _thinkTimer = 0;
    banner = '';
    status.value = 'Choose how to play';
  }

  void start(UltimateMode m) {
    mode = m;
    ai = switch (m) {
      UltimateMode.easy => UltimateAi(depth: 1, rng: rng),
      UltimateMode.normal => UltimateAi(depth: 3, rng: rng),
      UltimateMode.hard => UltimateAi(depth: 5, rng: rng),
      UltimateMode.twoPlayer => null,
    };
    board.reset();
    placedAt.clear();
    board.turn = firstPlayer ?? (_rng.nextBool() ? 1 : 2);
    _thinkTimer = -0.6; // A moment to read who starts.
    world.add(FloatingText('${nameOf(board.turn)} ${vsComputer && board.turn == 1 ? 'go' : 'goes'} first', at: Vector2(0, origin.dy - 80), color: board.turn == 1 ? xColor : oColor, fontSize: 24, rise: 30, life: 1.6));
    _announce();
  }

  void _announce() {
    if (board.isOver) return;
    final where = board.forced == null ? 'any board' : 'the glowing board';
    if (vsComputer) {
      status.value = board.turn == 1 ? 'Your turn · play in $where' : 'Computer thinking…';
    } else {
      status.value = '${nameOf(board.turn)}’s turn · play in $where';
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    if (mode == null) {
      for (var i = 0; i < menuLabels.length; i++) {
        final b = menuButton(i);
        if ((p.dx - b.dx).abs() < 140 && (p.dy - b.dy).abs() < 26) {
          buzz();
          sfx(Sfx.select);
          start(UltimateMode.values[i]);
          return;
        }
      }
      return;
    }
    final i = cellAt(p);
    if (i != null) tryPlay(i);
  }

  /// Plays at [i] for the human, if allowed.
  void tryPlay(int i) {
    if (!canPlay) return;
    if (!board.canPlay(i)) {
      buzz();
      sfx(Sfx.error, volume: 0.4);
      return;
    }
    _play(i);
  }

  void _play(int i) {
    final player = board.turn;
    final b = i ~/ 9;
    final before = board.boards[b];
    board.play(i);
    placedAt[i] = time;
    buzz();
    sfx(Sfx.place);
    if (before == UltimateTtt.open && (board.boards[b] == 1 || board.boards[b] == 2)) {
      world.add(Burst(at: Vector2(boardRect(b).center.dx, boardRect(b).center.dy), color: player == 1 ? xColor : oColor, count: 14, speed: 140));
      sfx(Sfx.success, volume: 0.6);
    }
    _afterMove();
  }

  void _afterMove() {
    final w = board.winner;
    if (w != null) {
      if (vsComputer) {
        if (w == 1) {
          final bonus = switch (mode!) { UltimateMode.easy => 50, UltimateMode.normal => 120, UltimateMode.hard => 250, UltimateMode.twoPlayer => 0 };
          final pts = bonus + max(0, 81 - board.moves) * 2;
          addScore(pts);
          wins++;
          sfx(Sfx.win);
          world.add(FloatingText('+$pts', at: Vector2(0, origin.dy - 40), color: const Color(0xFFFFC93C), fontSize: 30, rise: 50, life: 1.4));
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
    } else if (board.isDraw) {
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

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 2.4) endGame();
      return;
    }

    if (computerTurn && !board.isOver) {
      _thinkTimer += dt;
      if (_thinkTimer > 0.9) {
        _thinkTimer = 0;
        _play(ai!.choose(board));
      }
    }
  }
}

class UltimateView extends Component with HasGameReference<UltimateTttGame> {
  static const Color panel = Color(0xFF262B52);
  static const Color line = Color(0xFF4A5190);

  @override
  void render(Canvas canvas) {
    final g = game;
    if (g.mode == null) {
      _menu(canvas);
      return;
    }
    final b = g.board;
    const o = UltimateTttGame.origin;
    const t = UltimateTttGame.total;

    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - 10, o.dy - 6, t + 20, t + 20), const Radius.circular(20)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - 10, o.dy - 10, t + 20, t + 20), const Radius.circular(20)), Paint()..color = const Color(0xFF151933));

    final pulse = 0.5 + 0.5 * sin(g.time * 5);
    for (var bi = 0; bi < 9; bi++) {
      final r = UltimateTttGame.boardRect(bi);
      final rr = RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(10));
      final active = g.canPlay || g.computerTurn ? b.boardPlayable(bi) : false;
      canvas.drawRRect(rr, Paint()..color = active ? const Color(0xFF323A72) : panel);
      if (active && b.forced != null) {
        final c = b.turn == 1 ? UltimateTttGame.xColor : UltimateTttGame.oColor;
        canvas.drawRRect(rr, Paint()
          ..color = c.withValues(alpha: 0.5 + 0.5 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
      // Grid lines.
      final gp = Paint()
        ..color = line
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var k = 1; k < 3; k++) {
        final d = k * UltimateTttGame.cell;
        canvas.drawLine(Offset(r.left + d, r.top + 5), Offset(r.left + d, r.bottom - 5), gp);
        canvas.drawLine(Offset(r.left + 5, r.top + d), Offset(r.right - 5, r.top + d), gp);
      }
      // Marks.
      for (var c = 0; c < 9; c++) {
        final i = bi * 9 + c;
        final v = b.cells[i];
        if (v == 0) continue;
        final age = g.time - (g.placedAt[i] ?? -10);
        final s = age < 0.18 ? Curves.easeOutBack.transform((age / 0.18).clamp(0.0, 1.0)) : 1.0;
        final dim = b.boards[bi] != UltimateTtt.open;
        _mark(canvas, UltimateTttGame.cellCenter(i), v, UltimateTttGame.cell * 0.3 * s, alpha: dim ? 0.3 : 1, width: 4);
      }
      if (b.lastMove != null && b.lastMove! ~/ 9 == bi) {
        canvas.drawCircle(UltimateTttGame.cellCenter(b.lastMove!), UltimateTttGame.cell * 0.44, Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
      }
      // A won small board shows one big mark; a drawn one is greyed.
      final res = b.boards[bi];
      if (res == 1 || res == 2) {
        canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(10)), Paint()..color = const Color(0x88151933));
        final sl = b.smallLine(bi);
        if (sl != null) {
          final a = UltimateTttGame.cellCenter(bi * 9 + sl.first), z = UltimateTttGame.cellCenter(bi * 9 + sl.last);
          canvas.drawLine(a, z, Paint()
            ..color = (res == 1 ? UltimateTttGame.xColor : UltimateTttGame.oColor).withValues(alpha: 0.35)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round);
        }
        _mark(canvas, r.center, res, UltimateTttGame.boardSize * 0.32, width: 12);
      } else if (res == UltimateTtt.drawn) {
        canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(10)), Paint()..color = const Color(0x99151933));
        drawCenteredText(canvas, 'Draw', r.center, size: 18, color: const Color(0x99FFFFFF));
      }
    }

    // The winning line across the big board.
    if (b.winLine.isNotEmpty) {
      final a = UltimateTttGame.boardRect(b.winLine.first).center, z = UltimateTttGame.boardRect(b.winLine.last).center;
      canvas.drawLine(a, z, Paint()
        ..color = Color.fromRGBO(255, 255, 255, 0.6 + 0.4 * pulse)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round);
    }

    // Who's who.
    final y = o.dy + t + 60;
    _player(canvas, 1, Offset(-100, y));
    _player(canvas, 2, Offset(100, y));
    drawCenteredText(canvas, 'Win three small boards in a row', Offset(0, o.dy - 50), size: 15, color: const Color(0xAAFFFFFF), weight: FontWeight.w700);

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, Offset(0, o.dy + t / 2), fill: const Color(0xEE151933));
  }

  void _player(Canvas canvas, int p, Offset at) {
    final g = game;
    final active = !g.board.isOver && g.board.turn == p;
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 150, height: 40), const Radius.circular(20));
    canvas.drawRRect(pill, Paint()..color = active ? const Color(0x33FFFFFF) : const Color(0x14FFFFFF));
    if (active) {
      canvas.drawRRect(pill, Paint()
        ..color = p == 1 ? UltimateTttGame.xColor : UltimateTttGame.oColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    _mark(canvas, at.translate(-48, 0), p, 9, width: 3.5);
    final won = [for (final r in g.board.boards) if (r == p) r].length;
    drawCenteredText(canvas, '${g.nameOf(p)} · $won', at.translate(12, 0), size: 16, color: active ? const Color(0xFFFFFFFF) : const Color(0xAAFFFFFF));
  }

  void _mark(Canvas canvas, Offset c, int player, double r, {double alpha = 1, double width = 4}) {
    if (r <= 0) return;
    final color = (player == 1 ? UltimateTttGame.xColor : UltimateTttGame.oColor).withValues(alpha: alpha);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    if (player == 1) {
      canvas.drawLine(c.translate(-r, -r), c.translate(r, r), p);
      canvas.drawLine(c.translate(r, -r), c.translate(-r, r), p);
    } else {
      canvas.drawCircle(c, r, p);
    }
  }

  void _menu(Canvas canvas) {
    final g = game;
    drawCenteredText(canvas, 'Ultimate', const Offset(0, -250), size: 36);
    drawCenteredText(canvas, 'Tic-Tac-Toe', const Offset(0, -212), size: 26, color: const Color(0xFFFFC93C));
    for (var i = 0; i < 3; i++) {
      _mark(canvas, Offset(-50 + i * 50.0, -150 + sin(g.time * 3 + i) * 4), i.isEven ? 1 : 2, 13, width: 5);
    }
    for (var i = 0; i < UltimateTttGame.menuLabels.length; i++) {
      final at = UltimateTttGame.menuButton(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 280, height: 52), const Radius.circular(26));
      canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = i == 3 ? const Color(0xFFFFC93C) : const Color(0xFF3A4284));
      drawCenteredText(canvas, UltimateTttGame.menuLabels[i], at, size: 18, color: i == 3 ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
    }
    drawCenteredText(canvas, 'Where you play sends your opponent', const Offset(0, 250), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
    drawCenteredText(canvas, 'to that board next.', const Offset(0, 270), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
  }
}
