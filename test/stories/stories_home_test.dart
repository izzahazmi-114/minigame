import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/main.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_intro.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/stories_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home switch shows stories', (tester) async {
    await tester.pumpWidget(const MiniGamesApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Orbit Hop'), findsOneWidget);
    await tester.tap(find.text('Mystery Stories'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('More cases coming…'), findsOneWidget);
    expect(find.text('Orbit Hop'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('home_tab_stories'), isTrue);
  });

  testWidgets('home remembers the stories tab', (tester) async {
    SharedPreferences.setMockInitialValues({'home_tab_stories': true});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('More cases coming…'), findsOneWidget);
  });

  testWidgets('a case card shows new or chapter progress', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(cases: [testCase]))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The Test Case'), findsOneWidget);
    expect(find.text('New case'), findsOneWidget);

    await ProgressStore.save('test', CaseProgress()..chapter = 1);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(key: UniqueKey(), cases: [testCase]))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Chapter 2 of 2'), findsOneWidget);
  });

  testWidgets('intro shows warning and toggles scares', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testCase())));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Contains murder, horror themes and jump scares.'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 500));
    final saved = await ProgressStore.load('test');
    expect(saved?.jumpScares, isFalse);
  });

  testWidgets('continue only when progress exists', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testCase())));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Start case'), findsOneWidget);

    await ProgressStore.save('test', CaseProgress()..step = 1);
    await tester.pumpWidget(MaterialApp(home: CaseIntro(key: UniqueKey(), story: testCase())));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Start again'), findsOneWidget);
  });

  testWidgets('case card shows another path', (tester) async {
    await ProgressStore.save('test', CaseProgress()..finished = true..pathsSolved.add('trusted'));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(cases: [testBranchCase]))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Solved · another path'), findsOneWidget);
  });

  testWidgets('a fully solved or plain case just says Solved', (tester) async {
    await ProgressStore.save('test', CaseProgress()..finished = true..pathsSolved.addAll({'trusted', 'doubted'}));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(cases: [testBranchCase]))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Solved'), findsOneWidget);
    await ProgressStore.save('test', CaseProgress()..finished = true);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(key: UniqueKey(), cases: [testCase]))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Solved'), findsOneWidget);
  });

  testWidgets('intro offers replay', (tester) async {
    final r = StoryRunner(testBranchCase(), CaseProgress());
    r.advance();
    r.progress
      ..finished = true
      ..pathsSolved.add('trusted');
    await ProgressStore.save('test', r.progress);
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testBranchCase())));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('replay_from_choice')), findsOneWidget);
    expect(find.text('Trust Mei'), findsOneWidget);
  });

  testWidgets('intro has no replay before a path is solved', (tester) async {
    final r = StoryRunner(testBranchCase(), CaseProgress());
    r.advance();
    await ProgressStore.save('test', r.progress);
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testBranchCase())));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('replay_from_choice')), findsNothing);
  });

  testWidgets('start again keeps solved paths, best rating and replay', (tester) async {
    final r = StoryRunner(testBranchCase(), CaseProgress());
    r.advance();
    r.progress
      ..finished = true
      ..pathsSolved.add('trusted')
      ..bestRating = 'Steady Investigator'
      ..jumpScares = false;
    await ProgressStore.save('test', r.progress);
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    caseScreenBuilder = (_) => const SizedBox();
    addTearDown(() => caseScreenBuilder = (runner) => CaseScreen(runner: runner));
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testBranchCase())));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Start again'));
    await tester.pump(const Duration(milliseconds: 500));
    final saved = (await ProgressStore.load('test'))!;
    expect(saved.pathsSolved, {'trusted'});
    expect(saved.bestRating, 'Steady Investigator');
    expect(saved.snapshot, isNotNull);
    expect(saved.finished, isFalse);
    expect(saved.chapter, 0);
    expect(saved.jumpScares, isFalse); // from the intro switch, as before
  });

  testWidgets('start again on a plain case leaves the store empty until something changes', (tester) async {
    await ProgressStore.save('test', CaseProgress()..step = 1);
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    caseScreenBuilder = (_) => const SizedBox();
    addTearDown(() => caseScreenBuilder = (runner) => CaseScreen(runner: runner));
    await tester.pumpWidget(MaterialApp(home: CaseIntro(story: testCase())));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Start again'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(await ProgressStore.load('test'), isNull);
  });
}
