import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the Friends tab gathers the games you play together, and is remembered', (t) async {
    await t.pumpWidget(const MiniGamesApp());
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Friends'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Play Together'), findsOneWidget);
    expect(find.text('Pass the phone'), findsOneWidget);
    expect(find.text('Imposter Word'), findsOneWidget);
    expect(find.text('Clue Cards'), findsOneWidget);
    expect(find.text('Mafia'), findsOneWidget);
    expect(find.text('Kutip Kelapa'), findsOneWidget);
    expect(find.text('Hot Potato'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('home_tab'), 'friends');

    await t.pumpWidget(Container());
    await t.pumpWidget(MiniGamesApp(key: UniqueKey()));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Play Together'), findsOneWidget);
  });

  testWidgets('the four tabs fit on a small phone', (t) async {
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MiniGamesApp());
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    for (final tab in ['Games', 'Mystery', 'Cooking', 'Friends']) {
      expect(find.text(tab), findsOneWidget);
    }
  });
}
