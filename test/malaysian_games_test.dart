import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/baling_selipar/baling_selipar_game.dart';
import 'package:minigame/games/baling_selipar/selipar_logic.dart';
import 'package:minigame/games/congkak/congkak_game.dart';
import 'package:minigame/games/congkak/congkak_logic.dart';
import 'package:minigame/games/dam_haji/dam_haji_game.dart';
import 'package:minigame/games/dam_haji/dam_logic.dart';
import 'package:minigame/games/guli/guli_game.dart';
import 'package:minigame/games/guli/guli_logic.dart';
import 'package:minigame/games/pasar_malam/pasar_logic.dart';
import 'package:minigame/games/pasar_malam/pasar_malam_game.dart';
import 'package:minigame/games/teh_tarik/tarik_logic.dart';
import 'package:minigame/games/teh_tarik/teh_tarik_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Congkak', () {
    test('starts with 7 seeds in each of the 14 holes', () {
      final g = Congkak();
      expect(g.totalSeeds, 98);
      expect(g.store(Side.player), 0);
      expect(g.legalMoves(), [0, 1, 2, 3, 4, 5, 6]);
    });

    test('a last seed in your own store gives another turn', () {
      final g = Congkak();
      g.move(0); // 7 seeds: holes 1–6, then the store.
      expect(g.store(Side.player), 1);
      expect(g.turn, Side.player);
    });

    test('landing in an empty hole on your side captures the hole opposite', () {
      final g = Congkak()..pits.fillRange(0, 16, 0);
      g.pits[2] = 1;
      g.pits[Congkak.opposite(3)] = 5;
      g.pits[9] = 1; // So the computer still has a move afterwards.
      g.move(2);
      expect(g.store(Side.player), 6);
      expect(g.pits[3], 0);
      expect(g.pits[Congkak.opposite(3)], 0);
      expect(g.turn, Side.computer);
    });

    test('landing in a hole with seeds picks them up and keeps sowing', () {
      final g = Congkak()..pits.fillRange(0, 16, 0);
      g.pits[0] = 1;
      g.pits[1] = 2;
      g.pits[12] = 1;
      final events = g.move(0);
      expect(events.where((e) => e.kind == SowKind.pickup).length, 2);
      expect(g.pits.sublist(1, 5), [0, 1, 1, 1]);
    });

    test('sowing skips the other player\'s store', () {
      final g = Congkak()..pits.fillRange(0, 16, 0);
      g.pits[14] = 3;
      g.pits[0] = 1;
      g.turn = Side.computer;
      g.move(14);
      expect(g.pits[Congkak.playerStore], 0);
    });

    test('whole games always finish and never lose a seed', () {
      final rng = Random(4);
      for (var game = 0; game < 30; game++) {
        final g = Congkak();
        var moves = 0;
        while (!g.over && moves < 500) {
          final legal = g.legalMoves();
          g.move(legal[rng.nextInt(legal.length)]);
          expect(g.totalSeeds, 98);
          moves++;
        }
        expect(g.over, isTrue, reason: 'game $game');
        expect(g.store(Side.player) + g.store(Side.computer), 98);
      }
    });

    test('the computer always picks a legal hole', () {
      final g = Congkak()..turn = Side.computer;
      final ai = CongkakAi(rng: Random(1));
      expect(g.legalMoves(), contains(ai.choose(g)));
    });

    testWithGame<CongkakGame>('a player move animates, then the computer replies', () => CongkakGame(rng: Random(1)), (game) async {
      await game.ready();
      game.play(1);
      for (var i = 0; i < 2000 && game.board.turn != Side.player; i++) {
        game.update(1 / 30);
      }
      for (var i = 0; i < 5000 && game.animating; i++) {
        game.update(1 / 30);
      }
      expect(game.shown, game.board.pits);
      expect(game.score.value, game.board.store(Side.player));
    });
  });

  group('Guli', () {
    test('a flick moves the shooter and friction stops it', () {
      final g = Guli(rng: Random(1));
      expect(g.shoot(Vector2(0, 80)), isTrue);
      expect(g.shooter.velocity.y, lessThan(0));
      for (var i = 0; i < 600 && g.moving; i++) {
        g.step(1 / 60);
      }
      expect(g.moving, isFalse);
    });

    test('hitting a marble out of the ring scores it and clears the round', () {
      final g = Guli(rng: Random(1));
      g.targets
        ..clear()
        ..add(Marble(Guli.ringCenter + Vector2(0, -100)));
      g.shooter.position.setFrom(Guli.ringCenter + Vector2(0, -60));
      g.shoot(Vector2(0, 160));
      var out = 0;
      for (var i = 0; i < 600 && (g.moving || g.shotInProgress); i++) {
        out += g.step(1 / 60).length;
      }
      expect(out, 1);
      expect(g.roundClear, isTrue);
      expect(g.lives, Guli.maxLives);
    });

    test('a shot that knocks nothing out costs a life', () {
      final g = Guli(rng: Random(1));
      g.shoot(Vector2(80, 10)); // Off to the side, away from the ring.
      for (var i = 0; i < 600 && (g.moving || g.shotInProgress); i++) {
        g.step(1 / 60);
      }
      expect(g.lives, Guli.maxLives - 1);
    });

    test('marbles bounce off the edges and stay in the yard', () {
      final g = Guli(rng: Random(2));
      g.shoot(Vector2(40, 150));
      for (var i = 0; i < 600; i++) {
        g.step(1 / 60);
        for (final m in [g.shooter, ...g.targets]) {
          expect(m.position.x, inInclusiveRange(Guli.left, Guli.right));
          expect(m.position.y, inInclusiveRange(Guli.top, Guli.bottom));
        }
      }
    });

    test('each round racks more marbles', () {
      final g = Guli(rng: Random(3));
      final first = g.targets.length;
      g.nextRound();
      expect(g.targets.length, greaterThan(first));
    });
  });

  group('Baling Selipar', () {
    /// Tries throws until one knocks something over.
    Selipar hitTower() {
      for (var a = 0; a < 40; a++) {
        for (var p = 4; p <= 10; p++) {
          final s = Selipar(rng: Random(1));
          final angle = pi * 0.9 + a * 0.01;
          s.throwSlipper(Vector2(cos(angle), sin(angle))..scale(Selipar.maxDrag * p / 10));
          for (var i = 0; i < 400 && s.phase == Phase.throwing && !s.canThrow; i++) {
            s.step(1 / 60);
          }
          if (s.knocked > 0) return s;
        }
      }
      fail('No throw hit the tower');
    }

    test('starts with a 3-2-1 tower and 3 slippers', () {
      final s = Selipar();
      expect(s.slots.length, 6);
      expect(s.standing, 6);
      expect(s.slippersLeft, 3);
    });

    test('a good throw knocks cans down, and cans above fall with them', () {
      final s = hitTower();
      expect(s.knocked, greaterThan(0));
      for (final slot in s.slots.where((sl) => sl.row > 0 && sl.filled)) {
        final below = s.slots.where((o) => o.row == slot.row - 1 && (o.slot == slot.slot || o.slot == slot.slot + 1));
        expect(below.every((o) => o.filled), isTrue);
      }
    });

    test('tapping every fallen can rebuilds the tower', () {
      final s = hitTower();
      while (s.phase == Phase.throwing) {
        if (s.canThrow) s.throwSlipper(Vector2(1, 0) * 150); // Throw away the rest.
        s.step(1 / 60);
      }
      expect(s.phase, Phase.rebuilding);
      for (var i = 0; i < 200 && s.phase == Phase.rebuilding; i++) {
        final fallen = s.cans.where((c) => c.state == CanState.resting).toList();
        if (fallen.isNotEmpty) s.tapAt(fallen.first.position);
        s.step(1 / 60);
      }
      expect(s.phase, Phase.roundClear);
      expect(s.standing, s.slots.length);
    });

    test('too slow to rebuild and you get tagged', () {
      final s = hitTower();
      while (s.phase == Phase.throwing) {
        if (s.canThrow) s.throwSlipper(Vector2(1, 0) * 150);
        s.step(1 / 60);
      }
      for (var i = 0; i < 2000 && s.phase == Phase.rebuilding; i++) {
        s.step(1 / 60);
      }
      expect(s.phase, Phase.caught);
    });

    test('missing with every slipper ends the run', () {
      final s = Selipar();
      for (var i = 0; i < 3000 && s.phase == Phase.throwing; i++) {
        if (s.canThrow) s.throwSlipper(Vector2(1, 0.3) * 150); // Backwards.
        s.step(1 / 60);
      }
      expect(s.phase, Phase.missed);
    });
  });

  group('Dam Haji', () {
    DamHaji empty() => DamHaji()..board.fillRange(0, 64, 0);

    test('starts with 12 pieces each and 7 opening moves', () {
      final d = DamHaji();
      expect(d.count(player: true), 12);
      expect(d.count(player: false), 12);
      expect(d.legalMoves().length, 7);
    });

    test('capturing is optional, so every piece can still move', () {
      final d = empty();
      d.board[sq(5, 2)] = 1;
      d.board[sq(4, 3)] = -1;
      d.board[sq(6, 7)] = 1;
      final moves = d.legalMoves();
      expect(moves.where((m) => m.isCapture).single.to, sq(3, 4));
      expect(moves.where((m) => !m.isCapture).map((m) => m.from).toSet(), {sq(5, 2), sq(6, 7)});
    });

    test('men can capture backwards', () {
      final d = empty();
      d.board[sq(3, 2)] = 1;
      d.board[sq(4, 3)] = -1;
      final m = d.legalMoves().where((m) => m.isCapture).single;
      expect(m.to, sq(5, 4));
    });

    test('a capture keeps jumping while it can', () {
      final d = empty();
      d.board[sq(6, 1)] = 1;
      d.board[sq(5, 2)] = -1;
      d.board[sq(3, 4)] = -1;
      final m = d.legalMoves().where((m) => m.isCapture).single;
      expect(m.captured.length, 2);
      expect(m.to, sq(2, 5));
      d.apply(m);
      expect(d.count(player: false), 0);
    });

    test('reaching the far row crowns a haji', () {
      final d = empty();
      d.board[sq(1, 2)] = 1;
      d.board[sq(7, 0)] = -1;
      final crowned = d.apply(d.legalMoves().firstWhere((m) => m.to == sq(0, 1)));
      expect(crowned, isTrue);
      expect(d.board[sq(0, 1)], 2);
    });

    test('a haji flies and captures from a distance', () {
      final d = empty();
      d.board[sq(7, 0)] = 2;
      d.board[sq(3, 4)] = -1;
      final moves = d.legalMoves().where((m) => m.isCapture);
      expect(moves.map((m) => m.to).toSet(), {sq(2, 5), sq(1, 6), sq(0, 7)});
    });

    test('no legal moves means you lose', () {
      final d = empty();
      d.board[sq(0, 1)] = -1;
      d.playerTurn = true;
      expect(d.isOver, isTrue);
      expect(d.playerWon, isFalse);
    });

    test('the computer always plays a legal move', () {
      final d = DamHaji()..apply(DamHaji().legalMoves().first);
      final m = DamAi(rng: Random(1)).choose(d);
      expect(d.legalMoves().map((x) => x.toString()), contains(m.toString()));
    });

    testWithGame<DamHajiGame>('tapping a piece then a square plays it, and the computer answers', () => DamHajiGame(rng: Random(1)), (game) async {
      await game.ready();
      final move = game.legal.first;
      game.selected = move.from;
      expect(game.selectedMoves, isNotEmpty);
      // Play it the way a tap on the destination would.
      game.dam.apply(move);
      for (var i = 0; i < 300 && !game.dam.playerTurn; i++) {
        game.update(1 / 30);
      }
      expect(game.dam.playerTurn, isTrue);
      expect(game.dam.count(player: false), 12);
    });
  });

  group('Teh Tarik Master', () {
    void hold(TehTarik t, double seconds) {
      t.press();
      for (var i = 0; i < (seconds * 60).round(); i++) {
        t.step(1 / 60);
      }
    }

    test('holding pours tea into the glass', () {
      final t = TehTarik(rng: Random(1));
      hold(t, 1);
      expect(t.fill, closeTo(TehTarik.pourRate, 0.02));
    });

    test('a higher pull makes more foam', () {
      final low = TehTarik(rng: Random(1));
      for (var i = 0; i < 6; i++) {
        hold(low, 0.25);
        low.release();
        for (var k = 0; k < 30; k++) {
          low.step(1 / 60);
        }
      }
      final high = TehTarik(rng: Random(1))..height = 0.4;
      high.press();
      for (var i = 0; i < 90; i++) {
        high.height = 0.42; // Hold steady just inside the safe zone.
        high.step(1 / 60);
      }
      expect(high.foamFraction, greaterThan(low.foamFraction));
    });

    test('pulling too high makes the stream miss the glass', () {
      final t = TehTarik(rng: Random(1));
      t.press();
      var spilled = false;
      for (var i = 0; i < 240; i++) {
        t.height = 1;
        t.step(1 / 60);
        if (t.spilling) spilled = true;
        if (t.fill > 0.85) break;
      }
      expect(spilled, isTrue);
      expect(t.spilled, greaterThan(0));
    });

    test('letting go past the full line serves the glass', () {
      final t = TehTarik(rng: Random(1));
      t.tea = 0.7;
      t.foam = 0.25;
      final e = t.release();
      expect(e, isA<Served>());
      expect(t.served, 1);
      expect(t.fill, 0);
    });

    test('letting go early does not serve', () {
      final t = TehTarik(rng: Random(1));
      hold(t, 1);
      expect(t.release(), isNull);
      expect(t.served, 0);
    });

    test('overflowing is a strike, and three strikes close the stall', () {
      final t = TehTarik(rng: Random(1));
      var overflows = 0;
      for (var round = 0; round < 3; round++) {
        t.press();
        for (var i = 0; i < 400; i++) {
          if (t.step(1 / 60).any((e) => e is Overflowed)) {
            overflows++;
            break;
          }
        }
      }
      expect(overflows, 3);
      expect(t.over, isTrue);
    });

    test('a customer kept waiting walks out', () {
      final t = TehTarik(rng: Random(1));
      final events = <TarikEvent>[];
      for (var i = 0; i < 20 * 60 && events.isEmpty; i++) {
        events.addAll(t.step(1 / 60));
      }
      expect(events.single, isA<WalkedOut>());
      expect(t.strikes, 1);
    });

    testWithGame<TehTarikGame>('press and release through the game screen', () => TehTarikGame(rng: Random(1)), (game) async {
      await game.ready();
      game.onPress();
      for (var i = 0; i < 60; i++) {
        game.update(1 / 60);
      }
      game.onRelease();
      expect(game.tarik.fill, greaterThan(0.1));
      expect(game.isGameOver.value, isFalse);
    });
  });

  group('Pasar Malam Rush', () {
    test('the night starts with one satay customer', () {
      final p = PasarMalam(rng: Random(1));
      expect(p.counter.whereType<Customer>().single.dish, Dish.satay);
      expect(p.isUnlocked(Ingredient.cendol), isFalse);
    });

    test('ingredients in recipe order serve the customer', () {
      final p = PasarMalam(rng: Random(1));
      expect(p.tap(Ingredient.satay), isA<Added>());
      final e = p.tap(Ingredient.kuahKacang);
      expect(e, isA<ServedOrder>());
      expect((e as ServedOrder).points, greaterThan(20));
      expect(p.served, 1);
    });

    test('a wrong ingredient costs patience and breaks the combo', () {
      final p = PasarMalam(rng: Random(1));
      final c = p.counter.whereType<Customer>().single;
      final before = c.patienceLeft;
      expect(p.tap(Ingredient.kuahKacang), isA<Wrong>());
      expect(c.patienceLeft, before - PasarMalam.wrongPenalty);
      expect(c.progress, 0);
    });

    test('new dishes unlock as you serve more people', () {
      final p = PasarMalam(rng: Random(1));
      for (var i = 0; i < 3; i++) {
        p.tap(Ingredient.satay);
        p.tap(Ingredient.kuahKacang);
        p.counter.fillRange(0, PasarMalam.spots, null);
        p.spawn(dish: Dish.satay);
      }
      expect(p.isUnlocked(Ingredient.cendol), isTrue);
      expect(p.isUnlocked(Ingredient.nasi), isFalse);
    });

    test('customers who run out of patience leave, and three ends the night', () {
      final p = PasarMalam(rng: Random(1));
      var left = 0;
      for (var i = 0; i < 120 * 60 && !p.over; i++) {
        left += p.step(1 / 60).whereType<LeftAngry>().length;
      }
      expect(left, PasarMalam.maxStrikes);
      expect(p.over, isTrue);
    });

    testWithGame<PasarMalamGame>('the market runs without a player and ends the night', () => PasarMalamGame(rng: Random(1)), (game) async {
      await game.ready();
      for (var i = 0; i < 120 * 30 && !game.isGameOver.value; i++) {
        game.update(1 / 30);
      }
      expect(game.isGameOver.value, isTrue);
    });
  });

  group('game smoke tests', () {
    for (final (name, make) in <(String, FlameGame Function())>[
      ('Congkak', CongkakGame.new),
      ('Guli', GuliGame.new),
      ('Baling Selipar', BalingSeliparGame.new),
      ('Dam Haji', DamHajiGame.new),
      ('Teh Tarik', TehTarikGame.new),
      ('Pasar Malam', PasarMalamGame.new),
    ]) {
      testWithGame<FlameGame>('$name loads and runs', make, (game) async {
        await game.ready();
        for (var i = 0; i < 120; i++) {
          game.update(1 / 60);
        }
      });
    }
  });
}
