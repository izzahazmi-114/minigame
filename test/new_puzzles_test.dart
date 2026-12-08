import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/draw_bridge/bridge_levels.dart';
import 'package:minigame/games/draw_bridge/bridge_logic.dart';
import 'package:minigame/games/matchstick/match_logic.dart';
import 'package:minigame/games/matchstick/matchstick_game.dart';
import 'package:minigame/games/maze_runner/maze_logic.dart';
import 'package:minigame/games/maze_runner/maze_runner_game.dart';

void drive(BridgePuzzle p) {
  for (var i = 0; i < 60; i++) {
    p.step(1 / 60);
  }
  p.go();
  for (var i = 0; i < 60 * 16 && p.state == BridgeState.driving; i++) {
    p.step(1 / 60);
  }
}

void main() {
  group('Matchstick', () {
    test('digits and signs read correctly', () {
      expect(MatchEquation.parse('6+4=4').text, '6+4=4');
      expect(MatchEquation.parse('8-3=5').isTrue, isTrue);
      expect(MatchEquation.parse('6+4=4').isTrue, isFalse);
      expect(MatchEquation.parse('8').totalSticks, 7);
      expect(MatchEquation.parse('1+1=2').totalSticks, 2 + 2 + 2 + 5);
    });

    for (final pz in matchPuzzles) {
      test('${pz.start} is false and can be fixed in exactly ${pz.moves}', () {
        final e = MatchEquation.parse(pz.start);
        expect(e.valid, isTrue);
        expect(e.isTrue, isFalse);
        expect(e.solutions(pz.moves), isNotEmpty);
        if (pz.moves == 2) expect(e.solutions(1), isEmpty, reason: 'should need two moves');
        final path = solutionPath(e, pz.moves)!;
        final f = e.copy();
        for (final (from, to) in path) {
          f
            ..remove(from)
            ..add(to);
        }
        expect(f.isTrue, isTrue);
        // Moving keeps the number of matches.
        expect(f.totalSticks, e.totalSticks);
      });
    }

    testWithGame<MatchstickGame>('tap a match, tap a gap: solving moves on', MatchstickGame.new, (game) async {
      final path = solutionPath(MatchEquation.parse(game.puzzle.start), game.puzzle.moves)!;
      for (final (from, to) in path) {
        game.tapPlace(from);
        expect(game.held, from);
        game.tapPlace(to);
      }
      expect(game.solved, isTrue);
      expect(game.score.value, greaterThan(0));
      for (var i = 0; i < 120; i++) {
        game.update(1 / 60);
      }
      expect(game.level, 1);
    });

    testWithGame<MatchstickGame>('every stick spot can be tapped', MatchstickGame.new, (game) async {
      for (final pos in [...game.eq.sticks, ...game.eq.gaps]) {
        final (a, b) = game.stickEnds(pos);
        expect(game.placeAt(a + (b - a) * 0.25), pos);
      }
    });
  });

  group('Maze Runner', () {
    test('every cell is reachable and the maze has no loops', () {
      for (var seed = 0; seed < 10; seed++) {
        final m = Maze(9, 13, rng: Random(seed));
        var openings = 0;
        for (var i = 0; i < m.open.length; i++) {
          final o = m.open[i];
          openings += (o & 1) + (o >> 1 & 1) + (o >> 2 & 1) + (o >> 3 & 1);
        }
        // A tree: cells − 1 passages, each counted from both sides.
        expect(openings, 2 * (9 * 13 - 1));
        for (var y = 0; y < 13; y++) {
          for (var x = 0; x < 9; x++) {
            expect(m.distance(0, 0, x, y), greaterThanOrEqualTo(0));
          }
        }
      }
    });

    test('running stops at junctions and turns', () {
      final m = Maze(8, 8, rng: Random(1));
      for (final d in [north, east, south, west]) {
        if (!m.canGo(0, 0, d)) continue;
        final path = m.run(0, 0, d);
        expect(path, isNotEmpty);
        for (final (x, y) in path.take(path.length - 1)) {
          expect(m.open[m.idx(x, y)], d | opposite[d]!);
        }
      }
    });

    testWithGame<MazeRunnerGame>('following the route reaches the exit and scores', () => MazeRunnerGame(rng: Random(2)), (game) async {
      // Walk the shortest route one step at a time.
      final m = game.maze;
      for (var guard = 0; guard < 400 && game.mazesDone == 0; guard++) {
        final (x, y) = game.cell;
        final here = m.distance(x, y, m.width - 1, m.height - 1);
        for (final d in [north, east, south, west]) {
          if (!m.canGo(x, y, d)) continue;
          final (dx, dy) = stepOf[d]!;
          if (m.distance(x + dx, y + dy, m.width - 1, m.height - 1) == here - 1) {
            game.go(d);
            break;
          }
        }
        for (var i = 0; i < 30 && game.cell == (x, y); i++) {
          game.update(1 / 60);
        }
        // Finish any slide before choosing again.
        for (var i = 0; i < 60; i++) {
          game.update(1 / 60);
        }
      }
      expect(game.mazesDone, 1);
      expect(game.score.value, greaterThan(0));
    });

    testWithGame<MazeRunnerGame>('a long straight swipe runs once, not on past the junction', () => MazeRunnerGame(rng: Random(2)), (game) async {
      // Find a run that stops at a junction where the same way still goes on.
      final m = game.maze;
      (int, int)? from, end;
      int? dir;
      for (var y = 0; y < m.height && dir == null; y++) {
        for (var x = 0; x < m.width && dir == null; x++) {
          for (final d in [east, south]) {
            final r = m.run(x, y, d, stops: {game.exit, ...game.coins});
            if (r.isEmpty || r.last == game.exit || game.coins.contains(r.last)) continue;
            if (m.run(r.last.$1, r.last.$2, d).isEmpty) continue;
            (from, end, dir) = ((x, y), r.last, d);
            break;
          }
        }
      }
      expect(dir, isNotNull);
      game.cell = from!;
      game.drawn = Offset(from.$1.toDouble(), from.$2.toDouble());
      final at = game.camera.localToGlobal(Vector2.zero()).toOffset();
      final step = dir == east ? Vector2(30, 0) : Vector2(0, 30);
      final bit = game.camera.localToGlobal(step).toOffset() - at;
      game.onDragStart(DragStartEvent(1, game, DragStartDetails(globalPosition: at, localPosition: at)));
      // A phone reports a swipe as many small movements.
      for (var i = 0; i < 6; i++) {
        game.onDragUpdate(DragUpdateEvent(1, game, DragUpdateDetails(globalPosition: at, delta: bit)));
      }
      game.onDragEnd(DragEndEvent(1, DragEndDetails()));
      for (var i = 0; i < 240; i++) {
        game.update(1 / 60);
      }
      expect(game.cell, end);
    });

    testWithGame<MazeRunnerGame>('running out of time ends the game', () => MazeRunnerGame(rng: Random(3)), (game) async {
      for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) {
        game.update(1 / 60);
      }
      expect(game.isGameOver.value, isTrue);
    });
  });

  group('Draw the Bridge', () {
    for (var i = 0; i < bridgeLevels.length; i++) {
      final level = bridgeLevels[i];
      test('${i + 1}. ${level.name}: the known answer gets the car to the flag', () {
        final p = BridgePuzzle(level);
        for (final s in level.solution) {
          for (final pt in s) {
            expect(p.canInkAt(pt), isTrue, reason: 'ink point $pt');
          }
          p.addStroke(s);
        }
        expect(p.inkUsed, lessThanOrEqualTo(level.inkLimit));
        drive(p);
        expect(p.state, BridgeState.won, reason: '${p.crashReason} at ${p.car.position}');
        p.dispose();
      });

      test('${i + 1}. ${level.name}: no bridge means no win', () {
        final p = BridgePuzzle(level);
        drive(p);
        expect(p.state, BridgeState.crashed);
        p.dispose();
      });
    }

    test('ink can’t go through the ground, the car or a no-ink zone', () {
      final p = BridgePuzzle(bridgeLevels[6]);
      expect(p.canInkAt(bridgeLevels[6].start), isFalse);
      expect(p.canInkAt(bv(0, 1.5)), isFalse); // In the cloud.
      expect(p.beginStroke(bv(-1.4, 1.0)), isTrue);
      p.extendStroke(bv(-1.4, 3.0)); // Straight through the cliff edge? No: this is past it, fine.
      p.extendStroke(bv(-3.0, 3.0)); // Under the cliff top: crosses nothing.
      p.extendStroke(bv(-3.0, 1.0)); // Up through the cliff top: refused.
      expect(p.drawing.last, bv(-3.0, 3.0));
      p.dispose();
    });
  });
}
