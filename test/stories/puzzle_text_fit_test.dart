import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/log_reader/log_reader_game.dart';
import 'package:minigame/stories/puzzles/puzzle_paint.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';
import 'package:minigame/stories/story_registry.dart';

import 'real_fonts.dart';

double _draw(String text, ui.Rect box) {
  final rec = ui.PictureRecorder();
  final h = drawTextIn(ui.Canvas(rec), text, box);
  rec.endRecording().dispose();
  return h;
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() => drawTextOverflows = 0);

  test('drawTextIn shrinks to fit', () {
    // Too tall at 15 px, fits at 11 px.
    final h = _draw('word ' * 13, const ui.Rect.fromLTWH(0, 0, 200, 40));
    expect(h, lessThanOrEqualTo(40));
    expect(drawTextOverflows, 0);
    // 200 characters never fit, but still stay inside the box.
    expect(_draw('word ' * 40, const ui.Rect.fromLTWH(0, 0, 200, 40)), lessThanOrEqualTo(40));
  });

  test('drawTextIn ellipsizes at the floor', () {
    final h = _draw('word ' * 400, const ui.Rect.fromLTWH(0, 0, 200, 40));
    expect(h, lessThanOrEqualTo(40));
    expect(drawTextOverflows, 1);
  });

  test('an infinite-height box only wraps', () {
    final h = _draw('word ' * 400, const ui.Rect.fromLTWH(0, 0, 200, double.infinity));
    expect(h, greaterThan(40));
    expect(drawTextOverflows, 0);
  });

  for (final build in allCases) {
    final c = build();
    final runner = StoryRunner(c, CaseProgress()..evidence.addAll(c.evidence.map((e) => e.id)));
    for (final spec in c.puzzles.values) {
      GameTester<StoryPuzzleGame>(() => buildPuzzle(spec, runner), gameSize: Vector2(420, 600))
          .testGameWidget('${c.id}: puzzle ${spec.id} text fits', verify: (game, tester) async {
        drawTextOverflows = 0;
        game.update(0.6);
        game.render(ui.Canvas(ui.PictureRecorder()));
        expect(drawTextOverflows, 0, reason: '${c.id}/${spec.id}');
      });
    }
  }

  GameTester<StoryPuzzleGame>(() {
    final c = allCases.map((b) => b()).firstWhere((c) => c.id == 'penthouse');
    return buildPuzzle(c.puzzles['p7_logs']!, StoryRunner(c, CaseProgress()));
  }, gameSize: Vector2(420, 600))
      .testGameWidget('log rows grow to fit', verify: (game, tester) async {
    final g = game as LogReaderGame;
    var longest = 0;
    for (var i = 0; i < g.config.entries.length; i++) {
      if (g.config.entries[i].text.length > g.config.entries[longest].text.length) longest = i;
    }
    final text = g.config.entries[longest].text;
    expect(g.rowRect(longest).height, greaterThanOrEqualTo(measureTextHeight(text, LogReaderGame.rowTextWidth, size: 13) + 8));
    expect(g.rowHeights.any((h) => h > LogReaderGame.minRowH), isTrue);
  });

  GameTester<StoryPuzzleGame>(() {
    final c = allCases.map((b) => b()).firstWhere((c) => c.id == 'penthouse');
    return buildPuzzle(c.puzzles['p7_logs']!, StoryRunner(c, CaseProgress()));
  }, gameSize: Vector2(420, 600))
      .testGameWidget('checks-out note never overlaps the entry text', verify: (game, tester) async {
    final g = game as LogReaderGame;
    var longest = 0;
    for (var i = 0; i < g.config.entries.length; i++) {
      if (g.config.entries[i].text.length > g.config.entries[longest].text.length) longest = i;
    }
    // Wrongly flag the longest entry that is not suspicious.
    var wrong = -1;
    for (var i = 0; i < g.config.entries.length; i++) {
      if (g.config.entries[i].suspicious) continue;
      if (wrong < 0 || g.config.entries[i].text.length > g.config.entries[wrong].text.length) wrong = i;
    }
    g.tapAt(g.rowRect(wrong).center);
    expect(g.noteShowing, isTrue);
    for (final i in {longest, wrong}) {
      expect(g.noteRect(i).overlaps(g.textRect(i)), isFalse, reason: 'row $i');
      expect(g.noteRect(i).bottom, lessThanOrEqualTo(g.rowRect(i).bottom), reason: 'row $i');
    }
    g.render(ui.Canvas(ui.PictureRecorder()));
    expect(drawTextOverflows, 0);
    expect(g.textRect(longest).height, greaterThanOrEqualTo(measureTextHeight(g.config.entries[longest].text, LogReaderGame.rowTextWidth, size: 13)));
  });
}
