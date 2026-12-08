import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';

void main() {
  group('Cursed setup', () {
    test('roles and teams', () {
      expect(Role.cursed.title, 'Cursed');
      expect(Role.cursed.team, Team.village);
      expect(Role.cursed.power, "You start as a villager. If the werewolves attack you, you don't die: you join them.");
      expect(WTheme.mafia.roleTitle(Role.cursed), 'Recruit');
      expect(WTheme.mafia.rolePower(Role.cursed), "You start in the town. If the Mafia targets you, you don't die: you join them.");
      expect(WTheme.werewolf.roleEmoji(Role.cursed), '😈');
      expect(WTheme.mafia.roleEmoji(Role.cursed), '🤝');
      expect(WTheme.werewolf.roleArt(Role.cursed), isNull);
      expect(WTheme.mafia.roleArt(Role.cursed), isNull);
    });

    test('setup deals it when on', () {
      final roles = (RoleSetup()..cursed = true).roles(6);
      expect(roles.length, 6);
      expect(roles.where((r) => r == Role.cursed).length, 1);
      final off = RoleSetup();
      expect(off.cursed, isFalse);
      expect(off.roles(6), isNot(contains(Role.cursed)));
    });

    test('old setups load with it off', () {
      final old = RoleSetup().toJson()..remove('cursed');
      expect(RoleSetup.fromJson(old).cursed, isFalse);
      expect(RoleSetup.fromJson((RoleSetup()..cursed = true).toJson()).cursed, isTrue);
    });

    test('both rule books list it on the village team', () {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        final village = theme.roleGroups.firstWhere((g) => g.$2 == Team.village);
        expect(village.$3, contains(Role.cursed), reason: theme.title);
        expect(theme.roleRules[Role.cursed], isNotEmpty, reason: theme.title);
      }
    });

    testWidgets('both setups show the switch, off', (t) async {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        await t.pumpWidget(Container());
        await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
        await t.pump(const Duration(milliseconds: 300));
        final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(find.byKey(const Key('ww_toggle_cursed')), 300, scrollable: list);
        expect(t.widget<SwitchListTile>(find.byKey(const Key('ww_toggle_cursed'))).value, isFalse, reason: theme.title);
      }
    });
  });
}
