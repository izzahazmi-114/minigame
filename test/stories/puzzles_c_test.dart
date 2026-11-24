import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/jigsaw/jigsaw_logic.dart';
import 'package:minigame/stories/puzzles/room_search/room_search_game.dart';
import 'package:minigame/stories/puzzles/sound_search/sound_search_logic.dart';
import 'package:minigame/stories/puzzles/spot_diff/spot_diff_logic.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'fixtures.dart';

void main() {
  group('sound search', () {
    const config = SoundSearchConfig(target: Offset(120, -80), roomArt: 'garden');
    test('loudness rises toward the target', () {
      final s = SoundSearch(config);
      expect(s.loudness(config.target), closeTo(1, 1e-9));
      expect(s.loudness(config.target + const Offset(200, 0)), lessThan(s.loudness(config.target + const Offset(50, 0))));
      expect(s.loudness(config.target + const Offset(1000, 0)), closeTo(0.05, 1e-9));
    });

    test('find works only near the target', () {
      final s = SoundSearch(config);
      expect(s.tryFind(config.target + const Offset(60, 0)), isFalse);
      expect(s.found, isFalse);
      expect(s.tryFind(config.target + const Offset(20, 10)), isTrue);
      expect(s.found, isTrue);
    });
  });

  group('jigsaw', () {
    const config = JigsawConfig(rows: 2, cols: 3, lines: ['Dear Encik Rashid,', 'I never signed these papers.']);

    test('pieces start in the tray, shuffled', () {
      final j = Jigsaw(config);
      expect(j.slotOf, List.filled(6, -1));
      expect(j.solved, isFalse);
      final order = [for (var i = 0; i < 6; i++) j.trayPos(i)];
      expect(order.toSet().length, 6);
    });

    test('near drop snaps home, far drop returns to the tray', () {
      final j = Jigsaw(config);
      expect(j.drop(0, j.slotCenter(0) + const Offset(20, 10)), isTrue);
      expect(j.slotOf[0], 0);
      expect(j.drop(1, j.slotCenter(1) + const Offset(60, 0)), isFalse);
      expect(j.slotOf[1], -1);
      expect(j.drop(2, j.slotCenter(3)), isFalse);
      expect(j.slotOf[2], -1);
    });

    test('solved only when every piece is home', () {
      final j = Jigsaw(config);
      for (var i = 0; i < 5; i++) {
        j.drop(i, j.slotCenter(i));
      }
      expect(j.solved, isFalse);
      j.drop(5, j.slotCenter(5));
      expect(j.solved, isTrue);
    });
  });

  group('spot the difference', () {
    const config = SpotDiffConfig(differences: [Offset(-100, 0), Offset(40, -30), Offset(120, 20)]);
    test('finds count once each; misses do nothing', () {
      final s = SpotDiff(config);
      expect(s.tap(const Offset(0, 80)), TapResult.miss);
      expect(s.tap(const Offset(-95, 5)), TapResult.found);
      expect(s.tap(const Offset(-100, 0)), TapResult.repeat);
      expect(s.found, 1);
      s
        ..tap(const Offset(40, -30))
        ..tap(const Offset(120, 20));
      expect(s.solved, isTrue);
    });
  });

  test('room search solves after all targets', () async {
    final hall = testCase().room('hall');
    final g = RoomSearchGame(hall, {'mat', 'drawer'});
    g.onGameResize(Vector2(420, 760));
    await g.onLoad();
    for (final id in ['mat', 'drawer']) {
      final c = hall.hotspots.firstWhere((h) => h.id == id).area.center;
      g.tapAt(c); // Moves the torch there.
      g.tapAt(c); // Looks.
    }
    expect(g.solved.value, isTrue);
  });

  test('room search ignores spots that are not targets', () async {
    final hall = testCase().room('hall');
    final g = RoomSearchGame(hall, {'mat', 'drawer'});
    g.onGameResize(Vector2(420, 760));
    await g.onLoad();
    final c = hall.hotspots.firstWhere((h) => h.id == 'mirror').area.center;
    g
      ..tapAt(c)
      ..tapAt(c);
    expect(g.found, isEmpty);
    expect(g.message, isNotNull);
  });

  test('every type in this task builds and draws', () async {
    final runner = StoryRunner(testCase(), CaseProgress());
    for (final spec in const [
      PuzzleSpec(id: 's', title: 't', intro: 'i', type: PuzzleType.soundSearch, config: SoundSearchConfig(target: Offset(50, 50), roomArt: 'x'), hints: ['a', 'b', 'c']),
      PuzzleSpec(id: 'j', title: 't', intro: 'i', type: PuzzleType.jigsaw, config: JigsawConfig(rows: 3, cols: 3, lines: ['A burned letter.']), hints: ['a', 'b', 'c']),
      PuzzleSpec(id: 'd', title: 't', intro: 'i', type: PuzzleType.spotDiff, config: SpotDiffConfig(differences: [Offset(0, 0)]), hints: ['a', 'b', 'c']),
      PuzzleSpec(id: 'r', title: 't', intro: 'i', type: PuzzleType.roomSearch, config: RoomSearchConfig(roomId: 'hall', targets: {'mat'}), hints: ['a', 'b', 'c']),
    ]) {
      final g = buildPuzzle(spec, runner);
      g.onGameResize(Vector2(420, 760));
      await g.onLoad();
      g.update(0.1);
      g.tapAt(Offset.zero);
      g.dragStart(Offset.zero);
      g.dragMove(const Offset(30, 30));
      g.dragEnd();
      final rec = PictureRecorder();
      g.render(Canvas(rec));
      rec.endRecording();
    }
  });

  test('document mode: differences sit on the lines that changed', () {
    const c = SpotDiffConfig.lines(
      topLines: ['a', 'b', 'c', 'd'],
      bottomLines: ['a', 'B', 'c', 'D'],
    );
    expect(c.differences.length, 2);
    expect(c.differences, [SpotDiffConfig.lineOffset(1), SpotDiffConfig.lineOffset(3)]);
    final s = SpotDiff(c);
    expect(s.tap(SpotDiffConfig.lineOffset(0)), TapResult.miss);
    expect(s.tap(SpotDiffConfig.lineOffset(1).translate(150, 0)), TapResult.miss);
    expect(s.tap(SpotDiffConfig.lineOffset(1)), TapResult.found);
  });
}
