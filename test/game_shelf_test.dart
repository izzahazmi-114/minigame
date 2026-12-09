import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/game_shelf.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts with no favourites and nothing recent', () async {
    final shelf = await GameShelf.load();
    expect(shelf.favourites, isEmpty);
    expect(shelf.recent, isEmpty);
  });

  test('toggling a favourite adds it, toggling again removes it', () async {
    final shelf = await GameShelf.load();
    await shelf.toggleFavourite('chess');
    expect(shelf.isFavourite('chess'), isTrue);
    await shelf.toggleFavourite('chess');
    expect(shelf.isFavourite('chess'), isFalse);
  });

  test('favourites are saved between visits', () async {
    final first = await GameShelf.load();
    await first.toggleFavourite('chess');
    await first.toggleFavourite('sudoku');
    final again = await GameShelf.load();
    expect(again.favourites, ['chess', 'sudoku']);
  });

  test('the most recently played game comes first, without repeats', () async {
    final shelf = await GameShelf.load();
    await shelf.played('chess');
    await shelf.played('sudoku');
    await shelf.played('chess');
    expect(shelf.recent, ['chess', 'sudoku']);
    expect((await GameShelf.load()).recent, ['chess', 'sudoku']);
  });

  test('only the last few games are remembered', () async {
    final shelf = await GameShelf.load();
    for (var i = 0; i < GameShelf.maxRecent + 3; i++) {
      await shelf.played('game$i');
    }
    expect(shelf.recent.length, GameShelf.maxRecent);
    expect(shelf.recent.first, 'game${GameShelf.maxRecent + 2}');
  });

  group('matches', () {
    test('finds words in the title or description, ignoring case', () {
      expect(GameShelf.matches('chess', 'Chess', 'Classic board game'), isTrue);
      expect(GameShelf.matches('BOARD', 'Chess', 'Classic board game'), isTrue);
      expect(GameShelf.matches('golf', 'Chess', 'Classic board game'), isFalse);
    });

    test('every word must match, in any order', () {
      expect(GameShelf.matches('board classic', 'Chess', 'Classic board game'), isTrue);
      expect(GameShelf.matches('board golf', 'Chess', 'Classic board game'), isFalse);
    });

    test('a blank search matches everything', () {
      expect(GameShelf.matches('   ', 'Chess', 'Classic board game'), isTrue);
    });
  });
}
