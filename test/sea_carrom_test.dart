import 'dart:math';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/carrom/carrom_logic.dart';
import 'package:minigame/games/sea_battle/sea_logic.dart';

void main() {
  group('Sea Battle', () {
    test('a random fleet has all five ships, none touching', () {
      final rng = Random(1);
      for (var k = 0; k < 20; k++) {
        final f = Fleet.random(rng);
        expect(f.ships.length, 5);
        final all = [for (final s in f.ships) ...s.cells];
        expect(all.length, 17);
        expect(all.toSet().length, 17);
        for (final s in f.ships) {
          for (final c in s.cells) {
            for (final n in Fleet.neighbours(c, diagonal: true)) {
              final other = f.shipAt(n);
              expect(other == null || other == s, isTrue);
            }
          }
        }
      }
    });

    test('shots miss, hit, sink, and repeats are refused', () {
      final f = Fleet.random(Random(2));
      final ship = f.ships.last; // The destroyer, 2 long.
      final empty = List.generate(100, (i) => i).firstWhere((i) => f.shipAt(i) == null);
      expect(f.fire(empty), Shot.miss);
      expect(f.fire(empty), Shot.repeat);
      expect(f.fire(ship.cells[0]), Shot.hit);
      expect(f.fire(ship.cells[1]), Shot.sunk);
      expect(f.lastSunk, ship);
    });

    test('the computer sinks a whole fleet in a sensible number of shots', () {
      var total = 0;
      for (var game = 0; game < 10; game++) {
        final f = Fleet.random(Random(game));
        final ai = SeaAi(rng: Random(game + 50));
        var shots = 0;
        while (!f.allSunk && shots < 100) {
          final c = ai.choose();
          final r = f.fire(c);
          expect(r, isNot(Shot.repeat));
          ai.learn(c, r, f.lastSunk);
          shots++;
        }
        expect(f.allSunk, isTrue);
        total += shots;
      }
      // Random firing averages about 95; a decent hunter is far better.
      expect(total / 10, lessThan(70));
    });
  });

  group('Carrom', () {
    test('the board starts with 9 of each colour and the queen', () {
      final b = CarromBoard();
      expect(b.left(DiscKind.white), 9);
      expect(b.left(DiscKind.black), 9);
      expect(b.left(DiscKind.queen), 1);
    });

    test('a straight shot into a coin by a pocket sinks it', () {
      final b = CarromBoard();
      for (final d in b.discs) {
        if (d.kind != DiscKind.striker) d.pocketed = true;
      }
      final coin = b.discs.firstWhere((d) => d.kind == DiscKind.white)
        ..pocketed = false
        ..pos.setValues(CarromBoard.half - 40, CarromBoard.half - 40);
      b.striker.pos.setValues(0, 0);
      b.shoot((coin.pos - b.striker.pos).normalized() * 900);
      final o = b.simulate();
      expect(o.count(DiscKind.white), 1);
    });

    test('everything comes to rest', () {
      final b = CarromBoard()..placeStriker(0, bottom: true);
      b.shoot(Vector2(0, -1400));
      b.simulate(maxTime: 15);
      expect(b.moving, isFalse);
      for (final d in b.discs.where((d) => !d.pocketed)) {
        expect(d.pos.x.abs(), lessThanOrEqualTo(CarromBoard.half));
        expect(d.pos.y.abs(), lessThanOrEqualTo(CarromBoard.half));
      }
    });

    test('pocketing your own coin keeps your turn; a foul gives one back', () {
      final m = CarromMatch();
      final o = ShotOutcome()..pocketed.add(DiscKind.white);
      m.board.discs.firstWhere((d) => d.kind == DiscKind.white).pocketed = true;
      m.settle(o);
      expect(m.playerTurn, isTrue);
      expect(m.playerCoins, 1);
      final foul = ShotOutcome()..strikerPocketed = true;
      m.settle(foul);
      expect(m.playerCoins, 0);
      expect(m.board.left(DiscKind.white), 9);
      expect(m.playerTurn, isFalse);
    });

    test('the queen needs covering', () {
      final m = CarromMatch();
      m.board.discs.firstWhere((d) => d.kind == DiscKind.queen).pocketed = true;
      m.settle(ShotOutcome()..pocketed.add(DiscKind.queen));
      expect(m.queenPending, isTrue);
      expect(m.playerTurn, isTrue);
      // Missing the cover sends it back.
      m.settle(ShotOutcome());
      expect(m.queenPending, isFalse);
      expect(m.board.left(DiscKind.queen), 1);
      expect(m.queenOwner, isNull);
    });

    test('the computer picks a shot that pockets something when it can', () {
      final m = CarromMatch()..playerTurn = false;
      final b = m.board;
      for (final d in b.discs) {
        if (d.kind != DiscKind.striker) d.pocketed = true;
      }
      b.discs.firstWhere((d) => d.kind == DiscKind.black)
        ..pocketed = false
        ..pos.setValues(-CarromBoard.half + 45, -CarromBoard.half + 45);
      final (x, v) = CarromAi(rng: Random(1), tries: 80).choose(m);
      b.placeStriker(x, bottom: false);
      b.shoot(v);
      expect(b.simulate().count(DiscKind.black), 1);
    });
  });
}
