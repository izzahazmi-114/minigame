import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/chess/chess_logic.dart';
import 'package:minigame/games/dots_boxes/dots_logic.dart';
import 'package:minigame/games/ludo/ludo_logic.dart';
import 'package:minigame/games/reversi/reversi_logic.dart';
import 'package:minigame/games/snakes_ladders/snakes_logic.dart';
import 'package:minigame/games/sudoku/sudoku_logic.dart';

/// Counts leaf positions [depth] moves deep: the standard check that move
/// generation is exactly right.
int perft(Chess g, int depth) {
  if (depth == 0) return 1;
  var n = 0;
  for (final m in g.legalMoves()) {
    g.apply(m);
    n += perft(g, depth - 1);
    g.undo();
  }
  return n;
}

/// Loads the board part of a FEN string plus side, castling and en passant.
Chess fromFen(String fen) {
  final parts = fen.split(' ');
  final g = Chess()..clear();
  const types = {'p': pawn, 'n': knight, 'b': bishop, 'r': rook, 'q': queen, 'k': king};
  var r = 0, c = 0;
  for (final ch in parts[0].split('')) {
    if (ch == '/') {
      r++;
      c = 0;
    } else if (int.tryParse(ch) != null) {
      c += int.parse(ch);
    } else {
      final t = types[ch.toLowerCase()]!;
      g.board[sq(r, c)] = ch == ch.toUpperCase() ? t : -t;
      c++;
    }
  }
  g.whiteToMove = parts[1] == 'w';
  g.castling = 0;
  if (parts[2].contains('K')) g.castling |= 1;
  if (parts[2].contains('Q')) g.castling |= 2;
  if (parts[2].contains('k')) g.castling |= 4;
  if (parts[2].contains('q')) g.castling |= 8;
  if (parts[3] != '-') {
    g.ep = sq(8 - int.parse(parts[3][1]), parts[3].codeUnitAt(0) - 97);
  }
  return g;
}

