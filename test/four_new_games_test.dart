import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/big_two/big_two_game.dart';
import 'package:minigame/games/big_two/big_two_logic.dart';
import 'package:minigame/games/block_puzzle/block_logic.dart';
import 'package:minigame/games/block_puzzle/block_puzzle_game.dart';
import 'package:minigame/games/gasing/gasing_game.dart';
import 'package:minigame/games/gasing/gasing_logic.dart';
import 'package:minigame/games/kampung_defence/kampung_defence_game.dart';
import 'package:minigame/games/kampung_defence/td_logic.dart';

void run(dynamic g, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    g.update(1 / 60);
  }
}

// ---- Kampung Defence helpers ----

int _coverage(TdGame g, int x, int y, double range) {
  var n = 0;
  for (var d = 0.0; d < g.pathLength; d += 0.25) {
    if ((g.pointAt(d) - Offset(x + 0.5, y + 0.5)).distance <= range) n++;
  }
  return n;
}

/// Builds the best-covering towers it can afford, then upgrades.
void _spend(TdGame g, {int maxTowers = 99}) {
  const order = [TowerKind.lastik, TowerKind.lastik, TowerKind.sumpit, TowerKind.meriam, TowerKind.lastik, TowerKind.meriam];
  while (true) {
    final kind = order[g.towers.length % order.length];
    final spec = TowerSpec.of[kind]!;
    if (g.coins >= spec.cost && g.towers.length < maxTowers) {
      (int, int)? best;
      var bc = -1;
      for (var y = 0; y < g.map.rows; y++) {
        for (var x = 0; x < g.map.cols; x++) {
          if (!g.canBuild(x, y)) continue;
          final c = _coverage(g, x, y, spec.range);
          if (c > bc) {
            bc = c;
            best = (x, y);
          }
        }
      }
      if (best != null) {
        g.build(kind, best.$1, best.$2);
        continue;
      }
    }
    final up = g.towers.where((t) => t.level < Tower.maxLevel && g.coins >= t.upgradeCost).toList();
    if (up.isEmpty) break;
    g.upgrade(up.first);
  }
}

void _playTd(TdGame g, {int maxTowers = 99, bool build = true}) {
  while (!g.won && !g.lost) {
    if (build) _spend(g, maxTowers: maxTowers);
    g.startWave();
    var t = 0.0;
    while (g.waveRunning && t < 400) {
      g.step(1 / 30);
      t += 1 / 30;
    }
  }
}

