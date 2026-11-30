import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

void main() {
  group('Werewolf roles', () {
    test('default werewolves by group size', () {
      expect([5, 6, 7, 9, 10, 12].map(defaultWolves), [1, 1, 2, 2, 3, 3]);
      expect(maxWolves(5), 2);
      expect(maxWolves(8), 3);
    });

    test('roles fill up with villagers', () {
      final r = (RoleSetup()
            ..wolves = 2
            ..hunter = true)
          .roles(8);
      expect(r.length, 8);
      expect(r.where((x) => x == Role.werewolf).length, 2);
      expect(r, containsAll([Role.seer, Role.doctor, Role.hunter]));
      expect(r, isNot(contains(Role.tanner)));
      expect(r.where((x) => x == Role.villager).length, 3);
    });

    test('setup problems are explained', () {
      expect((RoleSetup()..wolves = 1).problem(5), isNull);
      expect((RoleSetup()..wolves = 1).problem(4), isNotNull);
      expect((RoleSetup()..wolves = 1).problem(13), isNotNull);
      expect((RoleSetup()..wolves = 3).problem(6), isNotNull);
      expect((RoleSetup()..wolves = 0).problem(6), isNotNull);
      final crowded = RoleSetup()
        ..wolves = 2
        ..hunter = true
        ..tanner = true;
      expect(crowded.problem(5), isNotNull, reason: '2 wolves + 4 specials > 5');
    });

    test('teams and names are the originals', () {
      expect(Role.values.map((r) => r.title), ['Werewolf', 'Seer', 'Doctor', 'Hunter', 'Villager', 'Tanner']);
      expect(Role.werewolf.team, Team.wolves);
      expect(Role.tanner.team, Team.tanner);
      expect(Role.hunter.team, Team.village);
      for (final r in Role.values) {
        expect(r.power, isNotEmpty);
      }
    });
  });
}
