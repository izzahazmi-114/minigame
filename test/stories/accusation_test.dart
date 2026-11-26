import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/accusation_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'frangipani_test.dart' show playUntil;
import 'real_fonts.dart';

final StoryCase fr = buildFrangipaniCase();

const Map<AccuseSlot, String> proof = {
  AccuseSlot.motive: 'e_forgery_lim',
  AccuseSlot.means: 'e_sedative_bottle',
  AccuseSlot.opportunity: 'e_killer_shoe',
  AccuseSlot.ghost: 'e_tape_recorder',
};

StoryRunner atAccusation() {
  final r = playUntil(99);
  expect(r.step, isA<AccuseStep>());
  return r;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the full case is valid', () {
    expect(validateCase(fr), isEmpty);
    expect(fr.chapters.length, 7);
    expect(fr.accusation.killerId, 'lim');
    expect(fr.accusation.accepted[AccuseSlot.motive], {'e_burned_letter', 'e_forgery_lim', 'e_diary_land'});
    expect(fr.accusation.accepted[AccuseSlot.means], {'e_sedative_drink', 'e_sedative_bottle'});
    expect(fr.accusation.accepted[AccuseSlot.opportunity], {'l_lim_alibi', 'e_killer_shoe'});
    expect(fr.accusation.accepted[AccuseSlot.ghost], {'e_tape_recorder', 'e_wig_pulley', 'e_cassette_box'});
    for (final s in fr.suspects.where((s) => s.id != 'lim')) {
      expect(fr.accusation.wrongSuspect[s.id], isNotEmpty, reason: s.id);
    }
    expect(fr.accusation.confession, isNotEmpty);
    expect(fr.accusation.epilogue, isNotEmpty);
  });

  test('right killer and evidence solves', () {
    final r = atAccusation();
    expect(r.accuse('lim', proof), AccuseOutcome.solved);
    expect(r.finished, isTrue);
  });

  test('right killer wrong evidence fails', () {
    final r = atAccusation();
    expect(r.accuse('lim', {...proof, AccuseSlot.means: 'e_petals'}), AccuseOutcome.weakEvidence);
    expect(r.progress.wrongAccusations, 1);
    expect(r.finished, isFalse);
  });

  test('wrong suspect fails', () {
    final r = atAccusation();
    expect(r.accuse('adam', proof), AccuseOutcome.wrongSuspect);
    expect(r.progress.wrongAccusations, 1);
  });

  test('full case walkthrough reaches the good ending with Sharp-eyed Detective', () {
    final r = atAccusation();
    r.accuse('lim', proof);
    expect(detectiveRating(r.progress), 'Sharp-eyed Detective');
  });

  Future<AccusationScreenState> pump(WidgetTester tester, StoryRunner r) async {
    await tester.pumpWidget(MaterialApp(home: AccusationScreen(runner: r)));
    await tester.pump(const Duration(milliseconds: 500));
    return tester.state<AccusationScreenState>(find.byType(AccusationScreen));
  }

  testWidgets('cannot submit with empty slot', (tester) async {
    final r = atAccusation();
    final s = await pump(tester, r);
    await tester.tap(find.byKey(const Key('suspect_lim')));
    for (final slot in [AccuseSlot.motive, AccuseSlot.means, AccuseSlot.opportunity]) {
      s.fill(slot, proof[slot]!);
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<FilledButton>(find.byKey(const Key('accuse'))).onPressed, isNull);
    s.fill(AccuseSlot.ghost, proof[AccuseSlot.ghost]!);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<FilledButton>(find.byKey(const Key('accuse'))).onPressed, isNotNull);
  });

  testWidgets('a slot offers only found evidence', (tester) async {
    final r = StoryRunner(fr, CaseProgress()..evidence.addAll({'e_petals', 'e_diary'}));
    await pump(tester, r);
    await tester.tap(find.byKey(const Key('slot_motive')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('pick_e_diary')), findsOneWidget);
    expect(find.byKey(const Key('pick_e_forgery_lim')), findsNothing);
    await tester.tap(find.byKey(const Key('pick_e_diary')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Harun's diary"), findsOneWidget);
  });

  testWidgets('a wrong accusation plays its scene then lets you try again', (tester) async {
    final r = atAccusation();
    final s = await pump(tester, r);
    await tester.tap(find.byKey(const Key('suspect_adam')));
    proof.forEach(s.fill);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(fr.accusation.wrongSuspect['adam']!.first.text), findsOneWidget);
    for (var i = 0; i < 10 && find.byKey(const Key('dialogue')).evaluate().isNotEmpty; i++) {
      await tester.tap(find.byKey(const Key('dialogue')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('accuse')), findsOneWidget);
    expect(r.progress.wrongAccusations, 1);
  });

  testWidgets('finished case shows rating', (tester) async {
    final r = atAccusation();
    final s = await pump(tester, r);
    await tester.tap(find.byKey(const Key('suspect_lim')));
    proof.forEach(s.fill);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('accuse')));
    await tester.pump(const Duration(milliseconds: 500));
    for (var i = 0; i < 40 && find.byKey(const Key('dialogue')).evaluate().isNotEmpty; i++) {
      await tester.tap(find.byKey(const Key('dialogue')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Sharp-eyed Detective'), findsOneWidget);
    expect(find.text('Back to cases'), findsOneWidget);
  });

  group('two-part accusation', () {
    const base = {
      AccuseSlot.motive: 'e_note',
      AccuseSlot.means: 'e_knife',
      AccuseSlot.opportunity: 'e_key',
      AccuseSlot.ghost: 'l_ali',
    };
    const second = {AccuseSlot.motive: 'l_ali', AccuseSlot.means: 'e_key'};

    StoryCase twoPart() {
      final b = testCase();
      return b.copyWith(
        accusation: Accusation(
          killerId: 'mei',
          accepted: b.accusation.accepted,
          wrongSuspect: b.accusation.wrongSuspect,
          weakEvidence: b.accusation.weakEvidence,
          confession: const [Line('Fine. It was me.', speaker: 'mei')],
          epilogue: const [Line('The rain stops.')],
          second: const AccusePart(
            question: 'Who set Mei up?',
            culpritId: 'ali',
            accepted: {
              AccuseSlot.motive: {'l_ali'},
              AccuseSlot.means: {'e_key'},
            },
            slotTitles: {AccuseSlot.motive: 'Why frame her?', AccuseSlot.means: 'How?'},
          ),
          acceptedIf: const {
            'a': {AccuseSlot.ghost: {'e_knife'}},
          },
          slotTitlesIf: const {
            'a': {AccuseSlot.ghost: 'The Other Way'},
          },
          confessionIf: const {
            'a': [Line('On path A, it was me.', speaker: 'mei')],
          },
          epilogueIf: const {
            'a': [Line('Path A ends.')],
          },
          badEnding: const [Line('You are sentenced.')],
          badEndingBack: 'Go back to the meeting room',
        ),
      );
    }

    StoryRunner runner([StoryCase? c]) => StoryRunner(c ?? twoPart(), CaseProgress());

    test('both parts right solves', () {
      final r = runner();
      expect(r.accuse('mei', base, secondSuspect: 'ali', secondEvidence: second), AccuseOutcome.solved);
      expect(r.finished, isTrue);
    });

    test('wrong framer plays bad ending', () {
      final r = runner();
      expect(r.accuse('mei', base, secondSuspect: 'mei', secondEvidence: second), AccuseOutcome.badEnding);
      expect(r.progress.wrongAccusations, 1);
      expect(r.finished, isFalse);
    });

    test('wrong killer also plays bad ending', () {
      final r = runner();
      expect(r.accuse('ali', base, secondSuspect: 'ali', secondEvidence: second), AccuseOutcome.badEnding);
      expect(r.progress.wrongAccusations, 1);
    });

    test('bad ending then retry solves', () {
      final r = runner();
      r.progress.evidence.add('e_key');
      r.progress.flags.add('x');
      r.accuse('mei', base, secondSuspect: 'mei', secondEvidence: second);
      expect(r.finished, isFalse);
      expect(r.accuse('mei', base, secondSuspect: 'ali', secondEvidence: second), AccuseOutcome.solved);
      expect(r.progress.wrongAccusations, 1);
      expect(r.progress.evidence, {'e_key'});
      expect(r.progress.flags, {'x'});
    });

    test('weak evidence on the second part fails', () {
      final r = runner();
      expect(r.accuse('mei', base, secondSuspect: 'ali', secondEvidence: {...second, AccuseSlot.means: 'e_note'}), AccuseOutcome.weakEvidence);
      expect(r.accuse('mei', base, secondSuspect: 'ali'), AccuseOutcome.weakEvidence);
    });

    test('acceptedIf replaces slot on path', () {
      final r = runner();
      r.progress.flags.add('a');
      expect(r.accuse('mei', base, secondSuspect: 'ali', secondEvidence: second), AccuseOutcome.weakEvidence);
      expect(r.accuse('mei', {...base, AccuseSlot.ghost: 'e_knife'}, secondSuspect: 'ali', secondEvidence: second), AccuseOutcome.solved);
      expect(r.acceptedNow[AccuseSlot.motive], {'e_note'});
      expect(r.slotTitleNow(AccuseSlot.ghost), 'The Other Way');
      expect(r.slotTitleNow(AccuseSlot.motive), 'Motive');
    });

    test('confessionNow follows flag', () {
      final r = runner();
      expect(r.confessionNow.first.text, 'Fine. It was me.');
      expect(r.epilogueNow.first.text, 'The rain stops.');
      r.progress.flags.add('a');
      expect(r.confessionNow.first.text, 'On path A, it was me.');
      expect(r.epilogueNow.first.text, 'Path A ends.');
    });

    test('cases without second part unchanged', () {
      final r = StoryRunner(testCase(), CaseProgress());
      expect(r.accuse('ali', base), AccuseOutcome.wrongSuspect);
      expect(r.progress.wrongAccusations, 1);
      expect(r.confessionNow, testCase().accusation.confession);
    });

    test('validateCase checks second part', () {
      final c = twoPart();
      final a = c.accusation;
      Accusation withSecond(AccusePart p) => Accusation(
        killerId: a.killerId, accepted: a.accepted, wrongSuspect: a.wrongSuspect, weakEvidence: a.weakEvidence, confession: a.confession, epilogue: a.epilogue, second: p,
      );
      final badId = validateCase(c.copyWith(accusation: withSecond(const AccusePart(question: 'q', culpritId: 'nobody', accepted: {AccuseSlot.motive: {'l_ali'}}, slotTitles: {AccuseSlot.motive: 'm'}))));
      expect(badId.any((p) => p.contains('nobody')), isTrue, reason: '$badId');
      final empty = validateCase(c.copyWith(accusation: withSecond(const AccusePart(question: 'q', culpritId: 'ali', accepted: {AccuseSlot.motive: {}}, slotTitles: {AccuseSlot.motive: 'm'}))));
      expect(empty.any((p) => p.contains('motive')), isTrue, reason: '$empty');
    });

    testWidgets('default back label always shows and returns to the board', (tester) async {
      final b = twoPart();
      final a = b.accusation;
      final c = b.copyWith(
        accusation: Accusation(
          killerId: a.killerId, accepted: a.accepted, wrongSuspect: a.wrongSuspect, weakEvidence: a.weakEvidence, confession: a.confession, epilogue: a.epilogue,
          second: a.second, badEnding: const [Line('Sentenced.')],
        ),
      );
      final r = runner(c);
      await tester.pumpWidget(MaterialApp(home: AccusationScreen(runner: r)));
      await tester.pump(const Duration(milliseconds: 500));
      final s = tester.state<AccusationScreenState>(find.byType(AccusationScreen));
      s.choose('mei');
      base.forEach(s.fill);
      s.chooseSecond('mei');
      second.forEach(s.fillSecond);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(find.byKey(const Key('accuse')), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('accuse')));
      await tester.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 10 && find.byKey(const Key('dialogue')).evaluate().isNotEmpty; i++) {
        await tester.tap(find.byKey(const Key('dialogue')));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Go back'), findsOneWidget);
      await tester.tap(find.byKey(const Key('back_to_accuse')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(find.byKey(const Key('accuse')), 200, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('accuse')), findsOneWidget);
    });

    testWidgets('accusation screen fits with second part', (tester) async {
      await loadRealFonts();
      await setPhone(tester, const Size(390, 844));
      final r = runner();
      await tester.pumpWidget(MaterialApp(home: AccusationScreen(runner: r)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      final s = tester.state<AccusationScreenState>(find.byType(AccusationScreen));
      s.choose('mei');
      base.forEach(s.fill);
      s.chooseSecond('mei');
      second.forEach(s.fillSecond);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(const Key('accuse')), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('accuse')));
      await tester.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 10 && find.byKey(const Key('dialogue')).evaluate().isNotEmpty; i++) {
        await tester.tap(find.byKey(const Key('dialogue')));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('back_to_accuse')), findsOneWidget);
      expect(find.text('Go back to the meeting room'), findsOneWidget);
      await tester.tap(find.byKey(const Key('back_to_accuse')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(find.byKey(const Key('accuse')), 200, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('accuse')), findsOneWidget);
      expect(s.suspect, 'mei');
      expect(s.slots, base);
      expect(tester.takeException(), isNull);
    });
  });
}
