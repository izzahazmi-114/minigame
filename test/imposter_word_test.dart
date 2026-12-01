import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/imposter_word/imposter_play.dart';
import 'package:minigame/games/imposter_word/imposter_reveal.dart';
import 'package:minigame/games/imposter_word/imposter_screen.dart';
import 'package:minigame/games/imposter_word/imposter_setup.dart';
import 'package:minigame/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/imposter_word/imposter_logic.dart';
import 'package:minigame/games/imposter_word/imposter_words.dart';

void main() {
  group('Imposter Word pairs', () {
    test('every pack has 15 distinct pairs per language', () {
      for (final lang in WordLang.values) {
        for (final pack in Pack.values) {
          final pairs = wordPairs[lang]![pack]!;
          expect(pairs.length, 15, reason: '$lang $pack');
          for (final p in pairs) {
            expect(p.a.trim(), isNotEmpty);
            expect(p.b.trim(), isNotEmpty);
            expect(p.a.toLowerCase() == p.b.toLowerCase(), isFalse, reason: '${p.a}/${p.b}');
          }
          expect(pairs.map((p) => p.a.toLowerCase()).toSet().length, 15, reason: '$lang $pack');
        }
      }
    });

    test('no pair is two names for the same thing', () {
      const synonyms = [
        {'rama-rama', 'kupu-kupu'},
      ];
      for (final lang in WordLang.values) {
        for (final pack in Pack.values) {
          for (final p in wordPairs[lang]![pack]!) {
            expect(synonyms.any((x) => x.containsAll([p.a.toLowerCase(), p.b.toLowerCase()])), isFalse, reason: '$p');
          }
        }
      }
    });

    test('the deck does not repeat until the packs run out', () {
      final deck = PairDeck(rng: Random(1));
      final seen = {for (var i = 0; i < 15; i++) deck.next(LangChoice.english, {Pack.food})};
      expect(seen.length, 15);
      expect(wordPairs[WordLang.english]![Pack.food], containsAll(seen));
      deck.next(LangChoice.english, {Pack.food});
    });

    test('mixed draws from both languages', () {
      final deck = PairDeck(rng: Random(2));
      final all = {...wordPairs[WordLang.english]![Pack.raya]!, ...wordPairs[WordLang.malay]![Pack.raya]!};
      final got = {for (var i = 0; i < all.length; i++) deck.next(LangChoice.mixed, {Pack.raya})};
      expect(got, all);
      expect(got, containsAll(wordPairs[WordLang.malay]![Pack.raya]!));
    });
  });

  group('Imposter Word engine', () {
    const names = ['A', 'B', 'C', 'D', 'E'];
    const five = [IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian, IRole.blank];
    ImposterGame game({List<String> n = names, List<IRole> roles = five, int seed = 0}) => ImposterGame.dealt(
      n,
      roles,
      civilianWord: 'Nasi Lemak',
      imposterWord: 'Nasi Kerabu',
      rng: Random(seed),
    );
    void clues(ImposterGame g) {
      while (g.phase == IPhase.clues) {
        g.nextClue();
      }
      g.startVote();
    }

    test('setup problems are explained', () {
      expect(IpSetup().problem(3), isNull);
      expect(IpSetup().problem(2), isNotNull);
      expect(IpSetup().problem(11), isNotNull);
      expect((IpSetup()..blank = true).problem(4), isNotNull);
      expect((IpSetup()..blank = true).problem(5), isNull);
      expect((IpSetup()..imposters = 2).problem(6), isNotNull);
      expect(
        (IpSetup()
              ..imposters = 2
              ..blank = true)
            .problem(7),
        isNull,
      );
      expect((IpSetup()..packs = {}).problem(5), isNotNull);
      expect([3, 6, 7, 10].map(defaultImposters), [1, 1, 2, 2]);
      expect([3, 6, 7, 10].map(maxImposters), [1, 1, 2, 2]);
    });

    test('the deal gives the imposter the other word and the Blank none', () {
      for (var seed = 0; seed < 10; seed++) {
        final g = ImposterGame(
          names: const ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
          setup: IpSetup()
            ..imposters = 2
            ..blank = true,
          pair: const WordPair('Kucing', 'Harimau'),
          rng: Random(seed),
        );
        expect({g.civilianWord, g.imposterWord}, {'Kucing', 'Harimau'});
        final imps = [for (var i = 0; i < 7; i++) if (g.players[i].role == IRole.imposter) i];
        final blanks = [for (var i = 0; i < 7; i++) if (g.players[i].role == IRole.blank) i];
        expect(imps.length, 2);
        expect(blanks.length, 1);
        for (var i = 0; i < 7; i++) {
          final want = switch (g.players[i].role) {
            IRole.imposter => g.imposterWord,
            IRole.blank => null,
            IRole.civilian => g.civilianWord,
          };
          expect(g.wordOf(i), want);
        }
      }
    });

    test('clue order starts with a living non-Blank and goes round', () {
      for (var seed = 0; seed < 20; seed++) {
        final g = game(seed: seed);
        final o = g.clueOrder;
        expect(o.toSet(), {0, 1, 2, 3, 4});
        expect(o.length, 5);
        expect(o.first, isNot(4));
        for (var i = 1; i < o.length; i++) {
          expect(o[i], (o[i - 1] + 1) % 5);
        }
        expect(g.clueSeat, o.first);
      }
    });

    test('a round goes clues, discuss, vote', () {
      final g = game();
      expect(g.phase, IPhase.clues);
      expect(g.round, 1);
      for (var i = 0; i < 5; i++) {
        expect(g.phase, IPhase.clues);
        g.nextClue();
      }
      expect(g.phase, IPhase.discuss);
      g.startVote();
      expect(g.phase, IPhase.vote);
    });

    test('a tie starts the next round with nobody out', () {
      final g = game();
      clues(g);
      g.vote(null);
      expect(g.round, 2);
      expect(g.phase, IPhase.clues);
      expect(g.living.length, 5);
      expect(g.clueIndex, 0);
    });

    test('votes outside the vote step are ignored', () {
      final g = game(roles: const [IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian, IRole.civilian]);
      g.vote(1);
      expect(g.players[1].alive, isTrue);
      expect(g.phase, IPhase.clues);
      clues(g);
      g.vote(1);
      g.vote(2);
      expect(g.players[1].alive, isFalse);
      expect(g.players[2].alive, isTrue);
      expect(g.lastOut, 1);
      expect(g.phase, IPhase.votedOut);
      g.continueAfterVote();
      clues(g);
      expect(g.clueOrder, isNot(contains(1)));
      g.vote(1);
      expect(g.phase, IPhase.vote);
    });

    test('voting out every imposter and the Blank wins for civilians', () {
      final g = game();
      clues(g);
      g.vote(0);
      g.continueAfterVote();
      expect(g.winner, isNull);
      expect(g.points(), isEmpty);
      clues(g);
      g.vote(4);
      g.continueAfterVote();
      expect(g.phase, IPhase.blankGuess);
      g.blankGuess(false);
      expect(g.winner, IWinner.civilians);
      expect(g.phase, IPhase.over);
      expect(g.points(), {1: 1, 2: 1, 3: 1});
    });

    test('a Blank who guesses right wins alone', () {
      final g = game();
      clues(g);
      g.vote(4);
      g.continueAfterVote();
      expect(g.phase, IPhase.blankGuess);
      g.blankGuess(true);
      expect(g.winner, IWinner.blank);
      expect(g.phase, IPhase.over);
      expect(g.points(), {4: 2});
    });

    test('a Blank who guesses wrong lets the game go on', () {
      final g = game();
      clues(g);
      g.vote(4);
      g.continueAfterVote();
      g.blankGuess(false);
      expect(g.winner, isNull);
      expect(g.phase, IPhase.clues);
      expect(g.round, 2);
    });

    test('imposters win when civilians are no more than them', () {
      final g = game(n: const ['A', 'B', 'C'], roles: const [IRole.imposter, IRole.civilian, IRole.civilian]);
      clues(g);
      g.vote(1);
      g.continueAfterVote();
      expect(g.winner, IWinner.imposters);
      expect(g.phase, IPhase.over);
      expect(g.points(), {0: 2});
    });

    test('a living Blank shares the imposters win', () {
      final g = game();
      clues(g);
      g.vote(1);
      g.continueAfterVote();
      expect(g.winner, IWinner.imposters);
      expect(g.points(), {0: 2, 4: 2});
    });
  });

  group('Imposter Word setup', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    /// The setup page's own scroll area (not the name box's).
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

    Future<void> addName(WidgetTester t, String name) async {
      if (find.byKey(const Key('iw_name_field')).hitTestable().evaluate().isEmpty) {
        await t.fling(pageList, const Offset(0, 3000), 3000);
        await t.pump(const Duration(seconds: 1));
      }
      await t.enterText(find.byKey(const Key('iw_name_field')), name);
      await t.tap(find.byKey(const Key('iw_add')));
      await t.pump();
    }

    Future<void> pumpScreen(WidgetTester t) async {
      await t.pumpWidget(const MaterialApp(home: ImposterWordScreen()));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      await t.scrollUntilVisible(find.byKey(Key(key)), 300, scrollable: pageList);
      await t.ensureVisible(find.byKey(Key(key)));
      await t.pump();
      await t.tap(find.byKey(Key(key)));
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('setup needs 3 to 10 unique names', (t) async {
      await pumpScreen(t);
      await addName(t, 'Ali');
      await addName(t, 'Bob');
      await tapKey(t, 'iw_start');
      expect(find.byKey(const Key('iw_problem')), findsOneWidget);
      expect(find.text('Pass the phone to Ali'), findsNothing);

      await addName(t, '  ');
      expect(find.text('2 players'), findsOneWidget);
      await addName(t, ' ali ');
      expect(find.text('2 players'), findsOneWidget);
      expect(find.byKey(const Key('iw_name_problem')), findsOneWidget);

      await addName(t, 'Cai');
      expect(find.text('3 players'), findsOneWidget);
      await tapKey(t, 'iw_start');
      expect(find.text('Pass the phone to Ali'), findsOneWidget);
    });

    testWidgets('names are remembered', (t) async {
      await pumpScreen(t);
      for (final n in ['Ali', 'Bob', 'Cai', 'Dee']) {
        await addName(t, n);
      }
      await t.tap(find.byKey(const Key('iw_remove_3')));
      await t.pump();
      await tapKey(t, 'iw_start');
      await t.pumpWidget(Container());
      await pumpScreen(t);
      expect(find.text('Ali'), findsOneWidget);
      expect(find.text('Cai'), findsOneWidget);
      expect(find.text('Dee'), findsNothing);
    });

    testWidgets('the imposter count follows the group size', (t) async {
      await pumpScreen(t);
      for (final n in ['A1', 'B2', 'C3', 'D4', 'E5', 'F6']) {
        await addName(t, n);
      }
      await t.scrollUntilVisible(find.byKey(const Key('iw_blank_toggle')), 300, scrollable: pageList);
      expect(find.byKey(const Key('iw_imp_minus')), findsNothing, reason: 'only from 7 players');
      await addName(t, 'G7');
      await t.scrollUntilVisible(find.byKey(const Key('iw_imp_minus')), 300, scrollable: pageList);
      expect(find.text('2 imposters'), findsOneWidget);
      await tapKey(t, 'iw_imp_minus');
      expect(find.text('1 imposter'), findsOneWidget);
      await addName(t, 'H8');
      await t.scrollUntilVisible(find.byKey(const Key('iw_imp_minus')), 300, scrollable: pageList);
      expect(find.text('1 imposter'), findsOneWidget, reason: 'the group chose');
      await tapKey(t, 'iw_imp_plus');
      expect(find.text('2 imposters'), findsOneWidget);

      await t.fling(pageList, const Offset(0, 3000), 3000);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('iw_remove_7')));
      await t.pump();
      await t.tap(find.byKey(const Key('iw_remove_6')));
      await t.pump();
      await t.scrollUntilVisible(find.byKey(const Key('iw_blank_toggle')), 300, scrollable: pageList);
      expect(find.byKey(const Key('iw_imp_minus')), findsNothing);
      await tapKey(t, 'iw_start');
      expect(find.byKey(const Key('iw_problem')), findsNothing);
      expect(find.text('Pass the phone to A1'), findsOneWidget);
    });

    testWidgets('the Blank needs 5 players', (t) async {
      await pumpScreen(t);
      for (final n in ['A1', 'B2', 'C3', 'D4']) {
        await addName(t, n);
      }
      await t.scrollUntilVisible(find.byKey(const Key('iw_blank_toggle')), 300, scrollable: pageList);
      expect(t.widget<SwitchListTile>(find.byKey(const Key('iw_blank_toggle'))).onChanged, isNull);
      await addName(t, 'E5');
      await t.scrollUntilVisible(find.byKey(const Key('iw_blank_toggle')), 300, scrollable: pageList);
      expect(t.widget<SwitchListTile>(find.byKey(const Key('iw_blank_toggle'))).onChanged, isNotNull);
      await t.ensureVisible(find.byKey(const Key('iw_blank_toggle')));
      await t.pump();
      await t.tap(find.byKey(const Key('iw_blank_toggle')));
      await t.pump();
      expect(t.widget<SwitchListTile>(find.byKey(const Key('iw_blank_toggle'))).value, isTrue);

      await t.fling(pageList, const Offset(0, 3000), 3000);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('iw_remove_4')));
      await t.pump();
      await t.scrollUntilVisible(find.byKey(const Key('iw_blank_toggle')), 300, scrollable: pageList);
      expect(t.widget<SwitchListTile>(find.byKey(const Key('iw_blank_toggle'))).value, isFalse);
    });

    testWidgets('new players keep the last choices', (t) async {
      SharedPreferences.setMockInitialValues({
        'imposter_word_names': ['A1', 'B2', 'C3', 'D4', 'E5', 'F6', 'G7'],
      });
      final setup = IpSetup()
        ..blank = true
        ..imposters = 1;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: ImposterSetup(onStart: (_, _) {}, setup: setup))));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('7 players'), findsOneWidget);
      expect(setup.blank, isTrue);
      expect(setup.imposters, 1);
    });

    testWidgets('Imposter knows is off until switched on', (t) async {
      final setup = IpSetup();
      expect(setup.imposterKnows, isFalse);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: ImposterSetup(onStart: (_, _) {}, setup: setup))));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.byKey(const Key('iw_knows_toggle')), 300, scrollable: pageList);
      await t.ensureVisible(find.byKey(const Key('iw_knows_toggle')));
      await t.pump();
      expect(t.widget<SwitchListTile>(find.byKey(const Key('iw_knows_toggle'))).value, isFalse);
      await t.tap(find.byKey(const Key('iw_knows_toggle')));
      await t.pump();
      expect(setup.imposterKnows, isTrue);
    });

    testWidgets('the Friends tab lists Imposter Word', (t) async {
      await t.pumpWidget(const MiniGamesApp());
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Friends'));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Imposter Word'), findsOneWidget);
    });
  });

  group('Imposter Word reveal', () {
    Future<void> hold(WidgetTester t, void Function() whileHeld) async {
      final gesture = await t.startGesture(t.getCenter(find.byKey(const Key('iw_hold'))));
      await t.pump();
      whileHeld();
      await gesture.up();
      await t.pump();
    }

    testWidgets('each player sees their word only while holding', (t) async {
      final g = ImposterGame.dealt(
        const ['A', 'B', 'C', 'D', 'E'],
        const [IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian, IRole.blank],
        civilianWord: 'Nasi Lemak',
        imposterWord: 'Nasi Kerabu',
      );
      var done = false;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: ImposterReveal(game: g, onDone: () => done = true))));
      await t.pump();

      expect(find.text('Pass the phone to A'), findsOneWidget);
      expect(find.text('Nasi Kerabu'), findsNothing);
      await t.tap(find.byKey(const Key('iw_im')));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('Nasi Kerabu'), findsNothing);
      expect(find.byKey(const Key('iw_got_it')), findsNothing, reason: 'look first');
      await hold(t, () {
        expect(find.text('Nasi Kerabu'), findsOneWidget);
        expect(find.textContaining('Imposter'), findsNothing, reason: 'the imposter is not told');
        expect(find.byKey(const Key('iw_art_imposter')), findsNothing, reason: 'no role art on the word card');
      });
      expect(find.text('Nasi Kerabu'), findsNothing, reason: 'hidden again after letting go');
      await t.tap(find.byKey(const Key('iw_got_it')));
      await t.pump(const Duration(milliseconds: 500));

      for (final (name, word) in [('B', 'Nasi Lemak'), ('C', 'Nasi Lemak'), ('D', 'Nasi Lemak'), ('E', 'You have no word')]) {
        expect(find.text('Pass the phone to $name'), findsOneWidget);
        await t.tap(find.byKey(const Key('iw_im')));
        await t.pump(const Duration(milliseconds: 500));
        await hold(t, () {
          expect(find.text(word), findsOneWidget);
          expect(find.byKey(const Key('iw_art_blank')), name == 'E' ? findsOneWidget : findsNothing);
        });
        await t.tap(find.byKey(const Key('iw_got_it')));
        await t.pump(const Duration(milliseconds: 500));
      }
      expect(done, isFalse);
      await t.tap(find.byKey(const Key('iw_to_middle')));
      expect(done, isTrue);
    });
  
    testWidgets('with Imposter knows on, players see their role card with their word', (t) async {
      final g = ImposterGame.dealt(
        const ['A', 'B', 'C'],
        const [IRole.imposter, IRole.civilian, IRole.civilian],
        civilianWord: 'Nasi Lemak',
        imposterWord: 'Nasi Kerabu',
      );
      await t.pumpWidget(MaterialApp(home: Scaffold(body: ImposterReveal(game: g, showRoles: true, onDone: () {}))));
      await t.tap(find.byKey(const Key('iw_im')));
      await t.pump(const Duration(milliseconds: 500));
      await hold(t, () {
        expect(find.byKey(const Key('iw_art_imposter')), findsOneWidget);
        expect(find.text('You are the imposter'), findsOneWidget);
        expect(find.text('Nasi Kerabu'), findsOneWidget);
      });
      expect(find.byKey(const Key('iw_art_imposter')), findsNothing, reason: 'hidden after letting go');
      await t.tap(find.byKey(const Key('iw_got_it')));
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const Key('iw_im')));
      await t.pump(const Duration(milliseconds: 500));
      await hold(t, () {
        expect(find.byKey(const Key('iw_art_civilian')), findsOneWidget);
        expect(find.text('You are a civilian'), findsOneWidget);
        expect(find.text('Nasi Lemak'), findsOneWidget);
      });
    });

    testWidgets('a double tap on Got it does not confirm the next player', (t) async {
      final g = ImposterGame.dealt(
        const ['A', 'B', 'C'],
        const [IRole.imposter, IRole.civilian, IRole.civilian],
        civilianWord: 'Nasi Lemak',
        imposterWord: 'Nasi Kerabu',
      );
      await t.pumpWidget(MaterialApp(home: Scaffold(body: ImposterReveal(game: g, onDone: () {}))));
      await t.tap(find.byKey(const Key('iw_im')));
      await t.pump(const Duration(milliseconds: 500));
      await hold(t, () {});
      final at = t.getCenter(find.byKey(const Key('iw_got_it')));
      await t.tapAt(at);
      await t.pump(const Duration(milliseconds: 50));
      await t.tapAt(t.getCenter(find.byKey(const Key('iw_im'))));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('Pass the phone to B'), findsOneWidget, reason: 'B must confirm with their own tap');
    });
  });

  group('Imposter Word play', () {
    const four = [IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian];
    const five = [IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian, IRole.blank];
    ImposterGame dealt(List<IRole> roles) => ImposterGame.dealt(
      ['A', 'B', 'C', 'D', 'E', 'F'].sublist(0, roles.length),
      roles,
      civilianWord: 'Nasi Lemak',
      imposterWord: 'Nasi Kerabu',
      rng: Random(0),
    );

    Future<void> pumpPlay(
      WidgetTester t,
      ImposterGame g, {
      IpSetup? setup,
      Map<String, int>? scores,
      VoidCallback? onPlayAgain,
    }) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ImposterPlay(
            game: g,
            setup: setup ?? IpSetup(),
            scores: scores ?? {},
            onPlayAgain: onPlayAgain ?? () {},
            onNewPlayers: () {},
          ),
        ),
      ));
      await t.pump();
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 500));
    }

    Future<void> toVote(WidgetTester t, ImposterGame g) async {
      while (g.phase == IPhase.clues) {
        await tapKey(t, 'iw_clue_next');
      }
      await tapKey(t, 'iw_skip_talk');
    }

    testWidgets('a whole game plays through to civilians winning', (t) async {
      final g = dealt(four);
      final scores = <String, int>{};
      var again = false;
      await pumpPlay(t, g, scores: scores, onPlayAgain: () => again = true);
      expect(find.text('Round 1'), findsOneWidget);
      expect(find.text('${g.players[g.clueSeat].name}, give your clue'), findsOneWidget);
      await toVote(t, g);
      await tapKey(t, 'iw_pick_0');
      expect(find.text('Imposter!'), findsOneWidget);
      await tapKey(t, 'iw_out_next');
      expect(find.text('Civilians win!'), findsOneWidget);
      expect(find.textContaining('Nasi Kerabu'), findsWidgets);
      expect(find.textContaining('Nasi Lemak'), findsWidgets);
      expect(scores, {'B': 1, 'C': 1, 'D': 1});
      await tapKey(t, 'iw_play_again');
      expect(again, isTrue);
      expect(scores, {'B': 1, 'C': 1, 'D': 1}, reason: 'points are added once');
    });

    testWidgets('the voted-out screen never shows a word', (t) async {
      final g = dealt(four);
      await pumpPlay(t, g);
      await toVote(t, g);
      await tapKey(t, 'iw_pick_1');
      expect(find.text('Not the imposter'), findsOneWidget);
      expect(find.textContaining('Nasi'), findsNothing);
    });

    testWidgets('a voted-out Blank can guess the word', (t) async {
      final g = dealt(five);
      await pumpPlay(t, g);
      await toVote(t, g);
      await tapKey(t, 'iw_pick_4');
      expect(find.text('Blank!'), findsOneWidget);
      expect(find.byKey(const Key('iw_art_blank')), findsOneWidget);
      await tapKey(t, 'iw_out_next');
      expect(find.textContaining('Nasi'), findsNothing);
      await tapKey(t, 'iw_guess_right');
      expect(find.text('E the Blank wins!'), findsOneWidget);
    });

    testWidgets('a wrong Blank guess never shows the word', (t) async {
      final g = dealt([IRole.imposter, IRole.civilian, IRole.civilian, IRole.civilian, IRole.civilian, IRole.blank]);
      await pumpPlay(t, g);
      await toVote(t, g);
      await tapKey(t, 'iw_pick_5');
      await tapKey(t, 'iw_out_next');
      expect(find.textContaining('Nasi'), findsNothing);
      await tapKey(t, 'iw_guess_wrong');
      expect(find.text('Round 2'), findsOneWidget);
      expect(find.textContaining('Nasi'), findsNothing);
    });

    testWidgets('a quick double tap does not skip a clue', (t) async {
      final g = dealt(four);
      await pumpPlay(t, g);
      await t.tap(find.byKey(const Key('iw_clue_next')));
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(find.byKey(const Key('iw_clue_next')));
      await t.pump(const Duration(milliseconds: 50));
      expect(g.clueIndex, 1);
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const Key('iw_clue_next')));
      await t.pump();
      expect(g.clueIndex, 2);
    });

    testWidgets('role art shows when voted out and at the end, never during the reveal', (t) async {
      final g = dealt(four);
      await pumpPlay(t, g);
      await toVote(t, g);
      await tapKey(t, 'iw_pick_1');
      expect(find.byKey(const Key('iw_art_civilian')), findsOneWidget);
      await tapKey(t, 'iw_out_next');
      await toVote(t, g);
      await tapKey(t, 'iw_pick_0');
      expect(find.byKey(const Key('iw_art_imposter')), findsOneWidget);
      await tapKey(t, 'iw_out_next');
      expect(find.text('Civilians win!'), findsOneWidget);
      expect(find.byKey(const Key('iw_thumb_0')), findsOneWidget);
      expect(find.byKey(const Key('iw_thumb_1')), findsOneWidget);
    });

    testWidgets('a tie goes to the next round', (t) async {
      final g = dealt(four);
      await pumpPlay(t, g);
      await toVote(t, g);
      await tapKey(t, 'iw_tie');
      expect(find.text('Round 2'), findsOneWidget);
    });

    testWidgets('the timer counts down and can be extended', (t) async {
      final g = dealt(four);
      await pumpPlay(t, g, setup: IpSetup()..talkMinutes = 1);
      while (g.phase == IPhase.clues) {
        await tapKey(t, 'iw_clue_next');
      }
      expect(find.text('1:00'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      expect(find.text('0:50'), findsOneWidget);
      await t.tap(find.byKey(const Key('iw_more_time')));
      await t.pump();
      expect(find.text('1:50'), findsOneWidget);
      await t.pump(const Duration(seconds: 111));
      expect(find.byKey(const Key('iw_tie')), findsOneWidget, reason: 'time up: vote');
    });

    testWidgets('leaving mid-game asks first', (t) async {
      SharedPreferences.setMockInitialValues({'imposter_word_names': ['Ali', 'Bob', 'Cai']});
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => const ImposterWordScreen())),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(find.byKey(const Key('iw_start')), 300, scrollable: pageList);
      await t.tap(find.byKey(const Key('iw_start')));
      await t.pumpAndSettle();
      expect(find.text('Pass the phone to Ali'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Quit this game?'), findsOneWidget);
      await t.tap(find.text('Quit'));
      await t.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });
  });

  testWidgets('Imposter Word screens fit a small phone with 10 players', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final names = [for (var i = 1; i <= 10; i++) 'Player$i'];
    final g = ImposterGame.dealt(
      names,
      [IRole.imposter, IRole.imposter, IRole.blank, for (var i = 0; i < 7; i++) IRole.civilian],
      civilianWord: 'Lapangan Terbang',
      imposterWord: 'Stesen Kereta Api',
    );
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: ImposterReveal(game: g, onDone: () {})),
    ));
    await t.tap(find.byKey(const Key('iw_im')));
    await t.pump();
    final gesture = await t.startGesture(t.getCenter(find.byKey(const Key('iw_hold'))));
    await t.pump();
    expect(t.takeException(), isNull);
    await gesture.up();
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: ImposterReveal(key: UniqueKey(), game: g, showRoles: true, onDone: () {})),
    ));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('iw_im')));
    await t.pump(const Duration(milliseconds: 500));
    final roleHold = await t.startGesture(t.getCenter(find.byKey(const Key('iw_hold'))));
    await t.pump();
    expect(t.takeException(), isNull, reason: 'role card');
    await roleHold.up();
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ImposterPlay(game: g, setup: IpSetup(), scores: {}, onPlayAgain: () {}, onNewPlayers: () {}),
      ),
    ));
    expect(t.takeException(), isNull, reason: 'clues');
    while (g.phase == IPhase.clues) {
      g.nextClue();
    }
    g.startVote();
    await t.pump();
    expect(t.takeException(), isNull, reason: 'vote list');
    g.vote(3);
    g.continueAfterVote();
    g.startVote();
    for (final s in [0, 1, 2]) {
      while (g.phase == IPhase.clues) {
        g.nextClue();
      }
      g.startVote();
      g.vote(s);
      g.continueAfterVote();
      if (g.phase == IPhase.blankGuess) g.blankGuess(false);
    }
    expect(g.phase, IPhase.over);
    await t.pump();
    expect(t.takeException(), isNull, reason: 'game over');
    await t.pumpWidget(const MaterialApp(home: ImposterWordScreen()));
    await t.pump();
    expect(t.takeException(), isNull, reason: 'setup');
  });
}
