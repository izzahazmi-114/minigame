import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/room_search/room_search_game.dart';
import 'package:minigame/stories/scene/room_game.dart';
import 'package:minigame/stories/ui/accusation_screen.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/dialogue_box.dart';
import 'package:minigame/stories/ui/stories_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  _replayTests();

  test('choose sets the flag and returns reply', () {
    final runner = StoryRunner(testBranchCase(), CaseProgress());
    final step = runner.step as ChoiceStep;
    final reply = runner.choose(1);
    expect(runner.progress.flags, {'went_right'});
    expect(reply, step.options[1].reply);
  });

  test('re-choosing replaces the sibling flag', () {
    final runner = StoryRunner(testBranchCase(), CaseProgress());
    runner.choose(0);
    runner.choose(1);
    expect(runner.progress.flags, contains('went_right'));
    expect(runner.progress.flags, isNot(contains('went_left')));
  });

  test('flags survive save and load', () {
    final p = CaseProgress()..flags.addAll({'a', 'b'});
    expect(CaseProgress.fromJson(p.toJson())!.flags, p.flags);
  });

  test('old save without flags loads', () {
    final json = CaseProgress().toJson()..remove('flags');
    final loaded = CaseProgress.fromJson(json);
    expect(loaded, isNotNull);
    expect(loaded!.flags, isEmpty);
  });

  test('restart clears flags', () {
    final runner = StoryRunner(testBranchCase(), CaseProgress());
    runner.choose(0);
    runner.restart();
    expect(runner.progress.flags, isEmpty);
  });

  testWidgets('decoy and path choices render the same widget', (tester) async {
    final styles = <TextStyle?>[];
    for (final at in [0, 1]) {
      final runner = StoryRunner(testBranchCase(), CaseProgress()..step = at);
      await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
      await tester.pump(const Duration(seconds: 3));
      final options = (runner.step as ChoiceStep).options;
      expect(find.descendant(of: find.byType(DialogueBox), matching: find.text(options[0].text)), findsOneWidget);
      expect(find.descendant(of: find.byType(DialogueBox), matching: find.text(options[1].text)), findsOneWidget);
      expect(find.byKey(const Key('reply_0')), findsOneWidget);
      expect(find.byKey(const Key('reply_1')), findsOneWidget);
      expect(find.byKey(const Key('reply_2')), findsNothing);
      styles.add(tester.widget<Text>(find.descendant(of: find.byKey(const Key('reply_0')), matching: find.byType(Text))).style);
      await tester.pumpWidget(const SizedBox());
    }
    expect(styles[0], isNotNull);
    expect(styles[0], styles[1]);
  });

  testWidgets('tapping a reply plays its lines and then moves on', (tester) async {
    final runner = StoryRunner(testBranchCase(), CaseProgress());
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byKey(const Key('reply_0')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(runner.progress.flags, {'went_left'});
    expect(find.text('Left it is.'), findsOneWidget);
    expect(runner.progress.step, 0);
    await tester.tap(find.byKey(const Key('dialogue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(runner.progress.step, 1);
    expect(find.text('Trust her?'), findsOneWidget);
  });

  test('validateCase flags bad choices', () {
    expect(validateCase(testBranchCase()), isEmpty);
    final one = validateCase(testBranchCase(decoyOptions: const [ChoiceOption('Only', flag: 'x')]));
    expect(one, isNotEmpty);
    final dup = validateCase(testBranchCase(decoyOptions: const [ChoiceOption('A', flag: 'x'), ChoiceOption('B', flag: 'x')]));
    expect(dup, isNotEmpty);
    final badRoom = testBranchCase().copyWith(
      chapters: const [
        Chapter(id: 'z', title: 'Z', recap: '', steps: [
          ChoiceStep([Line('Hi')], backdropRoom: 'nowhere', options: [ChoiceOption('A', flag: 'a'), ChoiceOption('B', flag: 'b')]),
          AccuseStep(),
        ]),
      ],
    );
    expect(validateCase(badRoom), isNotEmpty);
  });

  test('choosing a goes to c2a and skips c2b', () {
    final r = StoryRunner(_pathCase(), CaseProgress());
    r.choose(0);
    r.advance(); // OnlyIf(b) skipped
    expect(r.progress.step, 2);
    r.advance();
    expect(r.chapter.id, 'c2a');
    r.advance();
    r.advance();
    expect(r.chapter.id, 'c3');
  });

  test('onlyIf chapter skipped after reload', () {
    final story = _pathCase();
    final p = CaseProgress()
      ..chapter = 0
      ..step = 2 // the last step of c1
      ..flags.add('b');
    final r = StoryRunner(story, CaseProgress.fromJson(p.toJson())!);
    expect(r.chapter.id, 'c1');
    r.advance();
    expect(r.chapter.id, 'c2b'); // c2a (index 1) was skipped
    expect(r.progress.chapter, 2);
    expect(r.progress.step, 0);
    // A save sitting on the valid c2b loads fine.
    final again = StoryRunner(story, CaseProgress.fromJson((CaseProgress()..chapter = 2..flags.add('b')).toJson())!);
    expect(again.chapter.id, 'c2b');
  });

  test('a chapter whose every step is an unmet OnlyIf is skipped', () {
    const never = Need(flags: {'never'});
    final story = testCase().copyWith(chapters: const [
      Chapter(id: 'x1', title: 'X1', recap: '', steps: [DialogueStep([Line('one')])]),
      Chapter(id: 'x2', title: 'X2', recap: '', steps: [OnlyIf(never, DialogueStep([Line('p')])), OnlyIf(never, DialogueStep([Line('q')]))]),
      Chapter(id: 'x3', title: 'X3', recap: '', steps: [DialogueStep([Line('three')]), AccuseStep()]),
    ]);
    final r = StoryRunner(story, CaseProgress());
    r.advance();
    expect(r.chapter.id, 'x3');
    expect(r.progress.step, 0);
  });

  test('an unmet chapter just before the last chapter is skipped', () {
    final story = testCase().copyWith(chapters: const [
      Chapter(id: 'y1', title: 'Y1', recap: '', steps: [DialogueStep([Line('one')])]),
      Chapter(id: 'y2', title: 'Y2', recap: '', onlyIf: Need(flags: {'never'}), steps: [DialogueStep([Line('skip')])]),
      Chapter(id: 'y3', title: 'Y3', recap: '', steps: [AccuseStep()]),
    ]);
    final r = StoryRunner(story, CaseProgress());
    r.advance();
    expect(r.chapter.id, 'y3');
    expect(r.step, isA<AccuseStep>());
  });

  test('a nested OnlyIf is honoured', () {
    StoryCase nested() => testCase().copyWith(chapters: const [
      Chapter(id: 'n1', title: 'N1', recap: '', steps: [
        DialogueStep([Line('start')]),
        OnlyIf(Need(flags: {'a'}), OnlyIf(Need(flags: {'b'}), DialogueStep([Line('both')]))),
        AccuseStep(),
      ]),
    ]);
    for (final (flags, shown) in [(<String>{}, false), ({'a'}, false), ({'b'}, false), ({'a', 'b'}, true)]) {
      final r = StoryRunner(nested(), CaseProgress()..flags.addAll(flags));
      r.advance();
      expect(r.step is DialogueStep, shown, reason: '$flags');
      if (shown) expect((r.step as DialogueStep).lines.first.text, 'both');
      if (!shown) expect(r.step, isA<AccuseStep>(), reason: '$flags');
    }
  });

  testWidgets('hidden hotspots get no glint and no tap area in RoomGame', (tester) async {
    const area = Rect.fromLTWH(-20, -20, 40, 40);
    final hidden = Hotspot(id: 'secret', area: area, text: 'x', onlyIf: const Need(flags: {'b'}));
    const plain = Hotspot(id: 'plain', area: area, text: 'y');
    Room roomWith(List<Hotspot> hs) => Room(id: 'r', name: 'r', art: 'test_hall', darkness: 0.9, hotspots: hs);
    final progress = CaseProgress();
    bool shown(Hotspot h) => h.onlyIf?.met(progress) ?? true;

    // Taps.
    final seen = <String>[];
    for (final h in [hidden, plain]) {
      final g = RoomGame(roomWith([h]), onInspect: (x) => seen.add(x.id), onExit: (_) {}, hotspotShown: shown);
      g.torch = area.center;
      g.tapAt(area.center);
    }
    expect(seen, ['plain']);

    // Glints.
    Future<Uint8List> render(List<Hotspot> hs) async {
      const w = 390, h = 844;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)..translate(w / 2, h / 2);
      paintRoomScene(canvas, roomWith(hs), ui.Rect.fromCenter(center: ui.Offset.zero, width: w * 1.0, height: h * 1.0), torch: area.center, time: 0, inspected: {}, hotspotShown: shown);
      final picture = rec.endRecording();
      late Uint8List out;
      await tester.runAsync(() async {
        final image = await picture.toImage(w, h);
        out = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      });
      return out;
    }

    final none = await render(const []);
    expect(await render([hidden]), none);
    expect(await render([plain]), isNot(none));
  });

  test('a path-hidden hotspot is not found in a search scene', () {
    const area = Rect.fromLTWH(-20, -20, 40, 40);
    final hidden = Hotspot(id: 'secret', area: area, text: 'x', onlyIf: const Need(flags: {'b'}));
    final room = Room(id: 'r', name: 'r', art: 'test_hall', hotspots: [hidden]);
    final progress = CaseProgress()..flags.add('a');
    bool shown(Hotspot h) => h.onlyIf?.met(progress) ?? true;
    final hiddenGame = RoomSearchGame(room, {'secret'}, hotspotShown: shown)..torch = area.center;
    hiddenGame.tapAt(area.center);
    expect(hiddenGame.found, isEmpty);
    expect(hiddenGame.solved.value, isFalse);
    progress.flags.add('b');
    hiddenGame.tapAt(area.center);
    expect(hiddenGame.found, {'secret'});
  });

  test('OnlyIf step skipped', () {
    final r = StoryRunner(_pathCase(), CaseProgress());
    r.choose(0);
    r.advance();
    expect(r.progress.step, 2);
    final rb = StoryRunner(_pathCase(), CaseProgress());
    rb.choose(1);
    rb.advance();
    expect(rb.progress.step, 1);
    expect(rb.step, isA<DialogueStep>());
    expect((rb.step as DialogueStep).lines.first.text, 'Only on b');
  });

  test('hidden hotspot can\'t be inspected', () {
    final base = testCase();
    final room = base.rooms.first;
    final hidden = Hotspot(id: 'secret', area: const Rect.fromLTWH(0, 0, 10, 10), text: 'x', evidenceId: base.evidence.first.id, onlyIf: const Need(flags: {'b'}));
    final story = _pathCase().copyWith(rooms: [Room(id: room.id, name: room.name, art: room.art, hotspots: [hidden], exits: room.exits), ...base.rooms.skip(1)]);
    final r = StoryRunner(story, CaseProgress()..flags.add('a'));
    expect(r.hotspotShown(hidden), isFalse);
    final res = r.inspect('secret');
    expect(res.found, isNull);
    expect(res.text, '');
    expect(res.locked, isTrue);
    expect(r.progress.evidence, isEmpty);
    r.progress.flags.add('b');
    expect(r.hotspotShown(hidden), isTrue);
  });

  testWidgets('chapter numbers follow the path', (tester) async {
    final story = _pathCase();
    final p = CaseProgress()
      ..chapter = 2
      ..flags.add('b');
    final r = StoryRunner(story, p);
    expect(r.chapter.id, 'c2b');
    expect(r.chapterNumber, 2);
    expect(story.chapterTotal, 3);
    expect([for (final c in r.pastChapters) c.id], ['c1']);
    await ProgressStore.save(story.id, p);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(cases: [() => story]))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Chapter 2 of 3'), findsOneWidget);
  });

  test('path check accepts a valid two-path case', () {
    expect(pathFlagSets(_twoPathCase()), [
      {'a'},
      {'b'},
    ]);
    expect(validateCase(_twoPathCase()), isEmpty);
    expect(pathFlagSets(testCase()), [<String>{}]);
  });

  test('path check catches unobtainable goal', () {
    final base = _twoPathCase();
    final hall = base.rooms.first;
    final story = base.copyWith(
      rooms: [
        Room(
          id: hall.id,
          name: hall.name,
          art: hall.art,
          exits: hall.exits,
          hotspots: [
            for (final h in hall.hotspots)
              if (h.id == 'mat') Hotspot(id: h.id, area: h.area, text: h.text, evidenceId: h.evidenceId, onlyIf: const Need(flags: {'b'})) else h,
          ],
        ),
        ...base.rooms.skip(1),
      ],
      chapters: [
        base.chapters[0],
        Chapter(
          id: 'c2a',
          title: 'Two A',
          recap: 'ra',
          number: 2,
          onlyIf: const Need(flags: {'a'}),
          steps: const [
            ExploreStep(rooms: ['hall', 'kitchen'], startRoom: 'hall', goals: {'e_note', 'p_match', 'e_key'}),
          ],
        ),
        ...base.chapters.skip(2),
      ],
    );
    final problems = validateCase(story);
    expect(problems, contains('[a] Chapter "c2a" has unobtainable goal "e_key"'));
    expect(problems.where((p) => p.startsWith('[b]')), isEmpty);
  });

  test('path check catches bad onlyIf, first chapter onlyIf and falling numbers', () {
    final base = _twoPathCase();
    final bad = base.copyWith(chapters: [
      const Chapter(id: 'c1', title: 'One', recap: '', onlyIf: Need(flags: {'a'}), steps: [
        ChoiceStep([Line('Which?')], decidesPath: true, options: [ChoiceOption('A', flag: 'a'), ChoiceOption('B', flag: 'b')]),
      ]),
      const Chapter(id: 'c2a', title: 'A', recap: '', number: 3, onlyIf: Need(flags: {'a'}, chapter: 2), steps: [DialogueStep([Line('a')])]),
      const Chapter(id: 'c2b', title: 'B', recap: '', number: 2, onlyIf: Need(done: {'e_key'}), steps: [DialogueStep([Line('b')])]),
      const Chapter(id: 'c3', title: 'C', recap: '', number: 2, steps: [DialogueStep([Line('c')]), AccuseStep()]),
    ]);
    final problems = validateCase(bad);
    expect(problems.where((p) => p.contains('first chapter')), isNotEmpty);
    expect(problems.where((p) => p.contains('c2a') && p.contains('flags')), isNotEmpty);
    expect(problems.where((p) => p.contains('c2b') && p.contains('flags')), isNotEmpty);
    expect(problems.where((p) => p.startsWith('[a]') && p.contains('number')), isNotEmpty);
  });

  test('validateCase flags dangling path flags and unknown wrongSuspect keys', () {
    final base = _twoPathCase();
    final a = base.accusation;
    const lines = [Line('x')];
    final story = base.copyWith(
      accusation: Accusation(
        killerId: a.killerId,
        accepted: a.accepted,
        wrongSuspect: a.wrongSuspect,
        weakEvidence: a.weakEvidence,
        confession: a.confession,
        epilogue: a.epilogue,
        acceptedIf: {
          'a': {AccuseSlot.motive: {'e_note'}},
          'nope_accepted': {AccuseSlot.motive: {'e_note'}},
        },
        slotTitlesIf: {'nope_titles': {AccuseSlot.motive: 'Why'}},
        confessionIf: {'nope_confession': lines},
        epilogueIf: {'nope_epilogue': lines},
        second: const AccusePart(
          question: 'Who helped?',
          culpritId: 'ali',
          accepted: {AccuseSlot.motive: {'e_note'}},
          slotTitles: {AccuseSlot.motive: 'Why'},
          wrongSuspect: {'ghost': lines},
        ),
      ),
    );
    final problems = validateCase(story);
    for (final k in ['nope_accepted', 'nope_titles', 'nope_confession', 'nope_epilogue']) {
      expect(problems.where((p) => p.contains('"$k"')), isNotEmpty, reason: k);
    }
    expect(problems.where((p) => p.contains('"a"') && p.contains('no ChoiceOption')), isEmpty);
    expect(problems.where((p) => p.contains('"ghost"')), isNotEmpty);
  });

  test('acceptedFor merges the first matching flag over the base', () {
    const a = Accusation(
      killerId: 'mei',
      accepted: {AccuseSlot.motive: {'m'}, AccuseSlot.means: {'x'}},
      wrongSuspect: {},
      weakEvidence: [],
      confession: [],
      epilogue: [],
      acceptedIf: {'f': {AccuseSlot.motive: {'m2'}}},
    );
    expect(acceptedFor(a, {})[AccuseSlot.motive], {'m'});
    final merged = acceptedFor(a, {'f'});
    expect(merged[AccuseSlot.motive], {'m2'});
    expect(merged[AccuseSlot.means], {'x'});
  });

  test('Need checks flags', () {
    final p = CaseProgress();
    const needA = Need(flags: {'a'});
    const notA = Need(notFlags: {'a'});
    expect(needA.met(p), isFalse);
    expect(notA.met(p), isTrue);
    p.flags.add('a');
    expect(needA.met(p), isTrue);
    expect(notA.met(p), isFalse);
  });

  test('Need checks any of several flags', () {
    final p = CaseProgress();
    const either = Need(anyFlags: {'a', 'b'});
    expect(either.met(p), isFalse);
    p.flags.add('b');
    expect(either.met(p), isTrue);
    expect(const Need().met(CaseProgress()), isTrue);
  });
}

StoryCase _pathCase({List<StoryStep>? c1Steps}) {
  return testCase().copyWith(
    chapters: [
      Chapter(id: 'c1', title: 'One', recap: 'r1', steps: c1Steps ?? const [
        ChoiceStep([Line('Which?', speaker: 'aziz')], decidesPath: true, options: [
          ChoiceOption('A', flag: 'a'),
          ChoiceOption('B', flag: 'b'),
        ]),
        OnlyIf(Need(flags: {'b'}), DialogueStep([Line('Only on b')])),
        DialogueStep([Line('Always')]),
      ]),
      const Chapter(id: 'c2a', title: 'Two A', recap: 'ra', number: 2, onlyIf: Need(flags: {'a'}), steps: [DialogueStep([Line('a')]), DialogueStep([Line('a2')])]),
      const Chapter(id: 'c2b', title: 'Two B', recap: 'rb', number: 2, onlyIf: Need(flags: {'b'}), steps: [DialogueStep([Line('b')]), DialogueStep([Line('b2')])]),
      const Chapter(id: 'c3', title: 'Three', recap: 'r3', number: 3, steps: [DialogueStep([Line('c')]), AccuseStep()]),
    ],
  );
}

// ── Replay from the choice ──

const _proof = {
  AccuseSlot.motive: 'e_note',
  AccuseSlot.means: 'e_knife',
  AccuseSlot.opportunity: 'e_key',
  AccuseSlot.ghost: 'l_ali',
};

/// Plays the branch fixture from the start to a solved accusation on [option].
StoryRunner _solveBranch({int option = 0, int wrong = 0}) {
  final r = StoryRunner(testBranchCase(), CaseProgress());
  r.advance(); // past the decoy choice
  _finishFrom(r, option, wrong);
  return r;
}

void _finishFrom(StoryRunner r, int option, int wrong) {
  r.choose(option);
  r.advance();
  r.inspect('mat');
  r.inspect('drawer');
  r.solvePuzzle('p_match');
  r.solvePuzzle('p_final');
  for (var i = 0; i < wrong; i++) {
    r.accuse('ali', _proof);
  }
  expect(r.accuse('mei', _proof), AccuseOutcome.solved);
}

void _replayTests() {
  test('replay from choice restores snapshot', () {
    final r = _solveBranch();
    expect(r.progress.snapshot, isNotNull);
    expect(r.progress.pathsSolved, {'trusted'});
    expect(r.hasOtherPath, isTrue);
    r.replayFromChoice();
    expect(r.step, isA<ChoiceStep>());
    expect((r.step as ChoiceStep).decidesPath, isTrue);
    expect(r.progress.flags, isEmpty);
    expect(r.progress.finished, isFalse);
    expect(r.progress.evidence, isEmpty);
    expect(r.progress.pathsSolved, {'trusted'});
    expect(r.hasOtherPath, isFalse);
  });

  test('replay keeps the jump-scare setting and solving the other path ends the offer', () {
    final r = _solveBranch();
    r.setJumpScares(false);
    r.replayFromChoice();
    expect(r.progress.jumpScares, isFalse);
    _finishFrom(r, 1, 0);
    expect(r.progress.pathsSolved, {'trusted', 'doubted'});
    expect(r.hasOtherPath, isFalse);
  });

  test('restart keeps solved paths', () {
    final r = _solveBranch();
    r.restart();
    expect(r.progress.pathsSolved, {'trusted'});
    expect(r.progress.snapshot, isNotNull);
    expect(r.progress.bestRating, 'Sharp-eyed Detective');
    expect(r.progress.finished, isFalse);
    expect(r.progress.flags, isEmpty);
  });

  test('best rating never drops', () {
    final r = _solveBranch();
    expect(r.progress.bestRating, 'Sharp-eyed Detective');
    r.replayFromChoice();
    for (var i = 0; i < 3; i++) {
      r.useHint('p_match');
      r.useHint('p_final');
    }
    _finishFrom(r, 1, 2);
    expect(detectiveRating(r.progress), 'Lucky Guess');
    expect(r.progress.bestRating, 'Sharp-eyed Detective');
  });

  test('best rating rises', () {
    final r = _solveBranch(wrong: 2);
    expect(r.progress.bestRating, 'Lucky Guess');
    r.replayFromChoice();
    _finishFrom(r, 1, 0);
    expect(r.progress.bestRating, 'Sharp-eyed Detective');
  });

  test('snapshot is taken once, at the choice, and saved', () {
    final r = StoryRunner(testBranchCase(), CaseProgress());
    expect(r.progress.snapshot, isNull);
    r.advance();
    final snap = r.progress.snapshot!;
    expect(snap['step'], 1);
    r.choose(0);
    r.advance();
    expect(r.progress.snapshot, same(snap));
    final loaded = CaseProgress.fromJson(r.progress.toJson())!;
    expect(loaded.snapshot, snap);
  });

  test('no snapshot once a path flag is already set', () {
    final r = StoryRunner(testBranchCase(), CaseProgress()..step = 1..flags.add('doubted'));
    expect(r.progress.snapshot, isNull);
  });

  test('old save without replay keys loads', () {
    final json = CaseProgress().toJson()
      ..remove('snapshot')
      ..remove('pathsSolved')
      ..remove('bestRating');
    final loaded = CaseProgress.fromJson(json)!;
    expect(loaded.snapshot, isNull);
    expect(loaded.pathsSolved, isEmpty);
    expect(loaded.bestRating, isNull);
  });

  test('a case without a path choice never offers another path', () {
    final r = StoryRunner(testCase(), CaseProgress());
    expect(r.progress.snapshot, isNull);
    r.progress.finished = true;
    expect(r.hasOtherPath, isFalse);
  });

  testWidgets('result card mentions the other path', (tester) async {
    const line = 'There was another way that dinner could have gone.';
    final base = testBranchCase();
    final story = base.copyWith(
      accusation: Accusation(
        killerId: base.accusation.killerId,
        accepted: base.accusation.accepted,
        wrongSuspect: const {},
        weakEvidence: const [],
        confession: const [],
        epilogue: const [],
        otherPathLine: line,
      ),
    );
    final r = StoryRunner(story, CaseProgress());
    r.advance();
    r.choose(0);
    r.advance();
    r.inspect('mat');
    r.inspect('drawer');
    r.solvePuzzle('p_match');
    r.solvePuzzle('p_final');
    await tester.pumpWidget(MaterialApp(home: AccusationScreen(runner: r)));
    await tester.pump(const Duration(milliseconds: 500));
    final s = tester.state<AccusationScreenState>(find.byType(AccusationScreen));
    await tester.tap(find.byKey(const Key('suspect_mei')));
    _proof.forEach(s.fill);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('CASE CLOSED'), findsOneWidget);
    expect(find.text(line), findsOneWidget);
  });
}

/// A valid two-path case: both paths can still find every accusation clue.
StoryCase _twoPathCase() {
  ExploreStep explore() => const ExploreStep(rooms: ['hall', 'kitchen'], startRoom: 'hall', goals: {'e_note', 'p_match'});
  return testCase().copyWith(
    chapters: [
      const Chapter(id: 'c1', title: 'One', recap: 'r1', steps: [
        ChoiceStep([Line('Which?', speaker: 'mei')], decidesPath: true, options: [
          ChoiceOption('A', flag: 'a'),
          ChoiceOption('B', flag: 'b'),
        ]),
      ]),
      Chapter(id: 'c2a', title: 'Two A', recap: 'ra', number: 2, onlyIf: const Need(flags: {'a'}), steps: [explore()]),
      Chapter(id: 'c2b', title: 'Two B', recap: 'rb', number: 2, onlyIf: const Need(flags: {'b'}), steps: [explore()]),
      const Chapter(id: 'c3', title: 'Three', recap: 'r3', number: 3, steps: [PuzzleStep('p_final'), AccuseStep()]),
    ],
  );
}
