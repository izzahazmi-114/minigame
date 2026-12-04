import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/robot_pantul/pantul_logic.dart';
import 'package:minigame/games/tolak_kotak/kotak_logic.dart' show Dir;

void main() {
  group('Robot Pantul rules', () {
    test('a robot slides to the board edge', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      expect(b.move(0, Dir.right), isTrue);
      expect(b.robots[0], 3);
      expect(b.moves, 1);
    });

    test('a robot stops before a block and before another robot', () {
      final b = PantulBoard.parse(['0.#.', '....', '1...', '...*']);
      b.move(0, Dir.right);
      expect(b.robots[0], 1);
      b.move(0, Dir.left);
      expect(b.robots[0], 0);
      b.move(0, Dir.down);
      expect(b.robots[0], 4);
    });

    test('an edge wall stops a robot from both sides', () {
      final a = PantulBoard.parse(['0...', '....', '....', '1..*'], walls: {(1, Dir.right)});
      a.move(0, Dir.right);
      expect(a.robots[0], 1);
      final b = PantulBoard.parse(['...0', '....', '....', '1..*'], walls: {(1, Dir.right)});
      b.move(0, Dir.left);
      expect(b.robots[0], 2);
    });

    test('a move that goes nowhere is not counted', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      expect(b.move(0, Dir.left), isFalse);
      expect(b.moves, 0);
      expect(b.undo(), isFalse);
    });

    test('sliding over the goal does not win; stopping on it does', () {
      final a = PantulBoard.parse(['0.*.', '....', '....', '....']);
      a.move(0, Dir.right);
      expect(a.robots[0], 3);
      expect(a.solved, isFalse);
      final b = PantulBoard.parse(['0.*#', '....', '....', '....']);
      b.move(0, Dir.right);
      expect(b.robots[0], 2);
      expect(b.solved, isTrue);
    });

    test('a helper on the goal does not win', () {
      final b = PantulBoard.parse(['1.*#', '0...', '....', '....']);
      b.move(1, Dir.right);
      expect(b.robots[1], 2);
      expect(b.solved, isFalse);
    });

    test('undo and restart', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      b.move(0, Dir.right);
      b.move(0, Dir.down);
      expect(b.undo(), isTrue);
      expect(b.robots[0], 3);
      expect(b.moves, 1);
      b.restart();
      expect(b.robots, [0]);
      expect(b.moves, 0);
    });

    test('stars', () {
      expect(pantulStars(5, 5, hintUsed: false), 3);
      expect(pantulStars(7, 5, hintUsed: false), 2);
      expect(pantulStars(8, 5, hintUsed: false), 1);
      expect(pantulStars(5, 5, hintUsed: true), 1);
    });

    test('keys are unique per position', () {
      expect(pantulKey([0, 1]), isNot(pantulKey([1, 0])));
    });
  });
}
