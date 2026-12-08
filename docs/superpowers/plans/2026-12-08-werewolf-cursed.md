# Werewolf Cursed (Mafia Recruit) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the Cursed (Werewolf) / Recruit (Mafia): a village player who joins the werewolf team instead of dying when the pack's bite lands.

**Architecture:** The shared engine `lib/games/werewolf/werewolf_logic.dart` gains `Role.cursed`, a per-player `team` that becomes `Team.wolves` once the player has turned, and the turn in `_dawn`. Every team check in the engine and screens reads the player's team, not the role's. Both themes list the role; the narrator's wolf turn tells them to tap the newly turned player.

**Tech Stack:** Flutter widgets, `flutter_test`, `shared_preferences`.

**Spec:** `docs/superpowers/specs/2026-12-08-werewolf-cursed-design.md`

## Global Constraints

- `Role.cursed`: title `Cursed`, team `Team.village`. Power: `You start as a villager. If the werewolves attack you, you don't die: you join them.`
- Mafia names it `Recruit`. Power: `You start in the town. If the Mafia targets you, you don't die: you join them.`
- Emoji: Werewolf `😈`, Mafia `🤝`. No card art (emoji fallback).
- At most one; `RoleSetup.cursed` off by default; a setup switch in **both** themes.
- Turn only when the pack's victim (after the Bodyguard swap and the Doctor check) is the living, unturned Cursed and no other killer (White Werewolf, Serial Killer, Vigilante) picked them that night. Otherwise normal rules.
- Morning news is unchanged: a turn is not a death, so "Nobody died last night!" when nobody else died.
- Next night's wolf turn, that night only: `Tap Aina on the shoulder: they've joined you.` (Mafia: `Tap Aina on the shoulder: they've joined the Mafia.`)
- Night log line: `😈 Aina was bitten and turned` (Mafia: `🤝 Aina was recruited by the Mafia`).
- Notebook and end screen role text: `Cursed → turned night 2` (Mafia: `Recruit → turned night 2`) in the wolf team colour.
- The deal-time reveal does not show the Cursed to the wolves.
- Old saved setups (JSON without `cursed`) and old saved games load unchanged.
- Every existing Werewolf and Mafia test passes unchanged.

## Review Focus

1. The turn makes the wolves as many as everyone else: the wolves win at that morning (Task 2 test).
2. The Seer checks the Cursed the night they are bitten (sees "not a werewolf") and the next night (sees "werewolf") (Task 2 test).
3. With dead roles skipped, every dealt wolf is dead but the turned Cursed lives: the wolf turn is still called (Task 2 test).
4. The turned Cursed is the last wolf and is voted out: the village wins (Task 2 test).
5. Undo of the morning after a bite rebuilds an unturned Cursed (Task 2 test).

---

### Task 1: The role, setup and theme text

**Files:**
- Modify: `lib/games/werewolf/werewolf_logic.dart` (`Role`, `RoleInfo`, `RoleSetup`)
- Modify: `lib/games/werewolf/werewolf_theme.dart` (both themes)
- Modify: `lib/games/werewolf/werewolf_setup.dart` (`_isOn`, `_turn`)
- Test: `test/werewolf_cursed_test.dart` (new)

**Interfaces:**
- Produces: `Role.cursed`; `RoleSetup.cursed` (`bool`, default `false`, JSON key `cursed`, `?? false` on load), listed in `specials` after `mayor`; `WTheme.turnedTail` (`String`: Werewolf `joined you`, Mafia `joined the Mafia`); `WTheme.turnedLog` (`String`: Werewolf `was bitten and turned`, Mafia `was recruited by the Mafia`).

- [ ] **Step 1: Write the failing tests** in group `'Cursed setup'`:
  - `roles and teams`: `Role.cursed.title == 'Cursed'`, `.team == Team.village`, `.power` as in Global Constraints; `WTheme.mafia.roleTitle(Role.cursed) == 'Recruit'`, Mafia power as above; emojis `😈` / `🤝`; `roleArt(Role.cursed)` null in both.
  - `setup deals it when on`: `(RoleSetup()..cursed = true).roles(6)` has exactly one `Role.cursed` and 6 roles; `RoleSetup().cursed` is false and `roles(6)` has none.
  - `old setups load with it off`: JSON without `cursed` → `false`; round-trip with `true` → `true`.
  - `both rule books list it on the village team`: in each theme the `Team.village` group of `roleGroups` contains `Role.cursed` and `roleRules[Role.cursed]` is non-empty.
  - widget `both setups show the switch, off`: `ww_toggle_cursed` exists with `value == false` in `WerewolfScreen()` and `WerewolfScreen(theme: WTheme.mafia)` (scroll as in `werewolf_solo_killers_test.dart`).

