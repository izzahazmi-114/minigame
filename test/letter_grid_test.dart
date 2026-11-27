import 'dart:io';
import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/letter_grid/letter_grid_game.dart';
import 'package:minigame/games/letter_grid/letter_grid_logic.dart';
import 'package:minigame/shared/dictionary.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A grid that spells CAT along the top and has a Qu die.
///   C A T S
///   O D E Q
///   G R I N
///   X Y Z L
final grid = LetterGrid('CATSODEQGRINXYZL'.split(''));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final real = Dictionary(File('assets/words/english.txt').readAsLinesSync().where((w) => w.isNotEmpty));

  group('Letter Grid logic', () {
    test('dice touch sideways and diagonally, not further', () {
      expect(grid.touching(0, 1), isTrue);
      expect(grid.touching(0, 5), isTrue);
      expect(grid.touching(0, 2), isFalse);
      expect(grid.touching(0, 0), isFalse);
      expect(grid.touching(3, 4), isFalse); // end of one row, start of the next
    });

    test('a path must touch and never reuse a die', () {
      expect(grid.validPath([0, 1, 2]), isTrue);
      expect(grid.validPath([0, 2]), isFalse);
      expect(grid.validPath([0, 1, 0]), isFalse);
      expect(grid.wordFor([0, 1, 2]), 'cat');
    });

    test('the Q die spells qu', () {
      expect(grid.label(7), 'Qu');
      expect(grid.spell(7), 'qu');
    });

    test('finds every word with a real path', () {
      final words = grid.findAll(Dictionary(const ['cat', 'cats', 'cod', 'sea', 'quiet', 'act', 'cattle']));
      expect(words.keys, containsAll(['cat', 'cats', 'cod', 'sea', 'quiet']));
      expect(words.keys, isNot(contains('act'))); // C and T don't touch
      expect(words.keys, isNot(contains('cattle'))); // needs two Ts
      for (final MapEntry(key: w, value: p) in words.entries) {
        expect(grid.validPath(p), isTrue, reason: w);
        expect(grid.wordFor(p), w);
      }
    });

    test('prefix lookups', () {
      final d = Dictionary(const ['apple', 'apply']);
      expect(d.hasPrefix('app'), isTrue);
      expect(d.hasPrefix('apz'), isFalse);
      expect(real.hasPrefix('elephan'), isTrue);
      expect(real.hasPrefix('qxz'), isFalse);
    });

    test('every die face is a letter', () {
      expect(letterDice.length, 16);
      for (final d in letterDice) {
        expect(d, matches(RegExp(r'^[A-Z]{6}$')));
      }
    });

    test('shaken grids have plenty of everyday words and solve fast', () {
      final rng = Random(11);
      final sw = Stopwatch()..start();
      for (var i = 0; i < 10; i++) {
        final (g, words) = shakeGoodGrid(rng, real);
        expect(words.length, greaterThan(20));
        for (final p in words.values) {
          expect(g.validPath(p), isTrue);
        }
      }
      // Ten good grids, including any re-shakes, in well under a second each.
      expect(sw.elapsedMilliseconds, lessThan(5000));
    });

    test('longer words score more', () {
      expect(LetterGrid.pointsFor(2), 0);
      expect(LetterGrid.pointsFor(3), 1);
      expect(LetterGrid.pointsFor(5), greaterThan(LetterGrid.pointsFor(4)));
      expect(LetterGrid.pointsFor(10), 12);
    });
  });

  group('Letter Grid game', () {
    LetterGridGame make() => LetterGridGame(rng: Random(1), dictionary: Dictionary(const ['cat', 'tide']));

    Future<void> settle(LetterGridGame game) async {
      game.grid = grid;
      for (var i = 0; i < 80; i++) {
        game.update(1 / 60);
      }
    }

    testWithGame<LetterGridGame>('dragging a real word scores it once', make, (game) async {
      await settle(game);
      for (final i in [0, 1, 2]) {
        game.select(i);
      }
      expect(game.currentWord, 'cat');
      expect(game.submit(), WordResult.found);
      expect(game.score.value, 1);
      for (final i in [0, 1, 2]) {
        game.select(i);
      }
      expect(game.submit(), WordResult.repeat);
      expect(game.score.value, 1);
      expect(game.found, ['cat']);
    });

    testWithGame<LetterGridGame>('made-up words and short ones score nothing', make, (game) async {
      await settle(game);
      for (final i in [0, 4, 8]) {
        game.select(i);
      }
      expect(game.submit(), WordResult.notWord);
      game.select(0);
      game.select(1);
      expect(game.submit(), WordResult.tooShort);
      expect(game.score.value, 0);
    });

    testWithGame<LetterGridGame>('far dice are skipped and going back undoes a letter', make, (game) async {
      await settle(game);
      game.select(0);
      game.select(2); // not touching
      expect(game.path, [0]);
      game.select(1);
      game.select(2);
      game.select(1); // back one
      expect(game.path, [0, 1]);
    });

    testWithGame<LetterGridGame>('no input while the dice are shaking', make, (game) async {
      expect(game.shaking, greaterThan(0));
      game.select(0);
      expect(game.path, isEmpty);
    });

    testWithGame<LetterGridGame>('one reshake per run, and found words stay', make, (game) async {
      await settle(game);
      game.found.add('cat');
      game.reshake();
      expect(game.shakesLeft, 0);
      expect(game.shaking, greaterThan(0));
      expect(game.found, ['cat']);
      for (var i = 0; i < 80; i++) {
        game.update(1 / 60);
      }
      final before = game.grid;
      game.reshake();
      expect(game.grid, same(before));
    });

    testWithGame<LetterGridGame>('the clock running out ends the game', make, (game) async {
      await settle(game);
      for (var i = 0; i < 60 * 125 && !game.isGameOver.value; i++) {
        game.update(1 / 60);
      }
      expect(game.isGameOver.value, isTrue);
    });

    testWithGame<LetterGridGame>('each die can be hit at its centre', make, (game) async {
      for (var i = 0; i < 16; i++) {
        expect(game.dieAt(game.dieCenter(i)), i);
      }
      // The gap between dice is not a hit.
      expect(game.dieAt((game.dieCenter(0) + game.dieCenter(5)) / 2), isNull);
    });
  });
}
