import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/crystal_drift/crystal_logic.dart';
import 'package:minigame/games/laser_lab/laser_logic.dart';
import 'package:minigame/games/pipe_flow/pipe_logic.dart';
import 'package:minigame/games/potion_sort/potion_logic.dart';
import 'package:minigame/games/rope_swing/swing_logic.dart';
import 'package:minigame/games/stack_tower/stack_logic.dart';

void main() {
  group('Stack Tower', () {
    test('a perfect drop keeps the full width', () {
      final t = StackTower();
      final r = t.drop(3);
      expect(r.perfect, isTrue);
      expect(t.top.width, StackTower.startWidth);
    });

    test('an offset drop cuts off the overhang', () {
      final t = StackTower();
      final r = t.drop(50);
      expect(r.perfect, isFalse);
      expect(t.top.width, closeTo(StackTower.startWidth - 50, 0.001));
      expect(r.cutRight! - r.cutLeft!, closeTo(50, 0.001));
    });

    test('missing the tower entirely ends the run', () {
      final t = StackTower();
      expect(t.drop(StackTower.startWidth + 10).missed, isTrue);
    });

    test('three perfect drops in a row regrow width', () {
      final t = StackTower()..drop(60);
      final narrow = t.top.width;
      t
        ..drop(t.top.x)
        ..drop(t.top.x)
        ..drop(t.top.x);
      expect(t.top.width, closeTo(narrow + StackTower.growAmount, 0.001));
    });
  });

  group('Pipe Flow', () {
    test('rotating four times returns a pipe to where it started', () {
      for (var m = 0; m < 16; m++) {
        expect(rotateClockwise(rotateClockwise(rotateClockwise(rotateClockwise(m)))), m);
      }
      expect(rotateClockwise(north), east);
      expect(rotateClockwise(west), north);
    });

    test('generated boards start unsolved but can always be solved', () {
      final rng = Random(5);
      for (var i = 0; i < 30; i++) {
        final board = PipeBoard.generate(4 + i % 5, rng);
        expect(board.isSolved, isFalse);
        expect(board.flowers, isNotEmpty);
        expect(_solvePipes(board), isTrue, reason: 'board $i');
      }
    });
  });

  group('Crystal Drift', () {
    test('equal gems fuse once per move', () {
      final b = CrystalBoard(rng: Random(1));
      b.gems.clear();
      for (var x = 0; x < 4; x++) {
        b.spawnGem(tier: 1, cell: x);
      }
      final r = b.swipe(Swipe.left);
      expect(r.moved, isTrue);
      final row = [for (var x = 0; x < CrystalBoard.size; x++) b.gemAt(x)?.tier];
      expect(row.take(2), [2, 2]);
    });

    test('rocks stop gems and crack when merges happen beside them', () {
      final b = CrystalBoard(rng: Random(1));
      b.gems.clear();
      b.addRock(2);
      b.spawnGem(tier: 3, cell: 0);
      b.spawnGem(tier: 3, cell: 1);
      b.spawnGem(tier: 1, cell: 4);
      b.swipe(Swipe.right);
      // Gems left of the rock pile up against it and merge next to it.
      expect(b.gemAt(1)?.tier, 4);
      expect(b.rockAt(2)!.hp, 2);
      expect(b.gemAt(4)?.tier, 1);
    });

    test('a full board with no equal neighbours is stuck', () {
      final b = CrystalBoard(rng: Random(1));
      b.gems.clear();
      for (var c = 0; c < CrystalBoard.size * CrystalBoard.size; c++) {
        b.spawnGem(tier: (c + (c ~/ CrystalBoard.size)) % 2 + 1 + (c % 3) * 2, cell: c);
      }
      expect(b.isStuck, isTrue);
    });
  });

  group('Potion Sort', () {
    test('pouring moves the whole top color run that fits', () {
      final b = PotionBoard([
        [0, 1, 1],
        [2, 2, 2, 1],
        [],
      ]);
      expect(b.pour(1, 0), 1);
      expect(b.bottles[0], [0, 1, 1, 1]);
      expect(b.canPour(0, 1), isFalse); // full target
      expect(b.pour(0, 2), 3);
      b.undo();
      expect(b.bottles[2], isEmpty);
    });

    test('generated levels are solvable and not already solved', () {
      final rng = Random(2);
      for (var level = 1; level <= 7; level++) {
        final b = PotionBoard.generate(level, rng);
        expect(b.isSolved, isFalse);
        expect(b.isSolvable(), isTrue);
      }
    });
  });

  group('Laser Lab', () {
    test('mirrors bend the beam', () {
      expect(reflect((dx: 1, dy: 0), Mirror.slash), (dx: 0, dy: -1));
      expect(reflect((dx: 1, dy: 0), Mirror.backslash), (dx: 0, dy: 1));
    });

    test('generated levels start unsolved and flipping can solve them', () {
      final rng = Random(4);
      for (var level = 1; level <= 8; level++) {
        final b = LaserBoard.generate(level, rng);
        expect(b.isSolved, isFalse);
        expect(_solveLaser(b), isTrue, reason: 'level $level');
      }
    });
  });

  group('Rope Swing', () {
    test('holding on pumps the swing higher over time', () {
      final s = RopeSwing(rng: Random(1));
      final startY = s.position.y;
      var highest = startY;
      for (var i = 0; i < 60 * 12; i++) {
        s.step(1 / 60);
        highest = min(highest, s.position.y);
      }
      expect(highest, lessThan(startY - 40));
    });

    test('the rope keeps the monkey within reach of the branch', () {
      final s = RopeSwing(rng: Random(1));
      final anchor = s.attached!;
      for (var i = 0; i < 300; i++) {
        s.step(1 / 60);
        expect(s.position.distanceTo(anchor), lessThanOrEqualTo(s.ropeLength + 0.5));
      }
      expect(s.dead, isFalse);
    });

    test('letting go with nothing to grab ends in the river', () {
      final s = RopeSwing(rng: Random(1))..release();
      for (var i = 0; i < 600 && !s.dead; i++) {
        s.step(1 / 60);
      }
      expect(s.dead, isTrue);
    });

    test('a well-timed release and grab carries the monkey forward', () {
      final s = RopeSwing(rng: Random(1));
      // Swing until rising to the right with speed, then let go and grab
      // the next branch.
      for (var i = 0; i < 1200 && !(s.velocity.x > 450 && s.velocity.y < 0); i++) {
        s.step(1 / 60);
      }
      s.release();
      var grabbed = false;
      for (var i = 0; i < 120 && !grabbed; i++) {
        s.step(1 / 60);
        if (s.position.x > s.anchors[1].x - 150) grabbed = s.grab();
      }
      expect(grabbed, isTrue);
      expect(s.attached, isNot(s.anchors.first));
    });
  });
}

