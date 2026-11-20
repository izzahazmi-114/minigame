import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/tangram/tangram_game.dart';
import 'package:minigame/games/tangram/tangram_logic.dart';

void main() {
  group('Tangram puzzles', () {
    for (final pz in tanPuzzles) {
      test('${pz.name} uses the full set, every slot fits its piece, and nothing overlaps', () {
        final shapes = [for (final s in pz.slots) s.shape.index]..sort();
        expect(shapes, [for (final s in TanShape.set) s.index]..sort());
        for (final s in pz.slots) {
          expect(s.fittingTurn(), isNotNull, reason: '${s.shape} at ${s.corners}');
        }
        // Sample the bounds finely: no point is in two slots.
        final (lo, hi) = pz.bounds;
        const step = 0.05;
        var covered = 0;
        // Offsets keep sample points off the grid's straight and diagonal edges.
        for (var j = 0; lo.dy + j * step < hi.dy; j++) {
          for (var i = 0; lo.dx + i * step < hi.dx; i++) {
            final x = lo.dx + i * step + 0.0137, y = lo.dy + j * step + 0.0311;
            final n = pz.slots.where((s) => pointInPolygon(Offset(x, y), s.corners)).length;
            expect(n, lessThanOrEqualTo(1), reason: 'overlap at ($x, $y)');
            covered += n;
          }
        }
        expect(covered, greaterThan(0));
        // Each slot's exact area (shoelace) adds up to the set's total of 8.
        var area = 0.0;
        for (final sl in pz.slots) {
          final c = sl.corners;
          var a = 0.0;
          for (var k = 0; k < c.length; k++) {
            final p = c[k], q = c[(k + 1) % c.length];
            a += p.dx * q.dy - q.dx * p.dy;
          }
          area += a.abs() / 2;
        }
        expect(area, closeTo(8, 1e-9));
      });
    }
  });

  group('Tangram board', () {
    test('a piece snaps only when close and turned the right way', () {
      final b = TanBoard(tanPuzzles[0]);
      final slot = b.puzzle.slots.firstWhere((s) => s.shape == TanShape.large);
      final piece = b.pieces.firstWhere((p) => p.shape == TanShape.large);
      final turn = slot.fittingTurn()!;
      piece
        ..turn = (turn + 1) % 4
        ..pos = slot.center + const Offset(0.2, 0.1);
      expect(b.drop(piece), isFalse);
      piece.turn = turn;
      piece.pos = slot.center + const Offset(2, 0);
      expect(b.drop(piece), isFalse);
      piece.pos = slot.center + const Offset(0.2, 0.1);
      expect(b.drop(piece), isTrue);
      expect(piece.pos, slot.center);
      // The other large triangle can't take the same slot.
      final other = b.pieces.lastWhere((p) => p.shape == TanShape.large);
      other
        ..turn = turn
        ..pos = slot.center;
      expect(b.drop(other), isFalse);
    });

    test('the square fits whichever way it is turned', () {
      final b = TanBoard(tanPuzzles[0]);
      final slot = b.puzzle.slots.firstWhere((s) => s.shape == TanShape.square);
      final sq = b.pieces.firstWhere((p) => p.shape == TanShape.square);
      for (var t = 0; t < 4; t++) {
        sq
          ..turn = t
          ..pos = slot.center;
        expect(b.drop(sq), isTrue);
      }
    });
  });

  testWithGame<TangramGame>('solving every puzzle ends the game with a score', () => TangramGame(rng: Random(1)), (game) async {
    for (var level = 0; level < tanPuzzles.length; level++) {
      expect(game.level, level);
      final free = [...game.board.pieces];
      for (final s in game.puzzle.slots) {
        final p = free.firstWhere((p) => p.shape == s.shape);
        free.remove(p);
        p
          ..turn = s.fittingTurn()!
          ..pos = s.center + const Offset(0.15, -0.1);
        game.release(p);
      }
      expect(game.board.solved, isTrue);
      for (var i = 0; i < 150; i++) {
        game.update(1 / 60);
      }
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.solvedCount, tanPuzzles.length);
    expect(game.score.value, greaterThan(tanPuzzles.length * 100));
  });

  testWithGame<TangramGame>('tapping a piece turns it and hints cost points', () => TangramGame(rng: Random(2)), (game) async {
    final p = game.board.pieces.first;
    final before = p.turn;
    expect(game.pieceAt(game.toWorld(p.pos)), p);
    game.rotate(p);
    expect(p.turn, (before + 1) % 4);
    game.hint();
    expect(game.hints, 1);
    expect(game.hintSlot, isNotNull);
  });
}
