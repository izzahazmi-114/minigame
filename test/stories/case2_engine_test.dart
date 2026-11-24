import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_intro.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('case 1 wording is unchanged', () {
    final fr = buildFrangipaniCase();
    expect(fr.contentWarning, 'Contains murder, horror themes and jump scares.');
    expect(fr.shockLabel, 'Jump scares');
    expect(fr.accuseQuestion, 'Who killed Tan Sri Harun?');
    expect(fr.accuseSlotTitles[AccuseSlot.ghost], 'The Ghost Explained');
    expect(fr.ev('l_lim_alibi').about, ['lim']);
  });

  testWidgets("intro shows the case's own warning and label", (tester) async {
    final c = testCase().copyWith(contentWarning: 'W', shockLabel: 'S');
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: c)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('W'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
  });

  test('case 1 save from before the phone loads', () {
    final p = CaseProgress.fromJson({'v': 1, 'chapter': 2, 'step': 0, 'evidence': ['e_x'], 'solved': [], 'inspected': [], 'scaresSeen': [], 'hintsUsed': {}});
    expect(p, isNotNull);
    expect(p!.chapter, 2);
    expect(p.chatLog, isEmpty);
    expect(p.silencedCount, 0);
    expect(p.patience, isEmpty);
  });

  test('phone fields round-trip', () {
    final p = CaseProgress()
      ..chatLog.addAll(['q:a', 'm:b'])
      ..patience['ryan'] = 1
      ..silenced.add('ryan')
      ..silencedCount = 2
      ..contacts.add('wong')
      ..readUpTo['wong'] = 3
      ..phonesUnlocked.add('priya_phone')
      ..openedItems.addAll({'pin:priya_phone', 'i1'});
    final b = CaseProgress.fromJson(jsonDecode(jsonEncode(p.toJson())))!;
    expect(b.chatLog, ['q:a', 'm:b']);
    expect(b.patience, {'ryan': 1});
    expect(b.silenced, {'ryan'});
    expect(b.silencedCount, 2);
    expect(b.contacts, {'wong'});
    expect(b.readUpTo, {'wong': 3});
    expect(b.phonesUnlocked, {'priya_phone'});
    expect(b.openedItems, {'pin:priya_phone', 'i1'});
  });

  test('silences count in the rating', () {
    expect(detectiveRating(CaseProgress()..silencedCount = 1), 'Steady Investigator');
    expect(detectiveRating(CaseProgress()..silencedCount = 1..wrongAccusations = 1), 'Lucky Guess');
  });

  testWidgets('chapter card shows the time label', (tester) async {
    final base = testCase();
    final first = base.chapters.first;
    final c = base.copyWith(chapters: [Chapter(id: first.id, title: first.title, recap: first.recap, steps: first.steps, timeLabel: '12:20 am'), ...base.chapters.skip(1)]);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: StoryRunner(c, CaseProgress()))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('12:20 am'), findsOneWidget);
  });

  test('ambience defaults to rain', () {
    expect(testCase().ambience, Sfx.rain);
    expect(buildFrangipaniCase().ambience, Sfx.rain);
  });

  testWidgets("a case's own speakers get their names in dialogue", (tester) async {
    final base = testCase();
    final c = StoryCase(
      id: base.id,
      title: base.title,
      tagline: base.tagline,
      suspects: base.suspects,
      evidence: base.evidence,
      rooms: base.rooms,
      puzzles: base.puzzles,
      scares: base.scares,
      accusation: base.accusation,
      extraSpeakers: const {'zed': ('Detective Zed', Color(0xFF123456))},
      chapters: const [
        Chapter(id: 'c', title: 'C', recap: 'r', steps: [DialogueStep([Line('Hello.', speaker: 'zed')]), AccuseStep()]),
      ],
    );
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: StoryRunner(c, CaseProgress()))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Detective Zed'), findsOneWidget);
  });
}
