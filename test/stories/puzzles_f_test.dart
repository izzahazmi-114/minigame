import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/puzzles/puzzle_paint.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';
import 'package:minigame/stories/puzzles/timetable/timetable_game.dart';
import 'package:minigame/stories/puzzles/timetable/timetable_logic.dart';

import 'real_fonts.dart';

const TimetableConfig timetable = TimetableConfig(
  rows: [
    TimetableRow(id: 'r_stop', label: 'Rawang Junction stop', time: '10:40–10:45 pm'),
    TimetableRow(id: 'r_dep', label: 'Departs Rawang', time: '10:45 pm'),
    TimetableRow(id: 'r_tjm', label: 'Tanjung Malim', time: '11:30 pm'),
  ],
  entries: [
    TimetableEntry(id: 'e1112', text: '11:12 pm, seat B14, punched', isFalse: true),
    TimetableEntry(id: 'e1118', text: '11:18 pm, cabin A5, punched', isFalse: true),
    TimetableEntry(id: 'e1125', text: '11:25 pm, seat B09, punched', isFalse: true),
    TimetableEntry(id: 'e1040', text: '10:41 pm, seat C02, punched'),
    TimetableEntry(id: 'e1050', text: '10:50 pm, seat C07, punched'),
  ],
  proofs: [
    TimetableProof(id: 'stub_b14_rwg', label: 'Stub B14: Rawang'),
    TimetableProof(id: 'stub_a5_tjm', label: 'Stub A5: Tanjung Malim'),
    TimetableProof(id: 'ticket_b09_unpunched', label: 'Ticket B09, unpunched'),
  ],
  accepted: {
    'e1112': {'stub_b14_rwg'},
    'e1118': {'stub_a5_tjm', 'r_tjm'},
    'e1125': {'ticket_b09_unpunched'},
  },
);

void main() {
  setUpAll(loadRealFonts);

  test('pairs each false entry with its proof', () {
    final p = TimetablePuzzle(timetable);
    expect(p.pair('e1112', 'stub_b14_rwg'), PairResult.paired);
    expect(p.pair('e1118', 'stub_a5_tjm'), PairResult.paired);
    expect(p.solved, isFalse);
    expect(p.pair('e1125', 'ticket_b09_unpunched'), PairResult.paired);
    expect(p.solved, isTrue);
  });

  test('true entries and repeats are refused', () {
    final p = TimetablePuzzle(timetable);
    expect(p.pair('e1040', 'r_stop'), PairResult.fitsTimetable);
    expect(p.paired.length, 0);
    expect(p.pair('e1112', 'stub_b14_rwg'), PairResult.paired);
    expect(p.pair('e1112', 'stub_b14_rwg'), PairResult.alreadyPaired);
    expect(p.paired.length, 1);
  });

  test('wrong proof is refused', () {
    final p = TimetablePuzzle(timetable);
    expect(p.pair('e1218', 'stub_b14_rwg'), PairResult.wrongProof);
    expect(p.pair('e1112', 'stub_a5_tjm'), PairResult.wrongProof);
    expect(p.paired, isEmpty);
  });

  test('timetableProblems flags bad configs', () {
    expect(timetableProblems(timetable), isEmpty);
    const noProof = TimetableConfig(rows: [], entries: [TimetableEntry(id: 'a', text: 'x', isFalse: true)], proofs: [], accepted: {});
    expect(timetableProblems(noProof), isNotEmpty);
    const unknown = TimetableConfig(rows: [], entries: [TimetableEntry(id: 'a', text: 'x', isFalse: true)], proofs: [], accepted: {'a': {'nope'}});
    expect(timetableProblems(unknown), isNotEmpty);
    const notFalse = TimetableConfig(
      rows: [],
      entries: [TimetableEntry(id: 'a', text: 'x')],
      proofs: [TimetableProof(id: 'p', label: 'P')],
      accepted: {'a': {'p'}},
    );
    expect(timetableProblems(notFalse), isNotEmpty);
  });

  GameTester<StoryPuzzleGame>(() => TimetableGame(timetable), gameSize: Vector2(420, 600)).testGameWidget('timetable game draws', verify: (game, tester) async {
    drawTextOverflows = 0;
    game.update(0.6);
    game.render(Canvas(PictureRecorder()));
    expect(drawTextOverflows, 0);
  });
}