- [ ] **Step 2: Run** `flutter test test/werewolf_cursed_test.dart` — expected FAIL (no `Role.cursed`).

- [ ] **Step 3: Implement.** Add `Role.cursed` last in the enum; `title`, `power`, team falls to `_ => Team.village`. Add `RoleSetup.cursed` and JSON. Both themes: add to `toggles` (after Mayor in Werewolf, after Bodyguard in Mafia), titles/powers (Mafia), emojis, village `roleGroups`, `roleRules`, `turnedTail`, `turnedLog`. Rules text, Werewolf:
  `You start on the village team, with no power. If the werewolves pick you at night and nobody protects you, you don't die: you secretly join them. The narrator taps you on the shoulder on the next night's werewolf turn. From then on you wake, kill and win with the werewolves, and the Seer sees you as a werewolf.`
  Mafia: same with `town team`, `the Mafia`, `the host`, `the Mafia's turn`, `eliminate`, `the Detective sees you as Mafia`.
  Setup: `Role.cursed => _setup.cursed` in `_isOn`; `case Role.cursed: _setup.cursed = on;` in `_turn`.

- [ ] **Step 4: Run** `flutter test test/werewolf_cursed_test.dart test/werewolf_test.dart test/werewolf_rules_test.dart` — expected PASS.

- [ ] **Step 5: Commit** `Add the Cursed and Recruit roles to Werewolf and Mafia setup`.

---

### Task 2: The turn, and team by player

**Files:**
- Modify: `lib/games/werewolf/werewolf_logic.dart` (`WPlayer`, `LogKind`, `WerewolfGame`)
- Test: `test/werewolf_cursed_test.dart`

**Interfaces:**
- Consumes: `Role.cursed` (Task 1).
- Produces: `WPlayer.turnedNight` (`int?`, the night of the bite); `Team get WPlayer.team` (`Team.wolves` when `turnedNight != null`, else `role.team`); `LogKind.turned` (with `seat`); `int? WerewolfGame.newlyTurned` — during `WPhase.night` with `step == NightStep.wolves`, the seat of the living player whose `turnedNight == night - 1`, else null.

- [ ] **Step 1: Write the failing tests** in group `'Cursed at night'`, seats `0 werewolf, 1 Cursed, 2 Doctor, 3 Seer, 4 Bodyguard, 5–6 villagers` (`WerewolfGame.dealt`), with a `night(g, picks)` helper like `werewolf_solo_killers_test.dart`:
  - `the bite turns the Cursed`: pack → 1, Doctor → 2, Bodyguard → 5: `players[1].alive`, `turnedNight == 1`, `team == Team.wolves`, `lastDeaths` empty, last log block has `LogKind.turned` seat 1 and `LogKind.nobodyDied`.
  - `a Doctor save blocks the turn`: pack → 1, Doctor → 1: alive, `turnedNight` null, `team == Team.village`.
  - `a Bodyguard guard blocks the turn`: pack → 1, Bodyguard → 1, Doctor → 2: Bodyguard (4) dead, Cursed unturned; and with Doctor → 4 nobody dies, Cursed unturned.
  - `another killer's pick kills the Cursed`: deal with a Vigilante at seat 6; pack → 1, Vigilante → 1: 1 dead, `turnedNight` null.
  - `voted out unturned, they die as a villager`: `vote(1)` on day 1 → dead, `team == Team.village`.
  - `after turning they are a wolf everywhere`: night 2 pack `choices` excludes 1; Seer → 1 gives `seerSawWolf == true` (and Seer → 1 on night 1 gives `false`); `wolfSeats` contains 1; with a White Werewolf deal on night 2, `choices` at `NightStep.whiteWolf` contains 1.
  - `newlyTurned`: 1 at night 2's wolf step; null at night 2's later steps and at night 3's wolf step.
  - Review Focus 1: 5 players `[w, cursed, v, v, v]`, kill 2 by vote on day 1, bite 1 on night 2 → `winner == Winner.wolves` after `finishMorning()`.
  - Review Focus 3: `skipDeadRoles: true`, seat 0 voted out after 1 turned → next night `step == NightStep.wolves`.
  - Review Focus 4: turned Cursed is the last wolf and `vote(1)` → `winner == Winner.village`.
  - Review Focus 5: after the turning dawn, `g.undone()` (removing the last night tap) then replaying to dawn with the Doctor on 1 → unturned; and `WerewolfGame.replay` of the original taps → `turnedNight == 1`.

