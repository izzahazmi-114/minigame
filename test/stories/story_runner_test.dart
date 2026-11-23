import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';

import 'fixtures.dart';

StoryRunner runner([CaseProgress? p, Future<void> Function(CaseProgress)? onSave]) => StoryRunner(testCase(), p ?? CaseProgress(), onSave: onSave);

/// Plays chapter 1 to its end.
void finishChapter1(StoryRunner r) {
  r.advance(); // Dialogue.
  r.inspect('mat');
  r.inspect('drawer');
  r.enterRoom('kitchen');
  r.inspect('block');
  r.solvePuzzle('p_match');
}

void main() {
  test('walks dialogue to explore to puzzle to next chapter', () {
    final r = runner();
    expect(r.step, isA<DialogueStep>());
    r.advance();
    expect(r.step, isA<ExploreStep>());
    expect(r.openRooms, ['hall', 'kitchen']);
    expect(r.currentRoom, 'hall');
    finishChapter1(StoryRunner(r.story, CaseProgress()));
    final r2 = runner();
    finishChapter1(r2);
    expect(r2.progress.chapter, 1);
    expect(r2.step, isA<PuzzleStep>());
    r2.solvePuzzle('p_final');
    expect(r2.step, isA<ScareStep>());
    r2
      ..markScareSeen('s_end')
      ..advance();
    expect(r2.step, isA<AccuseStep>());
  });

  test('explore ends when goals are met', () {
    final r = runner()..advance();
    r.inspect('mat');
    r.inspect('drawer');
    expect(r.step, isA<ExploreStep>()); // The puzzle goal is still open.
    r.solvePuzzle('p_match');
    expect(r.step, isA<PuzzleStep>());
  });

  test('locked hotspot needs its requirement', () {
    final r = runner()..advance();
    final locked = r.inspect('drawer');
    expect(locked.locked, isTrue);
    expect(locked.text, 'Locked.');
    expect(locked.found, isNull);
    r.inspect('mat');
    final open = r.inspect('drawer');
    expect(open.locked, isFalse);
    expect(open.found?.id, 'e_note');
  });

  test('re-inspect is idempotent', () {
    final r = runner()..advance();
    final first = r.inspect('mat');
    final again = r.inspect('mat');
    expect(first.found?.id, 'e_key');
    expect(again.found, isNull);
    expect(again.text, first.text);
    expect(r.progress.evidence.where((e) => e == 'e_key').length, 1);
    expect(r.inspect('mirror').scare?.id, 's_mirror');
    expect(r.inspect('mirror').scare, isNull);
  });

  test('a hotspot puzzle opens until solved', () {
    final r = runner()..advance();
    r.enterRoom('kitchen');
    expect(r.inspect('block').openPuzzle, 'p_match');
    expect(r.step, isA<ExploreStep>());
    r.solvePuzzle('p_match');
    expect(r.inspect('block').openPuzzle, isNull);
  });

  test('solving twice awards once', () {
    final r = runner();
    finishChapter1(r);
    expect(r.step, isA<PuzzleStep>());
    r.solvePuzzle('p_final');
    final at = (r.progress.chapter, r.progress.step);
    r.solvePuzzle('p_final');
    expect((r.progress.chapter, r.progress.step), at);
    expect(r.progress.evidence.where((e) => e == 'l_ali').length, 1);
  });

  test('can only enter open rooms', () {
    final r = runner();
    r.enterRoom('kitchen'); // Still in the dialogue: no rooms open.
    expect(r.currentRoom, isNot('kitchen'));
    r.advance();
    r.enterRoom('attic');
    expect(r.currentRoom, 'hall');
  });

  test('hints come in order and cap at 3', () {
    final r = runner();
    final hints = testCase().puzzles['p_match']!.hints;
    expect([for (var i = 0; i < 4; i++) r.useHint('p_match')], [hints[0], hints[1], hints[2], hints[2]]);
    expect(r.progress.hintsUsed['p_match'], 3);
  });

  test('resume restores step and does not replay scares', () {
    final r = runner()..advance();
    r.inspect('mat');
    r.inspect('mirror');
    r.enterRoom('kitchen');
    final saved = CaseProgress.fromJson(r.progress.toJson())!;
    final back = runner(saved);
    expect(back.step, isA<ExploreStep>());
    expect(back.currentRoom, 'kitchen');
    expect(back.progress.evidence, {'e_key'});
    expect(back.shouldPlayScare('s_mirror'), isFalse);
    expect(back.inspect('mirror').scare, isNull);
  });

  test('jump scares off means scares never play loud', () {
    final r = runner(CaseProgress()..jumpScares = false);
    expect(r.shouldPlayScare('s_end'), isFalse);
    expect(runner().shouldPlayScare('s_end'), isTrue);
  });

  test('onSave called on every change', () async {
    var saves = 0;
    final r = runner(null, (_) async => saves++);
    r.advance();
    r.inspect('mat');
    r.useHint('p_match');
    expect(saves, 3);
  });

  test('accusations', () {
    final r = runner();
    final good = {AccuseSlot.motive: 'e_note', AccuseSlot.means: 'e_knife', AccuseSlot.opportunity: 'e_key', AccuseSlot.ghost: 'l_ali'};
    expect(r.accuse('ali', good), AccuseOutcome.wrongSuspect);
    expect(r.accuse('mei', {...good, AccuseSlot.means: 'e_key'}), AccuseOutcome.weakEvidence);
    expect(r.progress.wrongAccusations, 2);
    expect(r.accuse('mei', good), AccuseOutcome.solved);
    expect(r.progress.finished, isTrue);
    expect(r.finished, isTrue);
  });

  test('restart clears progress but keeps the jump-scare setting', () {
    final r = runner(CaseProgress()..jumpScares = false);
    finishChapter1(r);
    r.useHint('p_final');
    r.restart();
    expect(r.progress.chapter, 0);
    expect(r.progress.step, 0);
    expect(r.progress.evidence, isEmpty);
    expect(r.progress.solved, isEmpty);
    expect(r.progress.inspected, isEmpty);
    expect(r.progress.hintsUsed, isEmpty);
    expect(r.progress.jumpScares, isFalse);
    expect(r.step, isA<DialogueStep>());
  });

  test('rating thresholds', () {
    expect(detectiveRating(CaseProgress()), 'Sharp-eyed Detective');
    expect(detectiveRating(CaseProgress()..hintsUsed['a'] = 3..wrongAccusations = 1), 'Steady Investigator');
    expect(detectiveRating(CaseProgress()..wrongAccusations = 2), 'Lucky Guess');
    expect(detectiveRating(CaseProgress()..hintsUsed.addAll({'a': 3, 'b': 3, 'c': 3})), 'Lucky Guess');
  });
}
