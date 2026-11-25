import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/puzzles/hide/hide_game.dart';
import 'package:minigame/stories/puzzles/hide/hide_logic.dart';
import 'package:minigame/stories/puzzles/puzzle_paint.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'real_fonts.dart';

/// 'a' is exposed and the patrol stares straight down at it: caught on the first tick.
const _deadly = HideConfig(
  spots: [
    HideSpot(id: 'a', pos: Offset(0, 60), exposed: true),
    HideSpot(id: 'b', pos: Offset(100, 60)),
  ],
  edges: [('a', 'b')],
  patrol: [PatrolStep(to: Offset(0, 1), walk: 1, pause: 100, lookDeg: 90)],
  start: 'a',
  exit: 'b',
);

/// The patrol is far away and never reaches the player.
const _safe = HideConfig(
  spots: [
    HideSpot(id: 'a', pos: Offset(0, 60)),
    HideSpot(id: 'b', pos: Offset(100, 60)),
    HideSpot(id: 'c', pos: Offset(200, 60)),
  ],
  edges: [('a', 'b'), ('b', 'c')],
  patrol: [],
  patrolStart: Offset(0, -500),
  start: 'a',
  exit: 'c',
);

void main() {
  setUpAll(loadRealFonts);

  GameTester<StoryPuzzleGame>(() => HideGame(_safe, shocksOn: true), gameSize: Vector2(420, 600)).testGameWidget('hide game draws', verify: (game, tester) async {
    drawTextOverflows = 0;
    game.update(0.6);
    game.render(Canvas(PictureRecorder()));
    expect(drawTextOverflows, 0);
  });

  GameTester<StoryPuzzleGame>(() => HideGame(_deadly, shocksOn: true), gameSize: Vector2(420, 600)).testGameWidget('hide game draws the caught flash', verify: (game, tester) async {
    game.update(0.1);
    expect((game as HideGame).flashAlpha, greaterThan(0));
    game.render(Canvas(PictureRecorder()));
  });

  test('caught with shocks off is quiet', () {
    final g = HideGame(_deadly, shocksOn: false);
    expect(g.banner, isNull);
    g.update(0.1);
    expect(g.logic.state, HideState.caught);
    expect(g.banner, 'He found you.');
    expect(g.flashAlpha, 0);
  });

  test('caught with shocks on flashes and fades over 0.5s', () {
    final g = HideGame(_deadly, shocksOn: true);
    g.update(0.1);
    expect(g.flashAlpha, greaterThan(0.7));
    expect(g.banner, isNull);
    g.update(0.5);
    expect(g.flashAlpha, 0);
  });

  test('caught resets after 1.2s', () {
    final g = HideGame(_deadly, shocksOn: false);
    g.update(0.1);
    g.update(1.3);
    expect(g.logic.state, HideState.playing);
    expect(g.logic.spotId, _deadly.start);
    expect(g.logic.time, lessThan(0.1));
    expect(g.banner, isNull);
    expect(g.solved.value, isFalse);
  });

  test('reopening hide starts fresh', () {
    final a = HideGame(_safe, shocksOn: true);
    a.tapAt(const Offset(100, 60));
    a.update(0.3);
    expect(a.logic.moving, isTrue);
    final b = HideGame(_safe, shocksOn: true);
    expect(b.logic.spotId, _safe.start);
    expect(b.logic.time, 0);
    expect(b.logic.moving, isFalse);
  });

  test('a long frame gap cannot skip past the cone', () {
    final g = HideGame(_deadly, shocksOn: false);
    g.update(5);
    expect(g.logic.state, HideState.caught);
  });

  test('taps only move to neighbours within 30px', () {
    final g = HideGame(_safe, shocksOn: false);
    g.tapAt(const Offset(200, 60)); // c is not linked to a
    expect(g.logic.moving, isFalse);
    g.tapAt(const Offset(100, 100)); // 40px from b
    expect(g.logic.moving, isFalse);
    g.tapAt(const Offset(110, 70));
    expect(g.logic.moving, isTrue);
  });

  test('escape solves', () {
    final g = HideGame(_safe, shocksOn: true);
    g.tapAt(const Offset(100, 60));
    g.update(1);
    g.tapAt(const Offset(200, 60));
    g.update(1);
    expect(g.logic.state, HideState.escaped);
    expect(g.solved.value, isTrue);
  });

  test('buildPuzzle-style spec carries the config', () {
    const spec = PuzzleSpec(id: 'h', title: 't', intro: 'i', type: PuzzleType.hide, config: _safe, hints: ['1', '2', '3']);
    expect(spec.config, isA<HideConfig>());
  });
}
