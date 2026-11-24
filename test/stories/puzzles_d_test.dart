import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/fingerprint/fingerprint_logic.dart';
import 'package:minigame/stories/puzzles/phone_unlock/phone_unlock_logic.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'fixtures.dart';

const PhoneUnlockConfig lockConfig = PhoneUnlockConfig(pattern: [0, 1, 2, 4, 6], smudge: [1, 2, 4, 6], tip: 'Starts top left.');

const FingerprintConfig prints = FingerprintConfig(
  unknown: PrintFeatures(PrintType.whorl, scar: true, ridges: 12),
  candidates: [
    PrintCandidate('a', 'Ann', PrintFeatures(PrintType.whorl, scar: false, ridges: 12)),
    PrintCandidate('b', 'Ben', PrintFeatures(PrintType.whorl, scar: true, ridges: 12)),
    PrintCandidate('c', 'Cat', PrintFeatures(PrintType.loop, scar: true, ridges: 12)),
    PrintCandidate('d', 'Dan', PrintFeatures(PrintType.whorl, scar: true, ridges: 9)),
  ],
  answer: 'b',
);

/// How many candidates match every visible feature of the unknown print.
int matchingCandidates(FingerprintConfig c) => c.candidates.where((x) => x.f == c.unknown).length;

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

void main() {
  group('pattern lock', () {
    test('rejects reused dots and wrong order', () {
      final l = PatternLock(lockConfig);
      expect(l.add(0), isTrue);
      expect(l.add(0), isFalse);
      for (final d in [2, 1, 4, 6]) {
        l.add(d);
      }
      expect(l.submit(), isFalse);
      expect(l.path, isEmpty);
    });

    test('opens on the exact pattern', () {
      final l = PatternLock(lockConfig);
      for (final d in lockConfig.pattern) {
        l.add(d);
      }
      expect(l.submit(), isTrue);
      expect(l.open, isTrue);
    });

    test('dots are numbered row by row', () {
      expect(PatternLock.dotCenter(0), isNot(PatternLock.dotCenter(1)));
      expect(PatternLock.dotCenter(0).dy, PatternLock.dotCenter(2).dy);
      expect(PatternLock.dotCenter(3).dx, PatternLock.dotCenter(0).dx);
      expect(PatternLock.dotAt(PatternLock.dotCenter(7)), 7);
      expect(PatternLock.dotAt(const Offset(500, 500)), isNull);
    });
  });

  group('fingerprints', () {
    test('exactly one candidate matches the unknown print', () {
      expect(matchingCandidates(prints), 1);
    });

    test('pick right and wrong', () {
      final m = FingerprintMatch(prints);
      expect(m.pick('a'), isFalse);
      expect(m.solved, isFalse);
      expect(m.pick('b'), isTrue);
      expect(m.solved, isTrue);
    });
  });

  final runner = StoryRunner(testCase(), CaseProgress());
  for (final spec in const [
    PuzzleSpec(id: 'u', title: 't', intro: 'i', type: PuzzleType.phoneUnlock, config: lockConfig, hints: ['a', 'b', 'c']),
    PuzzleSpec(id: 'f', title: 't', intro: 'i', type: PuzzleType.fingerprint, config: prints, hints: ['a', 'b', 'c']),
  ]) {
    GameTester<StoryPuzzleGame>(() => buildPuzzle(spec, runner), gameSize: Vector2(420, 600)).testGameWidget('${spec.type.name} draws and plays', verify: (game, _) async {
      game.update(0.2);
      draw(game);
      game.tapAt(Offset.zero);
      game.dragStart(const Offset(-70, -40));
      game.dragMove(const Offset(0, -40));
      game.dragEnd();
      game.update(0.5);
      draw(game);
    });
  }

  testWithGame<StoryPuzzleGame>('dragging the right pattern unlocks', () => buildPuzzle(const PuzzleSpec(id: 'u', title: 't', intro: 'i', type: PuzzleType.phoneUnlock, config: lockConfig, hints: ['a', 'b', 'c']), runner), (game) async {
    game.dragStart(PatternLock.dotCenter(0));
    for (final d in lockConfig.pattern.skip(1)) {
      game.dragMove(PatternLock.dotCenter(d));
    }
    game.dragEnd();
    expect(game.solved.value, isTrue);
  });

  testWithGame<StoryPuzzleGame>('tapping the matching print solves', () => buildPuzzle(const PuzzleSpec(id: 'f', title: 't', intro: 'i', type: PuzzleType.fingerprint, config: prints, hints: ['a', 'b', 'c']), runner), (game) async {
    final g = game as dynamic;
    game.tapAt((g.candidateRect(0) as Rect).center);
    expect(game.solved.value, isFalse);
    game.tapAt((g.candidateRect(1) as Rect).center);
    expect(game.solved.value, isTrue);
  });

  test('a none option is the answer when no candidate matches', () {
    const c = FingerprintConfig(
      unknown: PrintFeatures(PrintType.whorl, scar: true, ridges: 12),
      candidates: [PrintCandidate('x', 'X', PrintFeatures(PrintType.loop, scar: false, ridges: 14))],
      answer: FingerprintConfig.none,
      noneLabel: 'None of these',
    );
    expect(matchingCandidates(c), 0);
    final m = FingerprintMatch(c);
    expect(m.pick('x'), isFalse);
    expect(m.pick(FingerprintConfig.none), isTrue);
  });

  testWithGame<StoryPuzzleGame>('the none button solves a no-match print', () => buildPuzzle(const PuzzleSpec(id: 'n', title: 't', intro: 'i', type: PuzzleType.fingerprint, config: FingerprintConfig(unknown: PrintFeatures(PrintType.whorl, scar: true, ridges: 12), candidates: [PrintCandidate('x', 'X', PrintFeatures(PrintType.loop, scar: false, ridges: 14))], answer: FingerprintConfig.none, noneLabel: 'None of these'), hints: ['a', 'b', 'c']), runner), (game) async {
    final g = game as dynamic;
    game.tapAt((g.noneButton as Rect).center);
    expect(game.solved.value, isTrue);
  });
}
