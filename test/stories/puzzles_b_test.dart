import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/cipher/cipher_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/puzzles/present/present_logic.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'fixtures.dart';

const LogicGridConfig grid = LogicGridConfig(
  people: ['ali', 'mei', 'tan'],
  places: ['garden', 'kitchen', 'attic'],
  clues: ['Mei was not in the garden.', 'Tan was upstairs.', 'Nobody shared a room.'],
  answer: {'ali': 'garden', 'mei': 'kitchen', 'tan': 'attic'},
);

bool fits(Map<String, String> s) => s['mei'] != 'garden' && s['tan'] == 'attic';

const PresentConfig talk = PresentConfig(
  statements: [
    Statement('ali', 'I never left the garden.', contradictedBy: 'e_key'),
    Statement('mei', 'I was cooking all night.'),
    Statement('ali', 'I have never seen that note.', contradictedBy: 'e_note'),
  ],
  needed: 2,
);

void main() {
  group('cipher', () {
    test('round trip keeps punctuation and case', () {
      const plain = 'Someone I trust is selling my land!';
      final secret = Cipher.encode(plain, 3);
      expect(secret, 'Vrphrqh L wuxvw lv vhoolqj pb odqg!');
      final c = Cipher(const CipherConfig(plain: plain, shift: 3, keyClue: ''));
      expect(c.shown, secret);
      expect(c.solved, isFalse);
      c.turn(3);
      expect(c.shown, plain);
      expect(c.solved, isTrue);
      c.turn(26);
      expect(c.solved, isTrue);
      c.turn(-27);
      expect(c.dial, 2);
    });
  });

  group('logic grid', () {
    test('exactly one arrangement fits the clues', () {
      final all = LogicGrid.solutionsFor(grid, fits);
      expect(all, [grid.answer]);
    });

    test('solved only by the answer', () {
      final g = LogicGrid(grid);
      g
        ..mark('ali', 'kitchen', CellMark.yes)
        ..mark('mei', 'garden', CellMark.yes)
        ..mark('tan', 'attic', CellMark.yes);
      expect(g.complete, isTrue);
      expect(g.solved, isFalse);
      g
        ..mark('ali', 'kitchen', CellMark.empty)
        ..mark('mei', 'garden', CellMark.no)
        ..mark('ali', 'garden', CellMark.yes)
        ..mark('mei', 'kitchen', CellMark.yes);
      expect(g.solved, isTrue);
    });

    test('tapping cycles empty, no, yes', () {
      final g = LogicGrid(grid);
      expect(g.cycle('ali', 'attic'), CellMark.no);
      expect(g.cycle('ali', 'attic'), CellMark.yes);
      expect(g.cycle('ali', 'attic'), CellMark.empty);
    });
  });

  group('present', () {
    test('the right evidence catches; wrong and repeats do not', () {
      final p = Presenter(talk);
      expect(p.present(0, 'e_note'), PresentResult.wrong);
      expect(p.present(1, 'e_key'), PresentResult.wrong);
      expect(p.present(0, 'e_key'), PresentResult.caught);
      expect(p.present(0, 'e_key'), PresentResult.already);
      expect(p.solved, isFalse);
      expect(p.present(2, 'e_note'), PresentResult.caught);
      expect(p.caught, 2);
      expect(p.solved, isTrue);
    });
  });

  test('every type in this task builds and draws', () async {
    final runner = StoryRunner(testCase(), CaseProgress()..evidence.addAll({'e_key', 'e_note'}));
    for (final spec in const [
      PuzzleSpec(id: 'c', title: 't', intro: 'i', type: PuzzleType.cipher, config: CipherConfig(plain: 'The cook did it.', shift: 5, keyClue: 'Five.'), hints: ['a', 'b', 'c']),
      PuzzleSpec(id: 'g', title: 't', intro: 'i', type: PuzzleType.logicGrid, config: grid, hints: ['a', 'b', 'c']),
      PuzzleSpec(id: 'p', title: 't', intro: 'i', type: PuzzleType.present, config: talk, hints: ['a', 'b', 'c']),
    ]) {
      final g = buildPuzzle(spec, runner);
      g.onGameResize(Vector2(420, 760));
      await g.onLoad();
      g.update(0.1);
      g.tapAt(Offset.zero);
      final rec = PictureRecorder();
      g.render(Canvas(rec));
      rec.endRecording();
    }
  });
}
