import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/word_chain/chain_logic.dart';
import 'package:minigame/games/word_chain/word_chain_game.dart';
import 'package:minigame/games/word_guess/guess_logic.dart';
import 'package:minigame/games/word_guess/word_guess_game.dart';
import 'package:minigame/games/word_rain/rain_logic.dart';
import 'package:minigame/games/word_rain/word_rain_game.dart';
import 'package:minigame/games/zombie_typer/zombie_logic.dart';
import 'package:minigame/games/zombie_typer/zombie_typer_game.dart';
import 'package:minigame/shared/common_words.dart';
import 'package:minigame/shared/dictionary.dart';
import 'package:minigame/shared/letter_keyboard.dart';
import 'package:minigame/shared/target_typer.dart';

class Word with Typeable {
  Word(this.word, this.urgent);
  @override
  final String word;
  final double urgent;
}

final Dictionary small = Dictionary(const ['crane', 'stare', 'jump', 'bake', 'stop', 'cry', 'happy', 'quick']);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Shared', () {
    test('common words are clean and cover every letter', () {
      for (final w in commonWords) {
        expect(RegExp(r'^[a-z]{3,}$').hasMatch(w), isTrue, reason: w);
      }
      for (final l in 'abcdefghijklmnopqrstuvwyz'.split('')) {
        expect(commonWordsFor(l), isNotEmpty, reason: l);
      }
      expect(WordGuess.answers.length, greaterThan(80));
    });

    test('dictionary accepts real words and common endings, not junk', () {
      for (final w in ['crane', 'cranes', 'jumped', 'jumping', 'baked', 'baking', 'stopped', 'cried', 'happier', 'quickly', 'boxes', 'cherries']) {
        expect(small.contains(w), isTrue, reason: w);
      }
      for (final w in ['xqzzy', 'aaaaa', 'cranz']) {
        expect(small.contains(w), isFalse, reason: w);
      }
    });

    test('the bundled word list loads', () async {
      final d = await Dictionary.load();
      expect(d.length, greaterThan(100000));
      expect(d.contains('elephants'), isTrue);
      expect(d.contains('qwzx'), isFalse);
    });

    test('target typer locks the most urgent match and finishes it', () {
      final near = Word('cat', 0.9);
      final far = Word('cow', 0.1);
      final other = Word('dog', 0.5);
      final t = TargetTyper<Word>(urgency: (w) => w.urgent);
      final all = [near, far, other];
      expect(t.type(all, 'c'), (TypeHit.progress, near));
      expect(t.type(all, 'o').$1, TypeHit.miss); // Locked on cat.
      expect(t.type(all, 'a').$1, TypeHit.progress);
      expect(t.type(all, 't'), (TypeHit.done, near));
      expect(t.locked, isNull);
      expect(t.type(all, 'x').$1, TypeHit.miss);
      expect(t.misses, 2);
    });

    test('keyboard keys are hit where they are drawn', () {
      const k = LetterKeyboard(top: 100, actionKeys: true);
      for (final key in k.keys) {
        expect(k.hit(k.rectOf(key)!.center), key);
        expect(k.rectOf(key)!.left, greaterThan(-210));
        expect(k.rectOf(key)!.right, lessThan(210));
      }
      expect(k.hit(const Offset(0, 0)), isNull);
    });
  });

  group('Zombie Typer', () {
    test('typing a zombie word stops it; reaching the fence costs a heart', () {
      final zt = ZombieTyper(rng: Random(1));
      zt.update(ZombieTyper.breakTime);
      final z = zt.spawn();
      for (final c in z.word.split('')) {
        zt.type(c);
      }
      expect(zt.zombies, isEmpty);
      expect(zt.stopped, 1);
      final z2 = zt.spawn()..progress = 0.999;
      zt.update(0.1);
      expect(zt.zombies.contains(z2), isFalse);
      expect(zt.hearts, ZombieTyper.startHearts - 1);
    });

    test('zombies on screen never share a first letter', () {
      final zt = ZombieTyper(rng: Random(2));
      for (var i = 0; i < 8; i++) {
        zt.spawn();
      }
      final firsts = zt.zombies.map((z) => z.word[0]).toList();
      expect(firsts.toSet().length, firsts.length);
    });

    test('clearing a wave starts a bigger one', () {
      final zt = ZombieTyper(rng: Random(3));
      zt.update(ZombieTyper.breakTime);
      final size = zt.waveSize;
      var cleared = false;
      for (var i = 0; i < 60 * 60 && !cleared; i++) {
        cleared = zt.update(1 / 60).$2;
        for (final z in [...zt.zombies]) {
          for (final c in z.word.split('')) {
            zt.type(c);
          }
        }
      }
      expect(cleared, isTrue);
      expect(zt.wave, 2);
      expect(zt.waveSize, greaterThan(size));
      expect(zt.hearts, ZombieTyper.startHearts);
    });
  });

  testWithGame<ZombieTyperGame>('zombie typer ends when three zombies get through', () => ZombieTyperGame(rng: Random(4)), (game) async {
    for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.zt.hearts, 0);
  });

  group('Word Rain', () {
    test('popping, freezing and sunshine', () {
      final r = WordRain(rng: Random(5));
      final a = r.spawn(kind: DropKind.rain);
      final ice = r.spawn(kind: DropKind.ice);
      for (final c in ice.word.split('')) {
        r.type(c);
      }
      expect(r.frozen, WordRain.freezeTime);
      final fall = a.fall;
      r.update(1);
      expect(a.fall, fall); // Frozen.
      r.spawn();
      final sun = r.spawn(kind: DropKind.sun);
      final (_, _, gone) = (() {
        (TypeHit, RainDrop?, List<RainDrop>) last = (TypeHit.miss, null, const []);
        for (final c in sun.word.split('')) {
          last = r.type(c);
        }
        return last;
      })();
      expect(gone.length, 3);
      expect(r.drops, isEmpty);
      expect(r.popped, 4);
    });

    test('five landed drops end the game', () {
      final r = WordRain(rng: Random(6));
      for (var i = 0; i < 60 * 120 && !r.over; i++) {
        r.update(1 / 60);
      }
      expect(r.over, isTrue);
      expect(r.landed, WordRain.bucketSize);
    });
  });

  testWithGame<WordRainGame>('word rain: typing pops a drop and scores', () => WordRainGame(rng: Random(7)), (game) async {
    final d = game.rain.spawn(kind: DropKind.rain);
    for (final c in d.word.split('')) {
      game.typeLetter(c);
    }
    expect(game.rain.popped, 1);
    expect(game.score.value, WordRain.pointsFor(d));
  });

  group('Word Guess', () {
    test('marks handle repeated letters', () {
      const c = Mark.correct, p = Mark.present, a = Mark.absent;
      expect(markGuess('crane', 'crane'), [c, c, c, c, c]);
      expect(markGuess('stare', 'crane'), [a, a, c, p, c]);
      expect(markGuess('apple', 'paper'), [p, p, c, a, p]);
      expect(markGuess('eerie', 'there'), [p, a, p, a, c]);
    });

    test('guesses must be 5-letter words; solving scores more for fewer tries', () {
      final wg = WordGuess(isWord: small.contains, answer: 'crane');
      for (final ch in 'cran'.split('')) {
        wg.typeLetter(ch);
      }
      expect(wg.submit(), GuessResult.tooShort);
      wg
        ..backspace()
        ..typeLetter('n')
        ..typeLetter('z');
      expect(wg.submit(), GuessResult.notAWord);
      wg.current = 'stare';
      expect(wg.submit(), GuessResult.ok);
      expect(wg.keyMark('a'), Mark.correct);
      expect(wg.keyMark('s'), Mark.absent);
      wg.current = 'crane';
      expect(wg.submit(), GuessResult.solved);
      expect(wg.points, 100);
    });

    test('six wrong guesses fail the word', () {
      final wg = WordGuess(isWord: small.contains, answer: 'crane');
      GuessResult r = GuessResult.ok;
      for (var i = 0; i < WordGuess.tries; i++) {
        wg.current = 'stare';
        r = wg.submit();
      }
      expect(r, GuessResult.failed);
      expect(wg.finished, isTrue);
      expect(wg.streak, 0);
    });
  });

  testWithGame<WordGuessGame>('word guess: solve one, then miss three to end', () => WordGuessGame(rng: Random(8), dictionary: small), (game) async {
    void typeWord(String w) {
      for (final c in w.split('')) {
        game.press(c);
      }
      game.press(enterKey);
      game.update(1);
    }

    typeWord(game.wg.answer);
    expect(game.wg.solved, 1);
    expect(game.score.value, greaterThan(0));
    game.update(3);
    for (var word = 0; word < 3; word++) {
      final wrong = game.wg.answer == 'crane' ? 'stare' : 'crane';
      for (var i = 0; i < WordGuess.tries; i++) {
        typeWord(wrong);
      }
      game.update(3);
    }
    expect(game.hearts, 0);
    expect(game.isGameOver.value, isTrue);
  });

  group('Word Chain', () {
    test('words must chain, be real, long enough and new', () {
      final wc = WordChain(isWord: small.contains, rng: Random(9))..letter = 'c';
      expect(wc.play('cr'), ChainResult.tooShort);
      expect(wc.play('jump'), ChainResult.wrongLetter);
      expect(wc.play('cxzq'), ChainResult.notAWord);
      expect(wc.play('crane'), ChainResult.ok);
      expect(wc.letter, 'e');
      expect(wc.turn, 1);
      wc.letter = 'c';
      expect(wc.play('crane'), ChainResult.used);
    });

    test('failing costs a heart and gives the other player a fresh letter', () {
      final wc = WordChain(isWord: small.contains, rng: Random(10));
      for (var i = 0; i < WordChain.startHearts; i++) {
        wc
          ..turn = 0
          ..fail();
      }
      expect(wc.over, isTrue);
      expect(wc.winner, 1);
      expect(WordChain.startLetters.contains(wc.letter), isTrue);
    });

    test('the computer plays real, unused words with the right letter', () {
      final wc = WordChain(isWord: (w) => commonWords.contains(w), rng: Random(11));
      for (var i = 0; i < 200; i++) {
        wc.letter = 'abcdefghlmnprstw'[i % 16];
        final w = wc.botPick();
        if (w == null) continue;
        expect(w.startsWith(wc.letter), isTrue);
        expect(wc.used.contains(w), isFalse);
        wc.used.add(w);
      }
    });
  });

  testWithGame<WordChainGame>('word chain: your word passes the turn; the computer answers or gets stuck', () => WordChainGame(rng: Random(12), dictionary: Dictionary(const [])), (game) async {
    final letter = game.wc.letter;
    final word = commonWordsFor(letter).first;
    for (final c in word.substring(1).split('')) {
      game.press(c);
    }
    game.press(enterKey);
    expect(game.wc.chain.single.word, word);
    expect(game.score.value, WordChain.pointsFor(word));
    expect(game.phase, ChainPhase.botThinking);
    for (var i = 0; i < 60 * 6 && game.phase != ChainPhase.you; i++) {
      game.update(1 / 60);
    }
    expect(game.phase, ChainPhase.you);
    expect(game.wc.chain.length == 2 || game.wc.hearts[1] == WordChain.startHearts - 1, isTrue);
    // Stand still: time runs out three times and you lose.
    for (var i = 0; i < 60 * 200 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
  });

  group('Drawing', () {
    void draw(FlameGame g) {
      final rec = PictureRecorder();
      g.render(Canvas(rec));
      rec.endRecording();
    }

    testWithGame<ZombieTyperGame>('zombie typer draws', () => ZombieTyperGame(rng: Random(20)), (g) async {
      draw(g);
      g.update(ZombieTyper.breakTime + 0.1);
      for (final k in ZombieKind.values) {
        g.zt.zombies.add(Zombie('apple', k, 0.2, 0.1)..progress = 0.5);
      }
      g.typeLetter('a');
      g.update(0.05);
      draw(g);
    });

    testWithGame<WordRainGame>('word rain draws', () => WordRainGame(rng: Random(21)), (g) async {
      for (final k in DropKind.values) {
        g.rain.spawn(kind: k);
      }
      g.typeLetter(g.rain.drops.first.word[0]);
      g.update(0.1);
      draw(g);
    });

    testWithGame<WordGuessGame>('word guess draws while flipping', () => WordGuessGame(rng: Random(22), dictionary: small), (g) async {
      for (final c in 'crane'.split('')) {
        g.press(c);
      }
      g.press(enterKey);
      for (var i = 0; i < 10; i++) {
        g.update(0.05);
        draw(g);
      }
    });

    testWithGame<WordChainGame>('word chain draws every phase', () => WordChainGame(rng: Random(23), dictionary: Dictionary(const [])), (g) async {
      draw(g);
      for (final c in commonWordsFor(g.wc.letter).first.substring(1).split('')) {
        g.press(c);
      }
      g.press(enterKey);
      for (var i = 0; i < 60 * 30; i++) {
        g.update(1 / 60);
        if (i % 10 == 0) draw(g);
      }
    });
  });
}
