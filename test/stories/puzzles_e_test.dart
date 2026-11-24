import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/evidence_board/evidence_board_logic.dart';
import 'package:minigame/stories/puzzles/log_reader/log_reader_logic.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'fixtures.dart';

const EvidenceBoardConfig board = EvidenceBoardConfig(
  clues: [BoardCard('cuff', 'Cufflink'), BoardCard('glass', 'Lipstick glass'), BoardCard('print', 'Print on phone')],
  targets: [BoardCard('ryan', 'Ryan'), BoardCard('sofia', 'Sofia')],
  links: {'cuff': 'ryan', 'glass': 'sofia', 'print': 'ryan'},
);

const LogReaderConfig logs = LogReaderConfig(entries: [
  LogEntry('23:40:00', 'Lift', 'Lift to floor 30', suspicious: false),
  LogEntry('23:45:10', 'Camera', 'Camera 30-C OFF', suspicious: true),
  LogEntry('23:58:02', 'Smart-home', 'Scene "Blackout" from Priya iPhone', suspicious: true),
  LogEntry('23:59:30', 'Door', 'Front door opened', suspicious: false),
]);

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

void main() {
  group('evidence board', () {
    test('keeps right links, drops wrong ones', () {
      final b = EvidenceBoard(board)
        ..link('cuff', 'sofia')
        ..link('glass', 'sofia')
        ..link('print', 'ryan');
      expect(b.submit(), isFalse);
      expect(b.links, {'glass': 'sofia', 'print': 'ryan'});
      b.link('cuff', 'ryan');
      expect(b.submit(), isTrue);
      expect(b.correct, isTrue);
    });

    test('a target can take several clues, and a clue only one target', () {
      final b = EvidenceBoard(board)
        ..link('cuff', 'ryan')
        ..link('print', 'ryan')
        ..link('cuff', 'sofia');
      expect(b.links, {'cuff': 'sofia', 'print': 'ryan'});
      b.unlink('cuff');
      expect(b.links, {'print': 'ryan'});
    });

    test('not correct until every clue is linked', () {
      final b = EvidenceBoard(board)..link('cuff', 'ryan');
      expect(b.correct, isFalse);
    });
  });

  group('log reader', () {
    test('solved only when all suspicious are flagged, wrong flags are harmless', () {
      final r = LogReader(logs);
      expect(r.flag(0), FlagResult.checksOut);
      expect(r.flag(1), FlagResult.flagged);
      expect(r.flag(1), FlagResult.already);
      expect(r.solved, isFalse);
      expect(r.flag(2), FlagResult.flagged);
      expect(r.flagged, 2);
      expect(r.solved, isTrue);
    });
  });

  final runner = StoryRunner(testCase(), CaseProgress());
  for (final spec in const [
    PuzzleSpec(id: 'b', title: 't', intro: 'i', type: PuzzleType.evidenceBoard, config: board, hints: ['a', 'b', 'c']),
    PuzzleSpec(id: 'l', title: 't', intro: 'i', type: PuzzleType.logReader, config: logs, hints: ['a', 'b', 'c']),
  ]) {
    GameTester<StoryPuzzleGame>(() => buildPuzzle(spec, runner), gameSize: Vector2(420, 600)).testGameWidget('${spec.type.name} draws and plays', verify: (game, _) async {
      game.update(0.2);
      draw(game);
      game.dragStart(const Offset(-100, -200));
      game.dragMove(const Offset(100, -150));
      game.dragEnd();
      game.tapAt(Offset.zero);
      draw(game);
    });
  }

  testWithGame<StoryPuzzleGame>('dragging string from clue to target links them', () => buildPuzzle(const PuzzleSpec(id: 'b', title: 't', intro: 'i', type: PuzzleType.evidenceBoard, config: board, hints: ['a', 'b', 'c']), runner), (game) async {
    final g = game as dynamic;
    for (final (c, t) in [(0, 0), (1, 1), (2, 0)]) {
      game.dragStart((g.clueRect(c) as Rect).center);
      game.dragMove((g.targetRect(t) as Rect).center);
      game.dragEnd();
    }
    game.tapAt((g.checkButton as Rect).center);
    expect(game.solved.value, isTrue);
  });

  testWithGame<StoryPuzzleGame>('tapping log rows flags them', () => buildPuzzle(const PuzzleSpec(id: 'l', title: 't', intro: 'i', type: PuzzleType.logReader, config: logs, hints: ['a', 'b', 'c']), runner), (game) async {
    final g = game as dynamic;
    game.tapAt((g.rowRect(1) as Rect).center);
    expect(game.solved.value, isFalse);
    game.tapAt((g.rowRect(2) as Rect).center);
    expect(game.solved.value, isTrue);
  });
}