- [ ] **Step 2: Run** `flutter test test/werewolf_cursed_test.dart` — expected FAIL.

- [ ] **Step 3: Implement.** Add `turnedNight`, `team`, `LogKind.turned`, `newlyTurned`. Replace every `p.role.team` / `players[i].role.team` in `WerewolfGame` with the player's `team` (`wolfSeats`, `_roleDead`, `_packHasNoTargets`, `choices` for wolves and whiteWolf, Seer answer, `_checkWin`). In `_dawn`, after computing `victim` and before adding it to `deaths`: if `players[victim].role == Role.cursed && turnedNight == null && victim != _doctorPick` and `victim` is not one of `_whitePick`, `_killerPick`, `_shotPick`, set `turnedNight = night`, note `LogKind.turned`, and do not add the death.

- [ ] **Step 4: Run** `flutter test test/werewolf_cursed_test.dart test/werewolf_test.dart test/werewolf_solo_killers_test.dart test/werewolf_mayor_test.dart test/werewolf_undo_test.dart` — expected PASS.

- [ ] **Step 5: Commit** `Turn the Cursed into a werewolf when the pack's bite lands`.

---

### Task 3: The narrator's screens

**Files:**
- Modify: `lib/games/werewolf/werewolf_play.dart` (night step, `_logLine`, notebook, end screen)
- Test: `test/werewolf_cursed_test.dart`

**Interfaces:**
- Consumes: `WPlayer.team`, `WPlayer.turnedNight`, `LogKind.turned`, `WerewolfGame.newlyTurned` (Task 2); `WTheme.turnedTail`, `WTheme.turnedLog` (Task 1).

- [ ] **Step 1: Write the failing widget tests** in group `'Cursed on screen'` (use `pumpPlay`, `tapKey`, `HostSpot` as in `werewolf_solo_killers_test.dart`), deal `[w, Role.cursed, Role.doctor, v, v, v]`, names `A…F`, night 1 pack → 1, Doctor → 2, day 1 no vote:
  - `the wolf turn tells the narrator to tap them`: at night 2's wolf step, `Tap B on the shoulder: they've joined you.` shows (key `ww_turned`); with `WTheme.mafia` (via `WThemeScope` or the screen's theme parameter, as existing Mafia widget tests do) it reads `…they've joined the Mafia.`; at night 3's wolf step it is gone.
  - `the morning says nobody died`: at `HostView.news` after night 1, `Nobody died last night!`.
  - `the notebook and end screen show the turn`: notebook has `😈 B was bitten and turned` and `Cursed → turned night 1`; at `HostView.over` the end screen shows `Cursed → turned night 1` in `WTheme.werewolf.teamTextColor(Team.wolves)`.

- [ ] **Step 2: Run** `flutter test test/werewolf_cursed_test.dart` — expected FAIL.

- [ ] **Step 3: Implement.** Under the wolf step's picks, when `_g.newlyTurned != null`, a line keyed `ww_turned`: `Tap ${_name(seat)} on the shoulder: they've ${t.turnedTail}.` `_logLine`: `LogKind.turned => '${t.roleEmoji(Role.cursed)} $who ${t.turnedLog}'`. Notebook and end screen: role text `${t.roleTitle(p.role)}${p.turnedNight != null ? ' → turned night ${p.turnedNight}' : ''}`, colour `t.teamTextColor(p.team)`.

- [ ] **Step 4: Run** `flutter test` — expected all PASS; `flutter analyze` — no issues.

- [ ] **Step 5: Commit** `Show the Cursed's turn on the narrator's screens`.
