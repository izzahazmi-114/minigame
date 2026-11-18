import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/snake_garden/snake_garden_game.dart';
import 'package:minigame/ui/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Runs a panel transition to the end. The first pump starts the animation
  /// clock, the second plays it out, the third drops the old panel.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets('intro card holds the game, then game over shows results and a new best', (tester) async {
    final game = SnakeGardenGame();
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          game: game,
          title: 'Snake Garden',
          accent: Colors.green,
          icon: Icons.eco,
          howToPlay: 'Swipe to steer',
          tips: const ['Eat leaves'],
          results: () => const Text('results here'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Tap to play'), findsOneWidget);
    expect(find.text('Eat leaves'), findsOneWidget);
    expect(game.paused, isTrue);

    await tester.tap(find.text('Tap to play'));
    await settle(tester);
    expect(find.text('Tap to play'), findsNothing);
    expect(game.paused, isFalse);

    game.addScore(7);
    game.endGame();
    await settle(tester);
    expect(find.text('Game over'), findsOneWidget);
    expect(find.text('NEW BEST!'), findsOneWidget);
    expect(find.text('results here'), findsOneWidget);

    await tester.tap(find.text('Play again'));
    await settle(tester);
    expect(find.text('Game over'), findsNothing);
    expect(game.score.value, 0);
    expect(game.newBest.value, isFalse);
  });
}
