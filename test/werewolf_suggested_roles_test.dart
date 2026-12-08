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

  group('Setup follows the suggestion', () {
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    List<String> names(int n) => [for (var i = 0; i < n; i++) 'P$i'];

    Future<void> pumpSetup(WidgetTester t, int players, {WTheme theme = WTheme.werewolf}) async {
      SharedPreferences.setMockInitialValues({theme.namesKey: names(players)});
      await t.pumpWidget(Container());
      await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> toTop(WidgetTester t) async {
      await t.fling(pageList, const Offset(0, 3000), 3000);
      await t.pump(const Duration(seconds: 1));
    }

    Future<bool> isOn(WidgetTester t, Role r) async {
      final f = find.byKey(Key('ww_toggle_${r.name}'));
      await t.scrollUntilVisible(f, 200, scrollable: pageList);
      return t.widget<SwitchListTile>(f).value;
    }

    Future<void> tapKey(WidgetTester t, Key key) async {
      await t.scrollUntilVisible(find.byKey(key), 200, scrollable: pageList);
      await t.ensureVisible(find.byKey(key));
      await t.pump();
      await t.tap(find.byKey(key));
      await t.pump();
    }

    Future<void> flip(WidgetTester t, Role r) async {
      await tapKey(t, Key('ww_toggle_${r.name}'));
      await t.pump();
    }

    Future<void> addName(WidgetTester t, String name) async {
      await toTop(t);
      await t.enterText(find.byKey(const Key('ww_name_field')), name);
      await t.tap(find.byKey(const Key('ww_add')));
      await t.pump();
    }

    Future<Set<Role>> switchedOn(WidgetTester t, WTheme theme) async =>
        {for (final r in theme.toggles) if (await isOn(t, r)) r};

    testWidgets('9 Werewolf players get the 9-player roles and line', (t) async {
      await pumpSetup(t, 9);
      expect(find.text('Suggested for 9 players: 🐺2 🔮 🩺 🏹 👑 😈  ›'), findsOneWidget);
      expect(find.byKey(const Key('ww_suggest')), findsNothing);
      expect(await switchedOn(t, WTheme.werewolf), on(werewolfSuggestion(9)));
      await t.scrollUntilVisible(find.byKey(const Key('ww_wolves_plus')), -200, scrollable: pageList);
      expect(find.text('2 werewolves'), findsOneWidget);
    });

    testWidgets('10 Mafia players get every Mafia role', (t) async {
      await pumpSetup(t, 10, theme: WTheme.mafia);
      expect(await switchedOn(t, WTheme.mafia), WTheme.mafia.toggles.toSet());
    });

    testWidgets('the roles follow names as they are added', (t) async {
      await pumpSetup(t, 9);
      await addName(t, 'Zed');
      expect(find.textContaining('Suggested for 10 players'), findsOneWidget);
      expect(await isOn(t, Role.tanner), isTrue);
    });

    testWidgets('a role changed by hand stays; the button brings the suggestion back', (t) async {
      await pumpSetup(t, 9);
      await flip(t, Role.hunter);
      await addName(t, 'Zed');
      expect(await isOn(t, Role.hunter), isFalse);
      expect(await isOn(t, Role.tanner), isFalse, reason: 'custom: no new roles');
      await toTop(t);
      await tapKey(t, const Key('ww_suggest'));
      expect(find.byKey(const Key('ww_suggest')), findsNothing);
      expect(await switchedOn(t, WTheme.werewolf), on(werewolfSuggestion(10)));
    });

    testWidgets('removing names after a change by hand keeps the roles', (t) async {
      await pumpSetup(t, 12);
      await flip(t, Role.seer);
      await toTop(t);
      for (var i = 11; i >= 6; i--) {
        await tapKey(t, Key('ww_remove_$i'));
      }
      final want = on(werewolfSuggestion(12))..remove(Role.seer);
      expect(await switchedOn(t, WTheme.werewolf), want);
    });

    testWidgets('a werewolf count changed by hand stays, and so do the roles', (t) async {
      await pumpSetup(t, 9);
      await tapKey(t, const Key('ww_wolves_plus'));
      expect(find.text('3 werewolves'), findsOneWidget);
      await addName(t, 'Zed');
      expect(find.byKey(const Key('ww_suggest')), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const Key('ww_wolves_plus')), 200, scrollable: pageList);
      expect(find.text('3 werewolves'), findsOneWidget);
      expect(await isOn(t, Role.tanner), isFalse);
    });

    testWidgets('no suggestion line below 5 names', (t) async {
      await pumpSetup(t, 4);
      expect(find.textContaining('Suggested for'), findsNothing);
    });
  });
}
