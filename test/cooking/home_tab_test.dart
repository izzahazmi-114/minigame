import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/ui/recipe_book.dart';
import 'package:minigame/main.dart';
import 'package:minigame/stories/ui/stories_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixture.dart';

Future<void> pumpBook(WidgetTester t) async {
  await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: RecipeBook(key: UniqueKey(), story: fixtureStory)))));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('old mystery tab setting still opens Mystery', (t) async {
    SharedPreferences.setMockInitialValues({'home_tab_stories': true});
    await t.pumpWidget(const MiniGamesApp());
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(StoriesHome), findsOneWidget);
  });

  testWidgets('cooking tab is remembered', (t) async {
    await t.pumpWidget(const MiniGamesApp());
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Cooking'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(RecipeBook), findsOneWidget);
    expect(find.text('Cooking Stories'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_tab'), 'cooking');
    await t.pumpWidget(Container());
    await t.pumpWidget(MiniGamesApp(key: UniqueKey()));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(RecipeBook), findsOneWidget);
  });

  testWidgets('book shows Start, then Continue, and locks later chapters', (t) async {
    await pumpBook(t);
    expect(find.descendant(of: find.byKey(const Key('cook_start')), matching: find.text('Start')), findsOneWidget);
    expect(find.byKey(const Key('cook_locked_1')), findsOneWidget);

    await CookProgressStore.save('fixture', CookProgress()..of('A').resume = 2);
    await pumpBook(t);
    expect(find.descendant(of: find.byKey(const Key('cook_start')), matching: find.text('Continue')), findsOneWidget);
  });

  testWidgets('total stars on the cover, and the closing page once all are done', (t) async {
    final p = CookProgress();
    p.of('A').bestStars = 3;
    await CookProgressStore.save('fixture', p);
    await pumpBook(t);
    expect(find.text('★ 3 / 6'), findsOneWidget);
    expect(find.text('All done, cu.'), findsNothing);
    expect(find.byKey(const Key('cook_again_0')), findsOneWidget);

    p.of('B').bestStars = 2;
    await CookProgressStore.save('fixture', p);
    await pumpBook(t);
    expect(find.text('★ 5 / 6'), findsOneWidget);
    expect(find.text('All done, cu.'), findsOneWidget);
  });

  testWidgets('Start opens the chapter', (t) async {
    await pumpBook(t);
    await t.tap(find.byKey(const Key('cook_start')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Come, cu.'), findsOneWidget);
  });
}
