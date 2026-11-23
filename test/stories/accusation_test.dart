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

import 'frangipani_test.dart' show playUntil;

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
}