/// Brute force: try every rotation of every tile (small boards only), or for
/// larger boards rely on the known generator tree by checking that some
/// rotation per tile connects each tile to its neighbours.
bool _solvePipes(PipeBoard board) {
  // Rotations are independent per tile, so solve by search with pruning.
  final n = board.size;
  final original = [...board.pipes];
  bool fits(int cell) {
    final x = cell % n, y = cell ~/ n;
    final m = board.pipes[cell];
    // Edges of the board must stay closed.
    if (x == 0 && m & west != 0) return false;
    if (y == 0 && m & north != 0) return false;
    if (x == n - 1 && m & east != 0) return false;
    if (y == n - 1 && m & south != 0) return false;
    // Must agree with already placed left and upper neighbours.
    if (x > 0 && ((m & west != 0) != (board.pipes[cell - 1] & east != 0))) return false;
    if (y > 0 && ((m & north != 0) != (board.pipes[cell - n] & south != 0))) return false;
    return true;
  }

  bool search(int cell) {
    if (cell == board.pipes.length) return board.isSolved;
    final start = board.pipes[cell];
    final turns = cell == board.source ? 1 : 4;
    for (var r = 0; r < turns; r++) {
      if (fits(cell) && search(cell + 1)) return true;
      if (cell != board.source) board.pipes[cell] = rotateClockwise(board.pipes[cell]);
    }
    board.pipes[cell] = start;
    return false;
  }

  final ok = search(0);
  board.pipes.setAll(0, original);
  return ok;
}

bool _solveLaser(LaserBoard board) {
  final cells = board.mirrors.keys.toList();
  for (var mask = 0; mask < 1 << cells.length; mask++) {
    for (var i = 0; i < cells.length; i++) {
      if (mask & (1 << i) != 0) board.flip(cells[i]);
    }
    final solved = board.isSolved;
    for (var i = 0; i < cells.length; i++) {
      if (mask & (1 << i) != 0) board.flip(cells[i]);
    }
    if (solved) return true;
  }
  return false;
}
