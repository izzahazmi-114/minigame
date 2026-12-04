# White Werewolf and Serial Killer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the White Werewolf and Serial Killer to Werewolf (not Mafia), with their night turns, kill rules and the user's win rules.

**Architecture:** The shared engine `lib/games/werewolf/werewolf_logic.dart` gains two roles, a solo team, two night steps, new log kinds and winners, and the new win check. The Werewolf theme, setup, night screen, notebook and end screen show them. Mafia's theme doesn't list them, so Mafia is unchanged.

**Tech Stack:** Flutter widgets, `flutter_test`, `shared_preferences`.

**Spec:** `docs/superpowers/specs/2026-12-04-werewolf-solo-killers-design.md`

## Global Constraints

- `Role.whiteWerewolf` (title `White Werewolf`, team `Team.wolves`) and `Role.serialKiller` (title `Serial Killer`, new team `Team.solo`). Both off by default; at most one each; Werewolf only.
- Powers: White Werewolf `You kill with the werewolves each night. Every second night you may also kill one of them. You win alone.`; Serial Killer `Each night, kill anyone you like. The werewolves can't kill you. You win alone.`
- Emoji: White Werewolf `🤍`, Serial Killer `🔪`. Team name for `Team.solo`: `On your own`.
- `NightStep` order: `wolves, whiteWolf, serialKiller, silencer, bodyguard, doctor, seer, vigilante` (new ones inserted after `wolves`; Mafia's order is unchanged).
- Step names `White Werewolf`, `Serial Killer`. Lines: `White Werewolf, open your eyes. You may kill one of the other werewolves tonight, or no one.` / `Serial Killer, open your eyes. Choose someone to kill.`
- The `whiteWolf` step happens only on even nights (2, 4, …).
- Setup problem: `The White Werewolf needs at least 2 werewolves.`
- Helpless (in a final 1 against 1): any role except `Role.hunter` and `Role.mayor`.
- End lines: `The White Werewolf wins alone!`, `The Serial Killer wins!`, `Nobody wins.`
- Notebook: `White Werewolf → Ali`, `White Werewolf chose no one`, `Serial Killer → Ali`.
- No-target pack hint (secret roles): `Only werewolves are left, so there is no one to kill. Pretend to wait so nobody can tell.` White Werewolf pass button: `No one tonight`.
- Old saved setups (JSON without the new keys) and old saved games load unchanged.
- Every existing Werewolf and Mafia test passes unchanged.

## Review Focus

1. An odd night where only werewolves are alive: the pack step must not freeze (Task 2 test).
2. The pack picks the Serial Killer and nobody else dies: morning says nobody died, Serial Killer alive (Task 2 test).
3. Doctor saves the White Werewolf's or Serial Killer's target (Task 2 test).
4. The Hunter dies to the Serial Killer and shoots it, leaving nobody → `Winner.nobody` (Task 3 test).
5. Undo across a White Werewolf pass and a Serial Killer kill rebuilds the same game (Task 2 test).

---

### Task 1: Roles and setup

**Files:**
- Modify: `lib/games/werewolf/werewolf_logic.dart` (`Role`, `Team`, `RoleInfo`, `RoleSetup`)
- Test: `test/werewolf_solo_killers_test.dart` (new)

**Interfaces:**
- Produces: `Role.whiteWerewolf`, `Role.serialKiller`, `Team.solo`; `RoleSetup.whiteWerewolf`, `RoleSetup.serialKiller` (bool, default false; JSON keys `whiteWerewolf`, `serialKiller`, missing → false). `wolfSpecials` includes `Role.whiteWerewolf` when on (after godfather/silencer); `specials` includes `Role.serialKiller` when on (after mayor).

- [ ] **Step 1: Write the failing tests**, group `'Solo killers setup'`:
  - `'roles and teams'`: titles, powers per Global Constraints; `whiteWerewolf.team == Team.wolves`; `serialKiller.team == Team.solo`.
  - `'setup deals them when on'`: `(RoleSetup()..wolves = 2..whiteWerewolf = true..serialKiller = true).roles(8)` has one of each, one plain `Role.werewolf`, and 8 roles; off by default.
  - `'the White Werewolf needs 2 werewolves'`: `wolves = 1, whiteWerewolf = true` → `problem(6) == 'The White Werewolf needs at least 2 werewolves.'`; `wolves = 2` → null for 6 players.
  - `'old setups load with both off'`: `RoleSetup.fromJson(RoleSetup().toJson()..remove('whiteWerewolf')..remove('serialKiller'))` → both false; round trip keeps them true.
- [ ] **Step 2: Run** `flutter test test/werewolf_solo_killers_test.dart` — Expected: FAIL (undefined).
- [ ] **Step 3: Implement.** The new problem check goes before `'Too few … for the roles switched on'`. Fix any exhaustive `switch` on `Role`/`Team` the analyzer flags (theme maps fall back already).
- [ ] **Step 4: Run** the new test file plus `flutter test test/werewolf_test.dart test/mafia_test.dart test/werewolf_mayor_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add White Werewolf and Serial Killer roles to the Werewolf engine"`

---

### Task 2: Night turns and kills

**Files:**
- Modify: `lib/games/werewolf/werewolf_logic.dart` (`NightStep`, `LogKind`, `_roleOf`, `steps`, `choices`, `stepCanPass`, `chooseNight`, `_dawn`, step advance)
- Test: `test/werewolf_solo_killers_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces: `NightStep.whiteWolf`, `NightStep.serialKiller`; `LogKind.whiteKill`, `LogKind.whitePass`, `LogKind.killerKill`; `bool get stepNoTargets` (true on the `wolves` step when the pack is alive but `choices` is empty).
- Rules:
  - `steps` includes `whiteWolf` / `serialKiller` when the role is dealt. When moving to the next step, skip `whiteWolf` on odd nights (always, whatever `skipDeadRoles` says), and skip a `wolves` step with no targets when `skipDeadRoles` is true. The first step of a night follows the same skipping.
  - `choices`: `wolves` → living non-`Team.wolves` players (the Serial Killer included); `whiteWolf` → living `Team.wolves` players other than the White Werewolf; `serialKiller` → living players except the Serial Killer.
  - `stepCanPass` also true on `whiteWolf` while the White Werewolf lives. `chooseNight(null)` also allowed when `stepNoTargets`.
  - Dawn: the pack's pick dies unless it's the Serial Killer or the Doctor's pick (Bodyguard rule unchanged); the White Werewolf's and Serial Killer's picks die unless the Doctor's pick; no seat dies twice; deaths in order pack, White Werewolf, Serial Killer, Vigilante.
  - Log: `whiteKill`/`killerKill` with the seat; `whitePass` when the living White Werewolf passes.

- [ ] **Step 1: Write the failing tests**, group `'Solo killers at night'`, 7 players `A..G`, using `WerewolfGame.dealt`:
  - `'odd nights skip the White Werewolf; even nights call it after the pack'`: roles `[werewolf, whiteWerewolf, serialKiller, doctor, seer, villager, villager]` → night 1 steps visited: `wolves, serialKiller, doctor, seer`; night 2: `wolves, whiteWolf, serialKiller, doctor, seer`.
  - `'the White Werewolf may pass or kill another werewolf only'`: night 2 `whiteWolf` choices `== [0]`; `chooseNight(null)` true and logs `whitePass`; in another game picking 0 kills seat 0 at dawn.
  - `'the werewolves cannot kill the Serial Killer'`: pack picks seat 2, Serial Killer picks a villager the Doctor saves → `lastDeaths` empty, log has `nobodyDied`, seat 2 alive.
  - `'the Serial Killer kills anyone; the Doctor can save from it'`: Serial Killer picks seat 0 (a werewolf) → dies; another night Doctor picks the Serial Killer's target → survives.
  - `'the Seer sees the White Werewolf as a werewolf and the Serial Killer as not'`.
  - `'an odd night with only werewolves left does not freeze'`: roles `[werewolf, werewolf, werewolf, whiteWerewolf, villager, villager, villager]`; play night 1 and day 1 with nobody out, set `players[4..6].alive = false` during day 2's vote phase, then `vote(null)` to start night 3 → on the `wolves` step `stepNoTargets` true, `choices` empty, `chooseNight(null)` true, the night moves on (no freeze).
  - `'undo across the new steps rebuilds the same game'`: play to night 2 morning with a White Werewolf pass and a Serial Killer kill; `g.undone()` then re-apply the last tap → same `lastDeaths` and log length.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** per the rules above.
- [ ] **Step 4: Run** the new file plus `test/werewolf_test.dart test/mafia_test.dart test/werewolf_undo_test.dart test/werewolf_mayor_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add the White Werewolf's and Serial Killer's night turns"`

---

### Task 3: Who wins

**Files:**
- Modify: `lib/games/werewolf/werewolf_logic.dart` (`Winner`, `_checkWin`)
- Test: `test/werewolf_solo_killers_test.dart`

**Interfaces:**
- Produces: `Winner.whiteWerewolf`, `Winner.serialKiller`, `Winner.nobody`.
- `_checkWin` order (after the Tanner rule, which stays in `vote`): nobody alive → `nobody`; White Werewolf alive, Serial Killer dead or not dealt, and (alone, or exactly one other living player who is helpless) → `whiteWerewolf`; Serial Killer alive, White Werewolf dead or not dealt, and (alone, or one other helpless) → `serialKiller`; no `Team.wolves` alive and Serial Killer dead or not dealt → `village`; White Werewolf and Serial Killer dead or not dealt and wolves ≥ others → `wolves`; else go on.

- [ ] **Step 1: Write the failing tests**, group `'Solo killers win rules'`. Each case: deal with `WerewolfGame.dealt`, play night 1 to the day, mark every seat that should be gone `alive = false` except one, then `vote(thatSeat)` so the check runs; assert `winner` (or `phase != WPhase.over` for "goes on"):
  - Serial Killer + villager left → `serialKiller`; + regular werewolf → `serialKiller`; + Hunter → goes on; + Mayor → goes on.
  - White Werewolf + villager → `whiteWerewolf`; + 1 ordinary werewolf → `whiteWerewolf`; + 2 ordinary werewolves → goes on; + Serial Killer → goes on.
  - Werewolves outnumber the rest but the Serial Killer lives → goes on; same with the White Werewolf alive → goes on.
  - All werewolves (White included) and the Serial Killer dead → `village`; werewolves dead but Serial Killer alive with 2+ others → goes on.
  - The Serial Killer kills the Hunter at night and the Hunter shoots the Serial Killer, last two → `nobody`.
  - With both roles off, an existing village win and wolves win still happen (one each).
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** `_checkWin` per the order above.
- [ ] **Step 4: Run** the new file plus the existing Werewolf/Mafia tests — Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add the White Werewolf's and Serial Killer's win rules"`

---

### Task 4: Screens

**Files:**
- Modify: `lib/games/werewolf/werewolf_theme.dart` (Werewolf theme only: `toggles` + `Role.whiteWerewolf, Role.serialKiller` after Mayor; emojis; `teams[Team.solo]`; `teamText[Team.solo]` = Tanner's colour; step names and lines)
- Modify: `lib/games/werewolf/werewolf_setup.dart` (`_isOn`, `_turn`; White Werewolf on also calls `_followWolves()`)
- Modify: `lib/games/werewolf/werewolf_play.dart` (pretend path also for `stepNoTargets` with its hint; pass button label `No one tonight` on `whiteWolf`; notebook lines; `_over` cases; `_roleList` order: White Werewolf after Werewolf, Serial Killer after Mayor)
- Test: `test/werewolf_solo_killers_test.dart`

- [ ] **Step 1: Write the failing widget tests** (follow `werewolf_mayor_test.dart`'s screen helpers):
  - `'Werewolf setup shows both switches; Mafia does not'`.
  - `'the Serial Killer's night line and picks show'`: night 1 reaches `Serial Killer, open your eyes. Choose someone to kill.` with every living player but the Serial Killer as a pick.
  - `'the White Werewolf can choose no one'`: night 2 shows `No one tonight`; tapping it moves on and the notebook shows `White Werewolf chose no one`.
  - `'the end screen names the solo winners'`: games ending in each of `whiteWerewolf`, `serialKiller`, `nobody` show the three end lines.
  - `'the pack turn with no one to kill pretends to wait'`: secret roles, only werewolves alive on an odd night → the hint text shows with the pretend countdown.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/werewolf_solo_killers_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer shows only the 3 known infos.
- [ ] **Step 5: Commit** `git commit -m "Show the White Werewolf and Serial Killer in Werewolf's screens"`
