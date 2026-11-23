import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/anagram/anagram_game.dart';
import 'package:minigame/games/anagram/anagram_logic.dart';
import 'package:minigame/games/typing_race/race_logic.dart';
import 'package:minigame/games/typing_race/typing_race_game.dart';
import 'package:minigame/shared/dictionary.dart';
import 'package:minigame/shared/letter_keyboard.dart';

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

final Dictionary dict = Dictionary(const ['cat', 'act', 'tac', 'dog', 'god']);

/// Types the answer word by tapping tiles.
void solve(Anagram a) {
  final used = <int>{};
  for (final ch in a.word.split('')) {
    final i = [for (var j = 0; j < a.tiles.length; j++) j].firstWhere((j) => a.tiles[j] == ch && !used.contains(j) && !a.isPlaced(j));
    used.add(i);
    a.tap(i);
  }
}

void main() {
  group('Anagram', () {
    test('scrambles never read as a real word', () {
      final a = Anagram(isWord: dict.contains, rng: Random(1));
      for (var i = 0; i < 200; i++) {
        final s = a.scramble('cat').join();
        expect(s == 'cat' || dict.contains(s), isFalse, reason: s);
        expect((s.split('')..sort()).join(), 'act');
      }
    });

    test('the right word solves; any real anagram does too; wrong ones do not', () {
      final a = Anagram(isWord: dict.contains, rng: Random(2))
        ..word = 'cat'
        ..tiles = ['t', 'a', 'c'];
      expect(a.tap(1), AnagramResult.placed); // a
      expect(a.tap(2), AnagramResult.placed); // c
      expect(a.tap(0), AnagramResult.solved); // t → "act"
      a
        ..placed.clear()
        ..tiles = ['t', 'a', 'c'];
      a
        ..tap(0)
        ..tap(2);
      expect(a.tap(1), AnagramResult.wrong); // "tca"
      a.clear();
      expect(a.placed, isEmpty);
    });

    test('tapping a placed tile takes it and later ones back', () {
      final a = Anagram(isWord: dict.contains, rng: Random(3))
        ..word = 'dog'
        ..tiles = ['g', 'o', 'd'];
      a
        ..tap(2)
        ..tap(1);
      a.tap(2);
      expect(a.placed, isEmpty);
    });

    test('hints place the right letters and can finish the word', () {
      final a = Anagram(isWord: dict.contains, rng: Random(4))
        ..word = 'dog'
        ..tiles = ['g', 'o', 'd'];
      a.tap(0); // A wrong start ("g"): the hint undoes it.
      expect(a.hint(), isFalse);
      expect(a.guess, 'd');
      a.backspace();
      expect(a.guess, 'd'); // Hinted letters stay.
      expect(a.hint(), isFalse);
      expect(a.hint(), isTrue);
      expect(a.solved, 1);
      expect(a.points, 5);
    });

    test('words grow longer every few solves', () {
      final a = Anagram(isWord: (w) => false, rng: Random(5));
      expect(a.word.length, 3);
      for (var i = 0; i < Anagram.perLength; i++) {
        solve(a);
        a.next();
      }
      expect(a.word.length, 4);
    });
  });

  testWithGame<AnagramGame>('anagram: solving adds time and score; the clock ends it', () => AnagramGame(rng: Random(6), dictionary: Dictionary(const [])), (game) async {
    draw(game);
    final before = game.timeLeft;
    solve(game.anagram);
    // Solved through the logic directly; tap a tile path too.
    game.anagram.placed.clear();
    final a = game.anagram;
    final used = <int>{};
    for (final ch in a.word.split('')) {
      final i = [for (var j = 0; j < a.tiles.length; j++) j].firstWhere((j) => a.tiles[j] == ch && !used.contains(j));
      used.add(i);
      game.tapTile(i);
    }
    expect(game.score.value, greaterThan(0));
    expect(game.timeLeft, greaterThan(before));
    draw(game);
    game.pressButton(3); // Skip.
    game.update(1);
    for (var b = 0; b < 3; b++) {
      game.pressButton(b);
    }
    draw(game);
    for (var i = 0; i < 60 * 90 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
  });

  group('Typing Race', () {
    test('race texts only use keys on the keyboard', () {
      const k = LetterKeyboard(top: 0, spaceBar: true);
      for (final band in raceTexts) {
        for (final t in band) {
          for (final c in t.split('')) {
            expect(k.keys.contains(c), isTrue, reason: '"$c" in "$t"');
          }
        }
      }
      expect(k.hit(k.rectOf(spaceKey)!.center), spaceKey);
    });

    test('typing moves you; wrong keys do not; nothing before the green light', () {
      final r = TypingRace(rng: Random(7));
      expect(r.type(r.nextChar), isFalse);
      r.update(TypingRace.countdown);
      expect(r.started, isTrue);
      final first = r.nextChar;
      expect(r.type(first == 'z' ? 'q' : 'z'), isFalse);
      expect(r.mistakes, 1);
      expect(r.type(first), isTrue);
      expect(r.you.progress, closeTo(1 / r.text.length, 1e-9));
    });

    test('a fast typist wins; a slow one comes last', () {
      final fast = TypingRace(rng: Random(8))..update(TypingRace.countdown);
      while (!fast.youFinished) {
        fast.update(0.05);
        fast.type(fast.nextChar);
      }
      expect(fast.place, 1);
      expect(fast.points, greaterThan(300));

      final slow = TypingRace(rng: Random(9))..update(TypingRace.countdown);
      while (!slow.over) {
        slow.update(0.5);
      }
      expect(slow.place, 4);
    });

    test('later races have faster cars and longer sentences', () {
      final r1 = TypingRace(rng: Random(10));
      final r6 = TypingRace(rng: Random(10), race: 6);
      expect(r6.cars[3].wpm, greaterThan(r1.cars[3].wpm));
      expect(r6.text.length, greaterThan(r1.text.length));
    });
  });

  testWithGame<TypingRaceGame>('typing race: win a race, move on, then lose by standing still', () => TypingRaceGame(rng: Random(11)), (game) async {
    draw(game);
    game.update(TypingRace.countdown + 0.1);
    while (!game.race.youFinished) {
      game.typeChar(game.race.nextChar);
      game.update(0.05);
    }
    draw(game);
    expect(game.racesWon, 1);
    game.update(TypingRaceGame.resultTime + 0.1);
    expect(game.race.race, 2);
    for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
  });
}
