import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/tolak_kotak/kotak_logic.dart';

KotakBoard small() => KotakBoard.parse([
  '#######',
  '#     #',
  '# @\$ .#',
  '#  \$  #',
  '#   . #',
  '#######',
]);

void main() {
  group('Tolak Kotak rules', () {
    test('parse reads the room', () {
      final b = small();
      expect(b.room.width, 7);
      expect(b.room.height, 6);
      expect(b.player, 2 * 7 + 2);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
      expect(b.room.goals, {2 * 7 + 5, 4 * 7 + 4});
      expect(b.room.isWall(0), isTrue);
      expect(b.room.isWall(8), isFalse);
    });

    test('walking, pushing and blocked moves', () {
      final b = small();
      expect(b.step(Dir.up), StepResult.walked);
      expect(b.step(Dir.down), StepResult.walked);
      expect(b.step(Dir.right), StepResult.pushed);
      expect(b.crates.contains(2 * 7 + 4), isTrue);
      expect(b.player, 2 * 7 + 3);
      expect(b.pushes, 1);
      expect(b.steps, 3);
      final two = KotakBoard.parse(['######', '#@\$\$ #', '######']);
      expect(two.step(Dir.right), StepResult.blocked);
      expect(two.steps, 0);
      final wall = KotakBoard.parse(['####', '#@\$#', '####']);
      expect(wall.step(Dir.right), StepResult.blocked);
      expect(wall.step(Dir.up), StepResult.blocked);
      expect(wall.steps, 0);
    });

    test('solved when every crate is on a goal', () {
      final b = KotakBoard.parse(['#####', '#@\$.#', '#####']);
      expect(b.isSolved, isFalse);
      b.step(Dir.right);
      expect(b.isSolved, isTrue);
    });

    test('pathTo walks around crates and never pushes', () {
      final b = small();
      const target = 4 * 7 + 5;
      expect(b.pathTo(target)!.length, 5);
      expect(b.walkTo(target), isTrue);
      expect(b.player, target);
      expect(b.pushes, 0);
      expect(b.steps, 5);
      expect(b.pathTo(0), isNull);
      expect(b.pathTo(2 * 7 + 3), isNull);
      expect(b.walkTo(b.player), isFalse);
      final boxed = KotakBoard.parse(['#######', '#@\$   #', '#######']);
      expect(boxed.pathTo(1 * 7 + 4), isNull);
      expect(boxed.walkTo(1 * 7 + 4), isFalse);
    });

    test('undo takes back the last push and the walking before it', () {
      final b = small();
      b.step(Dir.up);
      expect(b.canUndo, isFalse);
      b.undo();
      expect(b.player, 1 * 7 + 2);
      b.step(Dir.down);
      b.step(Dir.right);
      b.step(Dir.up);
      b.undo();
      expect(b.pushes, 0);
      expect(b.player, 2 * 7 + 2);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
      b.step(Dir.right);
      b.restart();
      expect(b.pushes, 0);
      expect(b.steps, 0);
      expect(b.canUndo, isFalse);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
    });

    test('stuck crate in a corner, but not on a goal', () {
      expect(KotakBoard.parse(['#####', '#\$  #', '# @.#', '#####']).hasStuckCrate, isTrue);
      expect(KotakBoard.parse(['#####', '#*  #', '# @ #', '#####']).hasStuckCrate, isFalse);
      expect(small().hasStuckCrate, isFalse);
    });
  });
}
