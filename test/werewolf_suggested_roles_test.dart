import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The roles a setup turns on, besides the werewolf count.
Set<Role> on(RoleSetup s) => {...s.wolfSpecials, ...s.specials};

void main() {
  group('Suggestions', () {
    test('every group size gets a playable mix with villagers', () {
      for (final suggest in [werewolfSuggestion, mafiaSuggestion]) {
        for (var n = minPlayers; n <= maxPlayers; n++) {
          final s = suggest(n);
          expect(s.problem(n), isNull, reason: '$n');
          expect(s.roles(n).where((r) => r == Role.villager), isNotEmpty, reason: '$n');
          expect(s.wolves, defaultWolves(n), reason: '$n');
          expect(s.suggested, isTrue);
        }
      }
    });

    test('Werewolf adds roles as the group grows', () {
      expect(on(werewolfSuggestion(5)), {Role.seer, Role.doctor});
      expect(on(werewolfSuggestion(6)), {Role.seer, Role.doctor, Role.hunter});
      expect(on(werewolfSuggestion(7)), {Role.seer, Role.doctor, Role.hunter});
      expect(on(werewolfSuggestion(8)), {Role.seer, Role.doctor, Role.hunter, Role.cursed});
      expect(on(werewolfSuggestion(9)), {Role.seer, Role.doctor, Role.hunter, Role.cursed, Role.mayor});
      expect(on(werewolfSuggestion(10)), {Role.seer, Role.doctor, Role.hunter, Role.cursed, Role.mayor, Role.tanner});
      expect(on(werewolfSuggestion(11)),
          {Role.seer, Role.doctor, Role.hunter, Role.cursed, Role.mayor, Role.tanner, Role.serialKiller});
      const all = {
        Role.seer, Role.doctor, Role.hunter, Role.cursed, Role.mayor, //
        Role.tanner, Role.serialKiller, Role.whiteWerewolf,
      };
      for (final n in [12, 16, 20]) {
        expect(on(werewolfSuggestion(n)), all, reason: '$n');
      }
      expect(werewolfSuggestion(9).roles(9).where((r) => r == Role.villager).length, 2);
    });

    test('Mafia adds roles as the group grows', () {
      expect(on(mafiaSuggestion(5)), {Role.seer, Role.doctor});
      expect(on(mafiaSuggestion(6)), {Role.seer, Role.doctor, Role.vigilante});
      expect(on(mafiaSuggestion(7)), {Role.seer, Role.doctor, Role.vigilante, Role.godfather});
      expect(on(mafiaSuggestion(8)), {Role.seer, Role.doctor, Role.vigilante, Role.godfather, Role.bodyguard});
      expect(on(mafiaSuggestion(9)),
          {Role.seer, Role.doctor, Role.vigilante, Role.godfather, Role.bodyguard, Role.cursed});
      const all = {
        Role.seer, Role.doctor, Role.vigilante, Role.godfather, //
        Role.bodyguard, Role.cursed, Role.silencer,
      };
      for (final n in [10, 15, 20]) {
        expect(on(mafiaSuggestion(n)), all, reason: '$n');
      }
    });

    test('each theme suggests its own roles', () {
      expect(WTheme.werewolf.suggest(12).whiteWerewolf, isTrue);
      expect(WTheme.mafia.suggest(12).godfather, isTrue);
      expect(WTheme.mafia.suggest(12).whiteWerewolf, isFalse);
    });

    test('suggested is saved; older setups load as custom', () {
      expect(RoleSetup().suggested, isTrue);
      expect(RoleSetup.fromJson((RoleSetup()..suggested = false).toJson()).suggested, isFalse);
      expect(RoleSetup.fromJson(RoleSetup().toJson()).suggested, isTrue);
      final old = RoleSetup().toJson()..remove('suggested');
      expect(RoleSetup.fromJson(old).suggested, isFalse);
    });

    test('useRoles copies the roles and count, not the shots or the flag', () {
      final s = RoleSetup()
        ..vigilanteShots = 2
        ..suggested = false;
      s.useRoles(werewolfSuggestion(12));
      expect(on(s), on(werewolfSuggestion(12)));
      expect(s.wolves, 3);
      expect(s.vigilanteShots, 2);
      expect(s.suggested, isFalse);
    });
  });
}
