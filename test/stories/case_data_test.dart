import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  test('fixture case is valid', () {
    expect(validateCase(testCase()), isEmpty);
  });

  test('check finds broken references', () {
    final good = testCase();
    final hall = good.room('hall');
    final broken = good.copyWith(
      rooms: [
        Room(
          id: hall.id,
          name: hall.name,
          art: hall.art,
          hotspots: [...hall.hotspots, const Hotspot(id: 'bad', area: Rect.zero, text: '?', evidenceId: 'nope')],
          exits: [...hall.exits, const RoomExit(toRoom: 'nowhere', area: Rect.zero, label: '?')],
        ),
        good.room('kitchen'),
      ],
      puzzles: {
        ...good.puzzles,
        'p_two': const PuzzleSpec(id: 'p_two', title: 't', intro: 'i', type: PuzzleType.match, config: null, hints: ['a', 'b'], rewards: []),
      },
      evidence: [...good.evidence, const Evidence(id: 'e_never', name: 'Never', description: 'Never awarded')],
      accusation: Accusation(
        killerId: 'mei',
        accepted: {...good.accusation.accepted, AccuseSlot.motive: {'e_note', 'e_never'}},
        wrongSuspect: good.accusation.wrongSuspect,
        weakEvidence: good.accusation.weakEvidence,
        confession: good.accusation.confession,
        epilogue: good.accusation.epilogue,
      ),
    );
    final problems = validateCase(broken);
    expect(problems.length, 4, reason: problems.join('\n'));
    for (final bad in ['nope', 'nowhere', 'p_two', 'e_never']) {
      expect(problems.any((p) => p.contains(bad)), isTrue, reason: 'missing a problem about $bad: $problems');
    }
  });

  test('progress round-trips through json', () {
    final p = CaseProgress()
      ..chapter = 1
      ..step = 2
      ..room = 'kitchen'
      ..evidence.addAll({'e_key', 'e_note'})
      ..solved.add('p_match')
      ..inspected.addAll({'mat', 'drawer'})
      ..scaresSeen.add('s_mirror')
      ..hintsUsed['p_match'] = 2
      ..wrongAccusations = 1
      ..jumpScares = false
      ..finished = true;
    final back = CaseProgress.fromJson(jsonDecode(jsonEncode(p.toJson())))!;
    expect(back.chapter, 1);
    expect(back.step, 2);
    expect(back.room, 'kitchen');
    expect(back.evidence, {'e_key', 'e_note'});
    expect(back.solved, {'p_match'});
    expect(back.inspected, {'mat', 'drawer'});
    expect(back.scaresSeen, {'s_mirror'});
    expect(back.hintsUsed, {'p_match': 2});
    expect(back.wrongAccusations, 1);
    expect(back.jumpScares, isFalse);
    expect(back.finished, isTrue);
  });

  test('corrupt json loads as null', () {
    expect(CaseProgress.fromJson('garbage'), isNull);
    expect(CaseProgress.fromJson({'chapter': 'x'}), isNull);
    expect(CaseProgress.fromJson(null), isNull);
  });

  test('store saves and clears', () async {
    SharedPreferences.setMockInitialValues({});
    final p = CaseProgress()
      ..chapter = 1
      ..evidence.add('e_key');
    await ProgressStore.save('test', p);
    final loaded = await ProgressStore.load('test');
    expect(loaded!.chapter, 1);
    expect(loaded.evidence, {'e_key'});
    await ProgressStore.clear('test');
    expect(await ProgressStore.load('test'), isNull);
  });

  test('store treats a corrupt saved file as no progress', () async {
    SharedPreferences.setMockInitialValues({'story_test': '{not json'});
    expect(await ProgressStore.load('test'), isNull);
  });
}
