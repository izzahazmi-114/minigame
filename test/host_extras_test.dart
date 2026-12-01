import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

void main() {
  const names = ['A', 'B', 'C', 'D', 'E', 'F'];
  const v = Role.villager;
  List<(LogKind, int?)> lines(LogBlock b) => [for (final l in b.lines) (l.kind, l.seat)];

  group('Host log', () {
    test('the log records a night', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(3);
      g.chooseNight(4);
      g.chooseNight(0);
      final night = g.log.last;
      expect(night.night, isTrue);
      expect(night.number, 1);
      expect(lines(night), [(LogKind.target, 3), (LogKind.save, 4), (LogKind.check, 0), (LogKind.died, 3)]);
      expect(night.lines[2].sawWolf, isTrue);
    });

    test('a saved night logs nobody died', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(3);
      g.chooseNight(3);
      g.chooseNight(4);
      expect(lines(g.log.last).last, (LogKind.nobodyDied, null));
    });

    test('the log skips steps nobody took', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(1);
      g.chooseNight(3);
      g.chooseNight(4);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(4);
      g.chooseNight(2);
      g.chooseNight(null); // the dead Seer, pretending
      expect(lines(g.log.last), [(LogKind.target, 4), (LogKind.save, 2), (LogKind.died, 4)]);
    });

    test('the log records the day', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, Role.hunter, v, v]);
      g.chooseNight(4);
      g.chooseNight(4);
      g.finishMorning();
      g.revealMayor();
      g.vote(3); // the Hunter
      g.hunterShoot(0);
      final day = g.log.firstWhere((b) => !b.night);
      expect(day.number, 1);
      expect(lines(day), [(LogKind.mayor, 2), (LogKind.votedOut, 3), (LogKind.hunterShot, 0)]);
    });

    test('the vigilante log shows shots left or a pass', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.vigilante, v, v, v, v]);
      g.chooseNight(2);
      g.chooseNight(null);
      expect(lines(g.log.last)[1], (LogKind.pass, null));
      expect(g.log.last.lines[1].shotsLeft, 1);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(3);
      g.chooseNight(4);
      expect(lines(g.log.last)[1], (LogKind.shot, 4));
      expect(g.log.last.lines[1].shotsLeft, 0);
    });
  });

  group('Tie re-vote', () {
    WerewolfGame atDay() {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, v, v, v, v]);
      g.chooseNight(3);
      g.chooseNight(3);
      g.finishMorning();
      return g;
    }

    test('a re-vote limits the choices to the tied players', () {
      final g = atDay();
      g.startRevote([2, 4]);
      expect(g.revote, [2, 4]);
      expect(g.choices, [2, 4]);
      g.vote(5);
      expect(g.players[5].alive, isTrue, reason: 'not one of the tied');
      g.vote(4);
      expect(g.players[4].alive, isFalse);
      expect(g.revote, isNull);
      expect(g.log.last.night, isTrue, reason: 'next night started');
    });

    test('a second tie means nobody is out', () {
      final g = atDay();
      g.startRevote([2, 4]);
      g.vote(null);
      expect(g.players.every((p) => p.alive), isTrue);
      expect(g.phase, WPhase.night);
      final day = g.log.firstWhere((b) => !b.night);
      expect(day.lines.map((l) => l.kind), [LogKind.tie]);
    });

    test('a re-vote needs two tied players', () {
      final g = atDay();
      g.startRevote([2]);
      expect(g.revote, isNull);
      g.startRevote([2, 2]);
      expect(g.revote, isNull);
    });

    test('skipping the vote is logged', () {
      final g = atDay();
      g.skipVote();
      expect(g.phase, WPhase.night);
      expect(g.log.firstWhere((b) => !b.night).lines.map((l) => l.kind), [LogKind.skipped]);
    });
  });
}
