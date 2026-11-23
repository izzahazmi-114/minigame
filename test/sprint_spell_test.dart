import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/math_sprint/math_sprint_game.dart';
import 'package:minigame/games/math_sprint/sprint_logic.dart';
import 'package:minigame/games/spell_it/spell_it_game.dart';
import 'package:minigame/games/spell_it/spell_logic.dart';
import 'package:minigame/games/spell_it/spell_words.dart';

void step<T extends FlameGame>(T g, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    g.update(1 / 60);
  }
}

/// Types [n] as digits into the sprint game.
void answer(MathSprintGame g, String digits) {
  for (final c in digits.split('')) {
    g.pressKey(c);
  }
}

/// The right answer with its last digit changed: same length, but wrong.
String wrongAnswer(int n) {
  final s = '$n';
  return '${s.substring(0, s.length - 1)}${(int.parse(s[s.length - 1]) + 1) % 10}';
}

void main() {
  group('Math Sprint rules', () {
    test('questions are fair at every level', () {
      final s = MathSprint(rng: Random(1));
      for (var level = 1; level <= MathSprint.maxLevel; level++) {
        for (var i = 0; i < 300; i++) {
          final q = s.make(level);
          expect(q.answer, greaterThanOrEqualTo(0), reason: '$q');
          if (q.op == SprintOp.div) expect(q.a % q.b, 0, reason: '$q');
          if (level == 1) expect(q.op, SprintOp.add);
          if (level < 3) expect(q.op == SprintOp.mul || q.op == SprintOp.div, isFalse);
        }
      }
    });

    test('answers are checked once they have enough digits', () {
      final s = MathSprint(rng: Random(2));
      final want = '${s.question.answer}';
      for (var i = 0; i < want.length - 1; i++) {
        expect(s.type(int.parse(want[i])), SprintResult.typing);
      }
      expect(s.type(int.parse(want[want.length - 1])), SprintResult.correct);
      expect(s.streak, 1);
      s.next();
      final wrongDigit = (s.question.answer % 10 + 1) % 10;
      final digits = '${s.question.answer}'.length;
      SprintResult r = SprintResult.typing;
      for (var i = 0; i < digits; i++) {
        r = s.type(i == digits - 1 ? wrongDigit : int.parse('${s.question.answer}'[i]));
      }
      expect(r, SprintResult.wrong);
      expect(s.streak, 0);
      expect(s.bestStreak, 1);
    });

    test('level goes up every 5 right answers', () {
      final s = MathSprint(rng: Random(3));
      for (var i = 0; i < 12; i++) {
        for (final c in '${s.question.answer}'.split('')) {
          s.type(int.parse(c));
        }
        s.next();
      }
      expect(s.level, 3);
    });
  });

  testWithGame<MathSprintGame>('right answers score, wrong ones cost time, and the clock ends it', () => MathSprintGame(rng: Random(4)), (game) async {
    answer(game, '${game.sprint.question.answer}');
    expect(game.score.value, 10);
    step(game, 0.5);
    expect(game.flash, isNull);
    final before = game.timeLeft;
    answer(game, wrongAnswer(game.sprint.question.answer));
    expect(game.flash, SprintResult.wrong);
    expect(game.timeLeft, closeTo(before - MathSprintGame.wrongCost, 0.01));
    step(game, 61);
    expect(game.isGameOver.value, isTrue);
    expect(game.sprint.correct, 1);
  });

  group('Spell It rules', () {
    test('every word has a picture and only letters', () {
      for (final w in [...englishWords, ...malayWords]) {
        expect(w.emoji, isNotEmpty);
        expect(RegExp(r'^[a-z]{3,}$').hasMatch(w.word), isTrue, reason: w.word);
      }
      expect({for (final w in englishWords) w.word}.length, englishWords.length);
      expect({for (final w in malayWords) w.word}.length, malayWords.length);
    });

    test('wrong letters count as mistakes but do not fill in', () {
      final r = SpellRound(const SpellWord('cat', '🐱'));
      expect(r.type('x'), SpellResult.wrong);
      expect(r.filled, 0);
      expect(r.type('C'), SpellResult.right);
      expect(r.type('a'), SpellResult.right);
      expect(r.type('t'), SpellResult.done);
      expect(r.mistakes, 1);
      expect(r.points, 30);
    });

    test('perfect words earn a bonus and hints cost points', () {
      final perfect = SpellRound(const SpellWord('fish', '🐟'));
      for (final c in 'fish'.split('')) {
        perfect.type(c);
      }
      expect(perfect.points, 60);
      final hinted = SpellRound(const SpellWord('fish', '🐟'))..hint();
      for (final c in 'ish'.split('')) {
        hinted.type(c);
      }
      expect(hinted.points, 32);
    });

    test('words get longer and do not repeat', () {
      final s = SpellIt(SpellLanguage.english, rng: Random(5));
      final seen = <String>{};
      for (var i = 0; i < 15; i++) {
        expect(seen.add(s.round.answer), isTrue);
        expect(SpellIt.tierOf(s.round.answer), s.tier);
        s
          ..finish()
          ..next();
      }
      expect(s.tier, 4);
    });
  });

  testWithGame<SpellItGame>('pick a language, spell words with taps on the keyboard, and run out of time', () => SpellItGame(rng: Random(6)), (game) async {
    expect(game.spell, isNull);
    game.typeLetter('a'); // Nothing happens on the menu.
    game.start(SpellLanguage.malay);
    final word = game.spell!.round.answer;
    expect(malayWords.any((w) => w.word == word), isTrue);
    for (final c in word.split('')) {
      game.typeLetter(c);
    }
    expect(game.spell!.wordsDone, 1);
    expect(game.score.value, greaterThan(0));
    step(game, 1);
    expect(game.spell!.round.answer, isNot(word));
    game.skip();
    step(game, 100);
    expect(game.isGameOver.value, isTrue);
    game.restart();
    expect(game.spell?.language, SpellLanguage.malay);
  });
}
