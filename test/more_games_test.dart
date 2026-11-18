import 'dart:math';

import 'package:flame/components.dart' show Vector2;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/color_flood/color_flood_game.dart';
import 'package:minigame/games/color_flood/flood_logic.dart';
import 'package:minigame/games/fishing_pond/fishing_logic.dart';
import 'package:minigame/games/fishing_pond/fishing_pond_game.dart';
import 'package:minigame/games/picture_logic/nonogram_logic.dart';
import 'package:minigame/games/picture_logic/picture_logic_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Color Flood', () {
    test('picking a colour soaks up touching tiles of that colour', () {
      final f = ColorFlood(rng: Random(1))
        ..size = 3
        ..colors = 3
        ..moveLimit = 10
        ..moves = 0;
      f.cells = [0, 1, 2, 1, 1, 2, 2, 2, 2];
      f.joinedAt = List.filled(9, -1);
      f.joinedOnMove = List.filled(9, -1);
      expect(f.pick(1), 3);
      expect(f.region().toSet(), {0, 1, 3, 4});
      expect(f.pick(2), 5);
      expect(f.won, isTrue);
    });

    test('picking your current colour does nothing', () {
      final f = ColorFlood(rng: Random(1));
      expect(f.pick(f.current), -1);
      expect(f.moves, 0);
    });

    test('every level can be won within its move limit', () {
      for (var level = 1; level <= 10; level++) {
        final f = ColorFlood(rng: Random(level))..startLevel(level);
        expect(ColorFlood.greedySolve(f.cells, f.size, f.colors), lessThanOrEqualTo(f.moveLimit));
        // Playing the solver's own moves wins within the limit.
        for (final c in ColorFlood.greedyPlan(f.cells, f.size, f.colors)) {
          expect(f.pick(c), greaterThanOrEqualTo(0), reason: 'level $level');
        }
        expect(f.won, isTrue, reason: 'level $level');
        expect(f.moves, lessThanOrEqualTo(f.moveLimit));
      }
    });

    test('running out of moves loses the level', () {
      final f = ColorFlood(rng: Random(3))..startLevel(5);
      var c = 0;
      while (!f.won && !f.lost) {
        c = (c + 1) % f.colors;
        if (c == f.current) c = (c + 1) % f.colors;
        // Only ever alternate two colours, which can't flood a 5-colour board.
        f.pick(c % 2);
        if (f.pick((c + 1) % 2) < 0 && f.pick(c % 2) < 0) break;
      }
      expect(f.lost, isTrue);
      expect(f.pick(2), -1);
    });

    testWithGame<ColorFloodGame>('winning a level moves on to a bigger board', () => ColorFloodGame(rng: Random(2)), (game) async {
      await game.ready();
      final f = game.flood;
      final size = f.size;
      f.cells = List.filled(f.size * f.size, 1)..[0] = 0;
      game.choose(1);
      expect(f.won, isTrue);
      expect(game.score.value, greaterThan(0));
      for (var i = 0; i < 120; i++) {
        game.update(1 / 60);
      }
      expect(f.level, 2);
      expect(f.size, size + 1);
    });
  });

  group('Picture Logic', () {
    test('clues count runs of filled squares', () {
      expect(PicturePuzzle.clueOf([true, true, false, true, false]), [2, 1]);
      expect(PicturePuzzle.clueOf([false, false]), [0]);
    });

    test('every puzzle is rectangular and solvable without guessing', () {
      for (final p in puzzles) {
        expect(p.picture.every((r) => r.length == p.cols), isTrue, reason: p.name);
        expect(solvableByLines(p), isTrue, reason: p.name);
      }
    });

    test('the solver rejects a puzzle with two answers', () {
      expect(solvableByLines(const PicturePuzzle('x', ['#.', '.#'], 0)), isFalse);
    });

    test('filling right squares solves it; a wrong one is a mistake', () {
      final n = Nonogram(puzzles.first);
      expect(n.fill(0, 0), FillResult.mistake);
      expect(n.marks[0][0], CellMark.crossed);
      expect(n.mistakes, 1);
      for (var r = 0; r < n.puzzle.rows; r++) {
        for (var c = 0; c < n.puzzle.cols; c++) {
          if (n.puzzle.filledAt(r, c)) expect(n.fill(r, c), FillResult.filled);
        }
      }
      expect(n.solved, isTrue);
    });

    test('crosses are free notes and can be removed', () {
      final n = Nonogram(puzzles.first);
      n.setCross(1, 1, true);
      expect(n.marks[1][1], CellMark.crossed);
      expect(n.fill(1, 1), FillResult.ignored);
      n.setCross(1, 1, false);
      expect(n.fill(1, 1), FillResult.filled);
    });

    testWithGame<PictureLogicGame>('solving a picture reveals it and opens the next', PictureLogicGame.new, (game) async {
      await game.ready();
      final p = game.puzzle;
      for (var r = 0; r < p.rows; r++) {
        for (var c = 0; c < p.cols; c++) {
          if (p.filledAt(r, c)) game.tapCell(r, c);
        }
      }
      expect(game.board.solved, isTrue);
      expect(game.revealing, isNotNull);
      expect(game.score.value, p.rows * p.cols + 25);
      for (var i = 0; i < 150; i++) {
        game.update(1 / 60);
      }
      expect(game.puzzleIndex, 1);
      expect(game.solvedCount, 1);
    });

    testWithGame<PictureLogicGame>('three wrong squares end the run', PictureLogicGame.new, (game) async {
      await game.ready();
      final p = game.puzzle;
      final wrong = [
        for (var r = 0; r < p.rows; r++)
          for (var c = 0; c < p.cols; c++)
            if (!p.filledAt(r, c)) (r, c),
      ];
      for (final (r, c) in wrong.take(3)) {
        final world = game.gridOrigin + Vector2(c * game.cell + game.cell / 2, r * game.cell + game.cell / 2);
        expect(game.cellAt(world), (r, c));
        game.tapCell(r, c);
      }
      expect(game.lives, 0);
      expect(game.isGameOver.value, isTrue);
    });
  });

  group('Fishing Pond', () {
    void run(FishingPond p, double seconds, [List<FishEvent>? into]) {
      for (var i = 0; i < (seconds * 60).round(); i++) {
        final e = p.step(1 / 60);
        into?.addAll(e);
      }
    }

    FishingPond castAndWaitForBite(int seed, {double hold = 0.6}) {
      final p = FishingPond(rng: Random(seed));
      p.press();
      run(p, hold);
      p.release();
      for (var i = 0; i < 2000 && p.phase != FishPhase.bite; i++) {
        p.step(1 / 60);
      }
      return p;
    }

    test('the cast power swings up and down while held', () {
      final p = FishingPond(rng: Random(1));
      p.press();
      run(p, FishingPond.chargePeriod / 2);
      expect(p.charge, closeTo(1, 0.05));
      run(p, FishingPond.chargePeriod / 2);
      expect(p.charge, closeTo(0, 0.05));
      final e = p.release();
      expect(e.single, isA<CastOut>());
      expect(p.phase, FishPhase.casting);
    });

    test('long casts find rarer fish', () {
      final p = FishingPond(rng: Random(7));
      int rare(double d) => [for (var i = 0; i < 2000; i++) p.pickSpecies(d)].where((s) => s.index >= Species.kelah.index).length;
      expect(rare(1), greaterThan(rare(0) * 3));
    });

    test('pressing before the bite scares the fish', () {
      final p = FishingPond(rng: Random(1));
      p.press();
      run(p, 0.5);
      p.release();
      run(p, 0.8);
      expect(p.phase, FishPhase.waiting);
      expect(p.press().single, isA<TooEarly>());
      expect(p.phase, FishPhase.waiting);
    });

    test('a bite you miss lets the fish go', () {
      final p = castAndWaitForBite(1);
      expect(p.phase, FishPhase.bite);
      final events = <FishEvent>[];
      run(p, FishingPond.biteWindow + 0.1, events);
      expect(events.whereType<MissedBite>(), isNotEmpty);
      expect(p.phase, FishPhase.waiting);
    });

    test('steady reeling lands every kind of fish', () {
      for (final species in Species.values) {
        for (var seed = 0; seed < 3; seed++) {
          final p = castAndWaitForBite(seed);
          p.press();
          p.fish = species;
          final events = <FishEvent>[];
          for (var i = 0; i < 60 * 40 && p.phase == FishPhase.reeling; i++) {
            // Hold when the line is slack-ish, let go when it's tight.
            if (p.tension < 0.5 && !p.holding) p.press();
            if (p.tension > 0.62 && p.holding) p.release();
            events.addAll(p.step(1 / 60));
          }
          expect(events.whereType<Landed>().length, 1, reason: '${species.label} seed $seed: $events');
        }
      }
    });

    test('holding on too long snaps the line', () {
      final p = castAndWaitForBite(2);
      p.press();
      final events = <FishEvent>[];
      run(p, 5, events);
      expect(events.whereType<Snapped>(), isNotEmpty);
    });

    test('a slack line lets the fish get away', () {
      final p = castAndWaitForBite(2);
      p.press();
      p.release();
      final events = <FishEvent>[];
      run(p, 4, events);
      expect(events.whereType<GotAway>(), isNotEmpty);
    });

    test('the session ends at sunset, but not while a fish is on', () {
      final p = castAndWaitForBite(3);
      p.press();
      p.timeLeft = 0.01;
      final events = <FishEvent>[];
      run(p, 0.2, events);
      expect(p.sessionOver, isFalse);
      p.release();
      run(p, 4, events);
      expect(events.whereType<TimeUp>(), isNotEmpty);
      expect(p.sessionOver, isTrue);
    });

    testWithGame<FishingPondGame>('a full session ends the game', () => FishingPondGame(rng: Random(1)), (game) async {
      await game.ready();
      game.onPress();
      for (var i = 0; i < 20; i++) {
        game.update(1 / 60);
      }
      game.onRelease();
      for (var i = 0; i < 100 * 30 && !game.isGameOver.value; i++) {
        game.update(1 / 30);
      }
      expect(game.isGameOver.value, isTrue);
    });
  });
}