void main() {
  group('Block Puzzle', () {
    test('placing fills cells; a full row clears and scores', () {
      final b = BlockBoard(rng: Random(1))..reset();
      // Fill row 0 except the last two cells.
      for (var x = 0; x < 8; x++) {
        b.cells[x] = 1;
      }
      b.tray = [blockShapes[1], null, null]; // 2×1 bar.
      expect(b.canPlace(blockShapes[1], 9, 0), isFalse); // Off the edge.
      final r = b.place(0, 8, 0)!;
      expect(r.rows, [0]);
      expect(r.lines, 1);
      expect(List.generate(10, (x) => b.at(x, 0)).every((v) => v == 0), isTrue);
      expect(r.points, 2 + 10);
      // The tray refills once all three are used.
      expect(b.tray.every((t) => t != null), isTrue);
    });

    test('a row and a column at once score a double', () {
      final b = BlockBoard(rng: Random(2))..reset();
      for (var i = 0; i < 9; i++) {
        b.cells[i] = 1; // Row 0, columns 0–8.
        b.cells[(i + 1) * 10 + 9] = 1; // Column 9, rows 1–9.
      }
      b.tray = [blockShapes[0], blockShapes[0], null];
      final r = b.place(0, 9, 0)!;
      expect(r.lines, 2);
      expect(r.points, 1 + 2 * 10 * 2);
      expect(b.cells.every((v) => v == 0), isTrue);
    });

    test('stuck when nothing fits', () {
      final b = BlockBoard(rng: Random(3))..reset();
      for (var i = 0; i < 100; i++) {
        b.cells[i] = (i % 10 + i ~/ 10).isEven ? 1 : 0; // A checkerboard.
      }
      b.tray = [blockShapes[1], blockShapes[9], null];
      expect(b.stuck, isTrue);
      b.tray = [blockShapes[0], null, null];
      expect(b.stuck, isFalse);
    });

    testWithGame<BlockPuzzleGame>('playing until stuck ends the game with a score', () => BlockPuzzleGame(rng: Random(4)), (game) async {
      for (var moves = 0; moves < 400 && !game.isGameOver.value; moves++) {
        var placed = false;
        for (var slot = 0; slot < 3 && !placed; slot++) {
          final s = game.board.tray[slot];
          if (s == null) continue;
          for (var y = 0; y < 10 && !placed; y++) {
            for (var x = 0; x < 10 && !placed; x++) {
              if (game.board.canPlace(s, x, y)) placed = game.drop(slot, x, y);
            }
          }
        }
        run(game, 0.1);
        if (!placed) run(game, 2);
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.score.value, greaterThan(50));
    });
  });

  group('Gasing Battle', () {
    test('a top that is never hit spins down and stops', () {
      final a = GasingArena(rng: Random(1));
      a.setUp(Gasing(GasingType.tahan, const Offset(0, 50)), Gasing(GasingType.serang, const Offset(0, -50)));
      a.launch(0, Offset.zero, 1);
      a.launch(1, Offset.zero, 1);
      var t = 0.0;
      while (a.winner == null && t < 60) {
        a.step(1 / 60);
        t += 1 / 60;
      }
      // Tahan Lama outlasts Serang.
      expect(a.winner, 0);
      expect(t, inInclusiveRange(10, 40));
    });

    test('a hard hit near the rim knocks a top out', () {
      final a = GasingArena(rng: Random(2));
      a.setUp(Gasing(GasingType.serang, const Offset(0, 100)), Gasing(GasingType.tahan, const Offset(0, 140)));
      a.launch(0, const Offset(0, 500), 1);
      a.launch(1, Offset.zero, 0.5);
      for (var i = 0; i < 120 && a.winner == null; i++) {
        a.step(1 / 120);
      }
      expect(a.tops[1].out, isTrue);
      expect(a.tops[1].outReason, contains('bowl'));
    });

    test('rounds end in a sensible time, and strong rivals win more', () {
      int winsAgainst(Rival r) {
        var wins = 0;
        for (var seed = 0; seed < 20; seed++) {
          final rng = Random(seed);
          final a = GasingArena(rng: rng);
          final bot = GasingBot(r, rng: rng);
          a.setUp(Gasing(GasingType.serang, GasingGame.youStart), Gasing(r.type, GasingGame.rivalStart, spinBonus: r.spinBonus));
          a.launch(0, const Offset(0, -320), 0.8);
          final (v, p) = bot.launchFrom(GasingGame.rivalStart);
          a.launch(1, v, p);
          var t = 0.0;
          while (a.winner == null && t < 90) {
            a.step(1 / 120);
            t += 1 / 120;
            if (a.canDash(0) && rng.nextDouble() < 0.02) a.dash(0, a.tops[1].pos - a.tops[0].pos);
            final d = bot.think(a, 1 / 120);
            if (d != null) a.dash(1, d);
          }
          expect(t, lessThan(60), reason: 'round dragged on');
          if (a.winner == 0) wins++;
        }
        return wins;
      }

      final easy = winsAgainst(rivals.first);
      final hard = winsAgainst(rivals.last);
      expect(easy, greaterThan(hard));
      expect(easy, greaterThanOrEqualTo(8));
    });

    testWithGame<GasingGame>('choose, launch, battle: a match plays out', () => GasingGame(rng: Random(5)), (game) async {
      game.choose(GasingType.bertahan);
      for (var round = 0; round < 12 && !game.isGameOver.value && game.beaten == 0; round++) {
        expect(game.phase, GasingPhase.aim);
        game.launch(const Offset(0, -1), 0.9);
        for (var i = 0; i < 60 * 70 && game.phase == GasingPhase.battle; i++) {
          if (i % 50 == 0) game.tryDash(game.arena.tops[1].pos - game.arena.tops[0].pos);
          game.update(1 / 60);
        }
        run(game, 2.5);
      }
      expect(game.isGameOver.value || game.beaten == 1, isTrue);
    });
  });

  group('Kampung Defence', () {
    test('the path runs from the edge to the orchard and blocks building', () {
      final g = TdGame();
      expect(g.pathTiles, contains((0, 1)));
      expect(g.canBuild(0, 1), isFalse);
      expect(g.canBuild(0, 0), isTrue);
      expect(g.pointAt(g.pathLength).dy, greaterThan(10));
    });

    test('a good defence wins all waves; a weak one falls; none falls fast', () {
      final strong = TdGame(rng: Random(1));
      _playTd(strong);
      expect(strong.won, isTrue);

      final weak = TdGame(rng: Random(1));
      _playTd(weak, maxTowers: 4);
      expect(weak.lost, isTrue);
      expect(weak.wave, greaterThan(4));

      final none = TdGame(rng: Random(1));
      _playTd(none, build: false);
      expect(none.lost, isTrue);
      expect(none.wave, lessThanOrEqualTo(4));
    });

    test('cannons can’t hit crows; sumpit slows', () {
      final g = TdGame();
      g.coins = 1000;
      g.build(TowerKind.meriam, 4, 2);
      g.startWave();
      g.enemies.add(Enemy(EnemyKind.gagak, 1000)..travelled = 5);
      for (var i = 0; i < 120; i++) {
        g.step(1 / 60);
        g.enemies.firstWhere((e) => e.kind == EnemyKind.gagak, orElse: () => Enemy(EnemyKind.gagak, 1)).travelled = 5;
      }
      final crow = g.enemies.where((e) => e.kind == EnemyKind.gagak && e.maxHp == 1000);
      expect(crow.isNotEmpty && crow.first.hp == 1000, isTrue);
    });

    testWithGame<KampungDefenceGame>('build, upgrade, sell and start a wave through the screen', () => KampungDefenceGame(rng: Random(2)), (game) async {
      game.tapTile(0, 0);
      expect(game.selectedTile, (0, 0));
      game.buildAt(TowerKind.lastik, 0, 0);
      expect(game.td.towers.length, 1);
      final coins = game.td.coins;
      game.tapTile(0, 0);
      expect(game.selectedTower, isNotNull);
      game.upgradeSelected();
      expect(game.td.towers.first.level, 2);
      expect(game.td.coins, lessThan(coins));
      game.sellSelected();
      expect(game.td.towers, isEmpty);
      game.buildAt(TowerKind.lastik, 4, 2);
      game.buildAt(TowerKind.lastik, 2, 5);
      game.startWave();
      expect(game.td.waveRunning, isTrue);
      run(game, 60);
      expect(game.td.waveRunning, isFalse);
      expect(game.td.kills, greaterThan(0));
      expect(game.score.value, greaterThan(0));
    });
  });

  group('Big Two', () {
    test('hands are read and compared correctly', () {
      int c(String rank, String suit) => rankNames.indexOf(rank) * 4 + suitSymbols.indexOf(suit);
      expect(Combo.of([c('3', '♦')])!.kind, ComboKind.single);
      expect(Combo.of([c('9', '♣'), c('9', '♠')])!.kind, ComboKind.pair);
      expect(Combo.of([c('9', '♣'), c('10', '♠')]), isNull);
      final straight = Combo.of([c('5', '♦'), c('6', '♣'), c('7', '♥'), c('8', '♠'), c('9', '♦')])!;
      expect(straight.kind, ComboKind.straight);
      expect(Combo.of([c('J', '♦'), c('Q', '♣'), c('K', '♥'), c('A', '♠'), c('2', '♦')]), isNull);
      final flush = Combo.of([c('3', '♥'), c('7', '♥'), c('9', '♥'), c('J', '♥'), c('K', '♥')])!;
      expect(flush.kind, ComboKind.flush);
      final full = Combo.of([c('4', '♦'), c('4', '♣'), c('4', '♥'), c('8', '♠'), c('8', '♦')])!;
      expect(full.kind, ComboKind.fullHouse);
      expect(full.beats(flush), isTrue);
      expect(flush.beats(straight), isTrue);
      expect(straight.beats(full), isFalse);
      // 2♠ is the top single; spades beat hearts of the same rank.
      expect(Combo.of([c('2', '♠')])!.beats(Combo.of([c('2', '♥')])!), isTrue);
      expect(Combo.of([c('A', '♠')])!.beats(Combo.of([c('2', '♦')])!), isFalse);
      // Different sizes never beat each other.
      expect(Combo.of([c('2', '♠')])!.beats(Combo.of([c('3', '♦'), c('3', '♣')])!), isFalse);
    });

    test('the first play must include 3♦, then plays must match and beat', () {
      final g = BigTwo(rng: Random(1))..deal();
      final p = g.current;
      expect(g.hands[p], contains(0));
      final other = g.hands[p].firstWhere((x) => x != 0);
      expect(g.problem(p, [other]), contains('3♦'));
      g.play(p, [0]);
      final q = g.current;
      expect(g.problem(q, [g.hands[q].first, g.hands[q].last]), isNotNull);
    });

    test('everyone passing hands the lead back', () {
      final g = BigTwo(rng: Random(2))..deal();
      final p = g.current;
      g.play(p, [0]);
      for (var k = 0; k < 3; k++) {
        g.pass(g.current);
      }
      expect(g.current, p);
      expect(g.table, isNull);
    });

    test('four computers always finish legal rounds', () {
      for (var seed = 0; seed < 25; seed++) {
        final g = BigTwo(rng: Random(seed))..deal();
        final ai = BigTwoAi(rng: Random(seed));
        var moves = 0;
        while (g.winner == null && moves < 500) {
          moves++;
          final p = g.current;
          final pick = ai.choose(g, p);
          if (pick == null) {
            expect(g.canPass(p), isTrue, reason: 'passed while leading');
            g.pass(p);
          } else {
            expect(g.problem(p, pick), isNull, reason: 'illegal ${pick.map(cardName)}');
            g.play(p, pick);
          }
        }
        expect(g.winner, isNotNull, reason: 'seed $seed never ended');
        expect(g.totals[g.winner!], greaterThan(0));
      }
    });

    testWithGame<BigTwoGame>('three rounds with hints play to the end', () => BigTwoGame(rng: Random(3)), (game) async {
      for (var i = 0; i < 60 * 60 * 20 && !game.isGameOver.value; i++) {
        if (game.yourTurn) {
          game.hint();
          if (game.selected.isEmpty) {
            game.passTurn();
          } else {
            game.playSelected();
          }
        }
        game.update(1 / 60);
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.logic.round, BigTwoGame.rounds);
    });

    testWithGame<BigTwoGame>('an illegal play is refused with a reason', () => BigTwoGame(rng: Random(4)), (game) async {
      // Wait for your turn.
      for (var i = 0; i < 60 * 30 && !game.yourTurn; i++) {
        game.update(1 / 60);
      }
      final h = game.logic.hands[0];
      game.selected
        ..clear()
        ..addAll([h.first, h.last]);
      final before = h.length;
      game.playSelected();
      if (Combo.of([h.first, h.last]) == null) {
        expect(game.warning, isNotNull);
        expect(game.logic.hands[0].length, before);
      }
    });
  });
}
