import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

void main() {
  group('Solo killers setup', () {
    test('roles and teams', () {
      expect(Role.whiteWerewolf.title, 'White Werewolf');
      expect(Role.serialKiller.title, 'Serial Killer');
      expect(Role.whiteWerewolf.power,
          'You kill with the werewolves each night. Every second night you may also kill one of them. You win alone.');
      expect(Role.serialKiller.power,
          "Each night, kill anyone you like. The werewolves can't kill you. You win alone.");
      expect(Role.whiteWerewolf.team, Team.wolves);
      expect(Role.serialKiller.team, Team.solo);
    });

    test('setup deals them when on', () {
      final roles = (RoleSetup()
            ..wolves = 2
            ..whiteWerewolf = true
            ..serialKiller = true)
          .roles(8);
      expect(roles.length, 8);
      expect(roles.where((r) => r == Role.whiteWerewolf).length, 1);
      expect(roles.where((r) => r == Role.serialKiller).length, 1);
      expect(roles.where((r) => r == Role.werewolf).length, 1);
      final off = RoleSetup();
      expect(off.whiteWerewolf, isFalse);
      expect(off.serialKiller, isFalse);
      expect(off.roles(8), isNot(contains(Role.whiteWerewolf)));
      expect(off.roles(8), isNot(contains(Role.serialKiller)));
    });

    test('the White Werewolf needs 2 werewolves', () {
      final s = RoleSetup()
        ..wolves = 1
        ..whiteWerewolf = true;
      expect(s.problem(6), 'The White Werewolf needs at least 2 werewolves.');
      s.wolves = 2;
      expect(s.problem(6), isNull);
    });

    test('old setups load with both off', () {
      final old = RoleSetup().toJson()
        ..remove('whiteWerewolf')
        ..remove('serialKiller');
      final loaded = RoleSetup.fromJson(old);
      expect(loaded.whiteWerewolf, isFalse);
      expect(loaded.serialKiller, isFalse);
      final on = RoleSetup.fromJson((RoleSetup()
            ..wolves = 2
            ..whiteWerewolf = true
            ..serialKiller = true)
          .toJson());
      expect(on.whiteWerewolf, isTrue);
      expect(on.serialKiller, isTrue);
    });
  });
}