void main() {
  group('Chess', () {
    test('perft from the start position', () {
      final g = Chess();
      expect(perft(g, 1), 20);
      expect(perft(g, 2), 400);
      expect(perft(g, 3), 8902);
    });

    test('perft on a position full of castling, en passant and pins', () {
      // "Kiwipete". Counts exclude under-promotions, which never arise here
      // at this depth.
      final g = fromFen('r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -');
      expect(perft(g, 1), 48);
      expect(perft(g, 2), 2039);
    });

    test('perft with en passant and checks', () {
      final g = fromFen('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -');
      expect(perft(g, 1), 14);
      expect(perft(g, 2), 191);
      expect(perft(g, 3), 2812);
    });

    test('fool\'s mate is checkmate', () {
      final g = Chess();
      for (final (f, t) in [(sq(6, 5), sq(5, 5)), (sq(1, 4), sq(3, 4)), (sq(6, 6), sq(4, 6)), (sq(0, 3), sq(4, 7))]) {
        g.play(ChessMove(f, t));
      }
      expect(g.inCheck, isTrue);
      expect(g.result, ChessResult.blackWins);
    });

    test('a pawn on the last row becomes a queen', () {
      final g = Chess()..clear();
      g.board[sq(1, 0)] = pawn;
      g.board[sq(7, 7)] = king;
      g.board[sq(0, 7)] = -king;
      g.whiteToMove = true;
      g.play(g.legalMoves().firstWhere((m) => m.from == sq(1, 0)));
      expect(g.board[sq(0, 0)], queen);
    });

    test('castling moves the rook too, and undo puts it back', () {
      final g = Chess()..clear();
      g.board[sq(7, 4)] = king;
      g.board[sq(7, 7)] = rook;
      g.board[sq(0, 4)] = -king;
      g.castling = 1;
      final castle = g.legalMoves().firstWhere((m) => m.to == sq(7, 6));
      g.apply(castle);
      expect(g.board[sq(7, 5)], rook);
      expect(g.board[sq(7, 6)], king);
      g.undo();
      expect(g.board[sq(7, 7)], rook);
      expect(g.board[sq(7, 4)], king);
    });

    test('king against king is a draw', () {
      final g = Chess()..clear();
      g.board[sq(7, 4)] = king;
      g.board[sq(0, 4)] = -king;
      expect(g.result, ChessResult.drawMaterial);
    });

    test('the computer takes a free queen', () {
      final g = Chess()..clear();
      g.board[sq(7, 4)] = king;
      g.board[sq(0, 4)] = -king;
      g.board[sq(4, 4)] = queen;
      g.board[sq(1, 3)] = -knight; // Can't reach. The rook can.
      g.board[sq(4, 0)] = -rook;
      g.whiteToMove = false;
      final m = ChessAi(rng: Random(1)).choose(g);
      expect(m.to, sq(4, 4));
    });

    test('the computer finds mate in one', () {
      final g = Chess()..clear();
      g.board[sq(7, 7)] = king;
      g.board[sq(6, 6)] = pawn;
      g.board[sq(6, 7)] = pawn;
      g.board[sq(0, 0)] = -rook;
      g.board[sq(0, 4)] = -king;
      g.whiteToMove = false;
      final m = ChessAi(rng: Random(1)).choose(g);
      g.play(m);
      expect(g.result, ChessResult.blackWins);
    });

    test('the computer answers quickly from the opening', () {
      final g = Chess()..play(const ChessMove(52, 36)); // e4
      final sw = Stopwatch()..start();
      final m = ChessAi(rng: Random(1)).choose(g);
      expect(g.legalMoves(), contains(m));
      expect(sw.elapsedMilliseconds, lessThan(1500));
    });
  });

  group('Reversi', () {
    test('starts with 2 discs each and 4 opening moves', () {
      final r = Reversi();
      expect(r.count(1), 2);
      expect(r.count(-1), 2);
      expect(r.legalMoves.toSet(), {19, 26, 37, 44});
    });

    test('a move flips the trapped discs and passes the turn', () {
      final r = Reversi();
      final flipped = r.play(19);
      expect(flipped, [27]);
      expect(r.count(1), 4);
      expect(r.turn, -1);
    });

    test('a side with no move passes', () {
      final r = Reversi()..board.fillRange(0, 64, 0);
      r.board[0] = 1;
      r.board[1] = -1;
      r.turn = 1;
      r.play(2);
      expect(r.isOver, isTrue);
    });

    test('the computer values corners and avoids the squares next to them', () {
      Reversi lone(int square) => Reversi()
        ..board.fillRange(0, 64, 0)
        ..board[square] = -1;
      final corner = ReversiAi.evaluate(lone(0), -1);
      final edge = ReversiAi.evaluate(lone(2), -1);
      final nextToCorner = ReversiAi.evaluate(lone(9), -1);
      expect(corner, greaterThan(edge));
      expect(edge, greaterThan(nextToCorner));
    });

    test('the computer always plays a legal move', () {
      final r = Reversi()..play(19);
      expect(r.legalMoves, contains(ReversiAi(rng: Random(1)).choose(r)));
    });

    test('a whole game between computers ends', () {
      final r = Reversi();
      final ai = ReversiAi(depth: 1, rng: Random(2));
      var moves = 0;
      while (!r.isOver && moves < 100) {
        r.play(ai.choose(r));
        moves++;
      }
      expect(r.isOver, isTrue);
    });
  });

  group('Dots and Boxes', () {
    test('closing a box claims it and keeps the turn', () {
      final d = DotsBoxes(size: 2);
      final sides = d.sidesOf(0, 0);
      d.play(sides[0]); // player
      d.play(sides[1]); // computer
      d.play(sides[2]); // player
      expect(d.turn, -1);
      final closed = d.play(sides[3]);
      expect(closed, [0]);
      expect(d.boxes[0], -1);
      expect(d.turn, -1);
    });

    test('a line shared by two boxes can close both', () {
      final d = DotsBoxes(size: 2);
      final middle = d.vLine(0, 1);
      for (final l in {...d.sidesOf(0, 0), ...d.sidesOf(0, 1)}..remove(middle)) {
        d.lines[l] = true;
      }
      expect(d.play(middle).length, 2);
    });

    test('the computer takes a free box', () {
      final d = DotsBoxes(size: 3);
      final s = d.sidesOf(1, 1);
      for (final l in s.take(3)) {
        d.lines[l] = true;
      }
      d.turn = -1;
      expect(DotsAi(rng: Random(1)).choose(d), s[3]);
    });

    test('the computer avoids drawing a third side', () {
      final d = DotsBoxes(size: 2);
      final s = d.sidesOf(0, 0);
      d.lines[s[0]] = true;
      d.lines[s[2]] = true;
      d.turn = -1;
      final l = DotsAi(rng: Random(1)).choose(d);
      expect(d.boxesOf(l).every((b) => d.sidesDrawn(b) < 2), isTrue);
    });

    test('a full game fills every box', () {
      final d = DotsBoxes();
      final ai = DotsAi(rng: Random(3));
      while (!d.isOver) {
        d.play(ai.choose(d));
      }
      expect(d.score(1) + d.score(-1), 25);
    });
  });

  group('Ludo', () {
    test('the track is a closed loop of 52 neighbouring squares', () {
      expect(ludoTrack.length, 52);
      expect(ludoTrack.toSet().length, 52);
      for (var i = 0; i < 52; i++) {
        final (ax, ay) = ludoTrack[i];
        final (bx, by) = ludoTrack[(i + 1) % 52];
        expect(max((ax - bx).abs(), (ay - by).abs()), 1, reason: 'step $i');
      }
    });

    test('each colour enters its home column from the square before its start', () {
      for (var c = 0; c < 4; c++) {
        final last = Ludo.spotOf(c, 50, 0);
        final firstHome = Ludo.spotOf(c, 51, 0);
        expect((last.$1 - firstHome.$1).abs() + (last.$2 - firstHome.$2).abs(), 1, reason: 'colour $c');
      }
    });

    test('a 6 is needed to leave the yard', () {
      final g = Ludo(rng: Random(1));
      g.rollDie(5);
      expect(g.movable, isEmpty);
      g.pass();
      expect(g.current, 1);
      g.current = 0;
      g.rollDie(6);
      expect(g.movable, [0, 1, 2, 3]);
      final m = g.move(0);
      expect(m.to, 0);
      expect(m.again, isTrue);
      expect(g.current, 0);
    });

    test('landing on a rival sends it back to its yard', () {
      final g = Ludo(rng: Random(1));
      g.tokens[0][0] = 3; // bottom start + 3 = loop square 43
      g.tokens[1][0] = 42; // left start 1 + 42 = 43
      g.rollDie(1);
      g.tokens[0][0] = 2;
      final m = g.move(0);
      expect(m.captured, [(1, 0)]);
      expect(g.tokens[1][0], -1);
      expect(m.again, isTrue);
    });

    test('safe squares protect tokens', () {
      final g = Ludo(rng: Random(1));
      g.tokens[0][0] = 7; // loop square 47
      g.tokens[1][0] = 47; // loop square 48, a star
      g.rollDie(1);
      final m = g.move(0);
      expect(m.captured, isEmpty);
      expect(g.tokens[1][0], 47);
    });

    test('home needs an exact roll', () {
      final g = Ludo(rng: Random(1));
      g.tokens[0][0] = 54;
      g.rollDie(3);
      expect(g.movable, isEmpty);
      g.pass();
      g.current = 0;
      g.rollDie(2);
      expect(g.move(0).to, Ludo.home);
    });

    test('three 6s in a row lose the turn', () {
      final g = Ludo(rng: Random(1));
      g.tokens[0][0] = 10;
      for (var i = 0; i < 2; i++) {
        g.rollDie(6);
        g.move(0);
      }
      g.rollDie(6);
      expect(g.movable, isEmpty);
      g.pass();
      expect(g.current, 1);
    });

    test('computers can play a whole game to the end', () {
      final g = Ludo(rng: Random(4));
      var turns = 0;
      while (g.winner == null && turns < 5000) {
        g.rollDie();
        final options = g.movable;
        if (options.isEmpty) {
          g.pass();
        } else {
          g.move(ludoAiChoose(g));
        }
        turns++;
      }
      expect(g.winner, isNotNull);
    });
  });

  group('Snakes and Ladders', () {
    test('ladders climb and snakes slide', () {
      final s = SnakesLadders(players: 1);
      final t = s.takeTurn(4);
      expect(t.end, 25);
      expect(t.climbed, isTrue);
      s.positions[0] = 25;
      expect(s.takeTurn(2).end, 5);
    });

    test('rolling past 100 bounces back', () {
      final s = SnakesLadders(players: 1)..positions[0] = 97;
      expect(s.takeTurn(5).end, 98);
    });

    test('exactly 100 wins', () {
      final s = SnakesLadders(players: 2)..positions[0] = 96;
      s.takeTurn(4);
      expect(s.winner, 0);
    });

    test('squares snake back and forth from the bottom-left', () {
      expect(SnakesLadders.cellOf(1), (0, 9));
      expect(SnakesLadders.cellOf(10), (9, 9));
      expect(SnakesLadders.cellOf(11), (9, 8));
      expect(SnakesLadders.cellOf(100), (0, 0));
    });

    test('no square is both a snake and a ladder', () {
      expect(SnakesLadders.ladders.keys.toSet().intersection(SnakesLadders.snakes.keys.toSet()), isEmpty);
      for (final end in [...SnakesLadders.ladders.values, ...SnakesLadders.snakes.values]) {
        expect(SnakesLadders.ladders.containsKey(end) || SnakesLadders.snakes.containsKey(end), isFalse);
      }
    });
  });

  group('Sudoku', () {
    test('a generated puzzle has one solution that fits the rules', () {
      final s = Sudoku(rng: Random(5))..generate(clues: 32);
      expect(Sudoku.countSolutions(s.cells), 1);
      expect(s.cells.where((c) => c != 0).length, greaterThanOrEqualTo(32));
      for (var i = 0; i < 81; i++) {
        final d = s.solution[i];
        s.solution[i] = 0;
        expect(Sudoku.canPlace(s.solution, i, d), isTrue);
        s.solution[i] = d;
        if (s.given[i]) expect(s.cells[i], d);
      }
    });

    test('only the right digit can be entered', () {
      final s = Sudoku(rng: Random(6))..generate();
      final i = s.cells.indexOf(0);
      final right = s.solution[i];
      expect(s.enter(i, right % 9 + 1), isFalse);
      expect(s.enter(i, right), isTrue);
      expect(s.cells[i], right);
    });

    test('levels get harder', () {
      expect(Sudoku.cluesFor(2), lessThan(Sudoku.cluesFor(1)));
      expect(Sudoku.cluesFor(50), 26);
    });
  });
}
