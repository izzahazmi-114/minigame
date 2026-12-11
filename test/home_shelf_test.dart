import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/game_shelf.dart';
import 'package:minigame/ui/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('search narrows the games to the ones that match', (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'sudoku');
    await tester.pump();
    expect(find.text('1 game found'), findsOneWidget);
    expect(find.text('Sudoku'), findsOneWidget);
    expect(find.text('Orbit Hop'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Orbit Hop'), findsOneWidget);
  });

  testWidgets('a search with no matches says so', (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('No games match "zzzz"'), findsOneWidget);
  });

  testWidgets('tapping a heart adds the game to Favourites without opening it', (tester) async {
    await pumpHome(tester);
    expect(find.text('Favourites'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Add to favourites').first);
    await tester.pump();

    expect(find.text('Favourites'), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect((await GameShelf.load()).favourites, hasLength(1));
  });

  testWidgets('saved favourites and recent games show at the top', (tester) async {
    SharedPreferences.setMockInitialValues({
      'shelf_favourites': ['sudoku'],
      'shelf_recent': ['chess', 'no_longer_a_game'],
    });
    await pumpHome(tester);
    expect(find.text('Favourites'), findsOneWidget);
    expect(find.text('Recently played'), findsOneWidget);
  });

  testWidgets('the Recently played row has room before the games below it', (tester) async {
    SharedPreferences.setMockInitialValues({
      'shelf_recent': ['chess'],
    });
    await pumpHome(tester);
    final shelf = find.ancestor(
      of: find.text('Chess').first,
      matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal),
    );
    final shelfBottom = tester.getBottomLeft(shelf).dy;
    final gridTop = tester.getTopLeft(find.byType(GridView).first).dy;
    expect(gridTop - shelfBottom, greaterThanOrEqualTo(20));
  });
}
