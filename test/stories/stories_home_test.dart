import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/main.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/ui/case_intro.dart';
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
}
