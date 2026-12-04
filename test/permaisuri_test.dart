import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/permaisuri/queens_logic.dart';

/// One answer (checked by brute force): queens on 1, 8, 10, 19, 22.
QueensPuzzle fixture() => QueensPuzzle.parse(['babdd', 'bbbbd', 'cbddd', 'cccdd', 'cceed']);

const List<int> fixtureAnswer = [1, 8, 10, 19, 22];

QueensBoard withQueens(List<int> cells) {
  final b = QueensBoard(fixture());
  for (final c in cells) {
    b.tap(c);
    b.tap(c);
  }
  return b;
}

void main() {
  group('Permaisuri rules', () {
    test('parse numbers regions by first appearance', () {
      final p = fixture();
      expect(p.size, 5);
      expect(p.regions[0], 0);
      expect(p.regions[1], 1);
      expect(p.regionCells[1], [1]);
      expect(p.regionCells.length, 5);
    });

    test('tap cycles empty, cross, queen, empty', () {
      final b = QueensBoard(fixture());
      b.tap(4);
      expect(b.marks[4], Mark.cross);
      b.tap(4);
      expect(b.marks[4], Mark.queen);
      b.tap(4);
      expect(b.marks[4], Mark.empty);
    });

    test('queens in a row, column or region clash', () {
      expect(withQueens([0, 2]).clashes, {0, 2});
      expect(withQueens([0, 10]).clashes, {0, 10});
      expect(withQueens([0, 7]).clashes, {0, 7});
    });

    test('touching queens clash, even across a region border', () {
      expect(withQueens([3, 7]).clashes, {3, 7});
    });

    test('the answer solves it; four queens do not', () {
      final b = withQueens([1, 8, 10, 19]);
      expect(b.solved, isFalse);
      b.tap(22);
      b.tap(22);
      expect(b.solved, isTrue);
      expect(b.clashes, isEmpty);
    });

    test('a stroke paints crosses, never touches queens, and undoes in one go', () {
      final b = withQueens([2]);
      b.strokeStart(0);
      b.strokeOver(1);
      b.strokeOver(2);
      b.strokeOver(1);
      b.strokeOver(3);
      b.strokeEnd();
      expect(b.crosses, {0, 1, 3});
      expect(b.queens, {2});
      expect(b.undo(), isTrue);
      expect(b.crosses, isEmpty);
      expect(b.queens, {2});
    });

    test('a stroke from a cross clears crosses; from a queen does nothing', () {
      final b = QueensBoard(fixture());
      b.tap(0);
      b.tap(1);
      b.strokeStart(0);
      b.strokeOver(1);
      b.strokeEnd();
      expect(b.crosses, isEmpty);
      b.tap(2);
      b.tap(2);
      b.strokeStart(2);
      b.strokeOver(3);
      b.strokeEnd();
      expect(b.marks[3], Mark.empty);
      b.undo(); // the queen's second tap
      b.undo(); // the queen's first tap
      b.undo(); // the clearing stroke
      expect(b.crosses, {0, 1});
    });

    test('undo and restart clear clashes', () {
      final b = withQueens([0, 2]);
      b.undo();
      expect(b.clashes, isEmpty);
      b.tap(2);
      expect(b.clashes, {0, 2});
      b.restart();
      expect(b.marks.every((m) => m == Mark.empty), isTrue);
      expect(b.clashes, isEmpty);
      expect(b.undo(), isFalse);
    });
  });
}
