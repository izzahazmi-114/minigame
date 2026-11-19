import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/fruit_merge/fruit.dart';
import 'package:minigame/games/fruit_merge/fruit_merge_game.dart';
import 'package:minigame/games/orbit_hop/orbit_hop_game.dart';
import 'package:minigame/games/orbit_hop/player.dart';
import 'package:minigame/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home screen lists all four games', (tester) async {
    await tester.pumpWidget(const MiniGamesApp());
    expect(find.text('Orbit Hop'), findsOneWidget);
    expect(find.text('Fruit Merge Garden'), findsOneWidget);
    expect(find.text('Tile Rush'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Dungeon Dash'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Dungeon Dash'), findsOneWidget);
  });

  group('Orbit Hop', () {
    testWithGame<OrbitHopGame>('starts on the first planet with planets ahead', OrbitHopGame.new, (
      game,
    ) async {
      await game.ready();
      final player = game.world.children.whereType<Player>().single;
      expect(player.state, PlayerState.orbiting);
      expect(game.planets.length, 6);
      expect(game.score.value, 0);
    });

    testWithGame<OrbitHopGame>('a jump either lands for points or ends the game', OrbitHopGame.new, (
      game,
    ) async {
      await game.ready();
      final player = game.world.children.whereType<Player>().single;
      player.launch();
      expect(player.state, PlayerState.flying);
      for (var i = 0; i < 400 && player.state == PlayerState.flying; i++) {
        game.update(1 / 60);
      }
      expect(player.state, isNot(PlayerState.flying));
      if (player.state == PlayerState.dead) {
        expect(game.isGameOver.value, isTrue);
      }
    });
  });

  group('Fruit Merge Garden', () {
    testWithGame<FruitMergeGame>('two touching fruits of a kind merge into the next one', FruitMergeGame.new, (
      game,
    ) async {
      await game.ready();
      game.addFruit(2, Vector2(-0.5, -1));
      game.addFruit(2, Vector2(0.5, -1));
      await game.ready();
      for (var i = 0; i < 10; i++) {
        game.update(1 / 60);
      }
      await game.ready();
      expect(game.fruits.map((f) => f.tier), [3]);
      expect(game.score.value, fruitTypes[3].points);
    });

    testWithGame<FruitMergeGame>('different fruits do not merge', FruitMergeGame.new, (game) async {
      await game.ready();
      game.addFruit(1, Vector2(-0.4, -1));
      game.addFruit(2, Vector2(0.5, -1));
      await game.ready();
      for (var i = 0; i < 30; i++) {
        game.update(1 / 60);
      }
      expect(game.fruits.length, 2);
      expect(game.score.value, 0);
    });
  });
}
