# Werewolf and Mafia Rule Book Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Rules page in Werewolf and Mafia, reachable from setup and from the narrator's screen at any time, explaining how to play and every role of that game.

**Architecture:** The text lives in `WTheme` (new fields) so each game keeps its words. A new `RulesScreen` widget in `lib/games/werewolf/werewolf_rules.dart` renders it from the theme; setup and play push it with `Navigator.push`, wrapped in `WThemeScope`.

**Tech Stack:** Flutter widgets, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-04-werewolf-rule-book-design.md` — the "Text — Werewolf" and "Text — Mafia" sections are the exact copy (headings and sentences verbatim, including the two Night order / all-kills bullets).

## Global Constraints

- Page titles: `📖 Werewolf rules`, `📖 Mafia rules`. Section headings: `How to play`, `The roles`.
- Werewolf role groups (heading, roles in order): `Village team` [villager, seer, doctor, hunter, mayor]; `Werewolf team` [werewolf, whiteWerewolf]; `On their own` [tanner, serialKiller]. 9 roles.
- Mafia groups: `Town team` [villager, seer, doctor, vigilante, bodyguard]; `Mafia team` [werewolf, godfather, silencer]. 8 roles. Role names come from `theme.roleTitle` (Civilian, Detective, Mafia…).
- Group heading colour: the group's team text colour (`On their own` uses `Team.tanner`).
- Notes: Werewolf `Not every role is in every game. The narrator chooses which roles to use.`; Mafia the same with `host`.
- The page shows no player names and no game state; opening and closing it never changes the game.
- Buttons: setup `📖 Rules` (key `ww_rules_setup`) at the top of the setup list; narrator screen an `IconButton` (key `ww_rules`, icon `Icons.help_outline`, tooltip `Rules`) in the top row in place of the right-hand `SizedBox(width: 48)`, shown whenever the notebook button is.

## Review Focus

1. Opening Rules mid-night (pretend countdown running) and coming back: same step, countdown not reset to a state that skips a role (Task 2 test).
2. Opening Rules on the role-reveal hand-off or end screen: no crash; where the notebook is hidden (`over`), Rules is hidden too (Task 2).
3. Mafia page contains none of: `wolf`, `Wolf`, `village`, `Village`, `Seer`, `narrator` (Task 1 test).
4. Long role text on a small screen scrolls; nothing overflows (Task 1 test at 320×568).
5. Every role in a group has a picture or its emoji fallback (Task 1 test).

---

### Task 1: Rules text and page

**Files:**
- Modify: `lib/games/werewolf/werewolf_theme.dart` (new `WTheme` fields + values for both themes)
- Create: `lib/games/werewolf/werewolf_rules.dart`
- Test: `test/werewolf_rules_test.dart` (new)

**Interfaces:**
- Produces:
  - `WTheme` fields: `final List<(String, String)> howToPlay;` (heading, text), `final List<(String, Team, List<Role>)> roleGroups;`, `final Map<Role, String> roleRules;`, `final String rolesNote;`, `String get rulesTitle => '📖 $title rules';`
  - `class RulesScreen extends StatelessWidget { const RulesScreen({super.key}); }` — reads `WThemeScope.of(context)`; a `Scaffold` with back arrow, the game's night sky background, a scrolling list: title, `How to play` + each `(heading, text)`, `The roles` + each group (heading in team colour, then per role `RoleArt`-sized picture (use the existing picture widget from `werewolf_style.dart`, small height ~84) + name + `roleRules[role]`), then `rolesNote`.
- `howToPlay` and `roleRules` text: copied from the spec. The `How to play` bullets become `(heading, text)` pairs (heading = the bold words without the full stop, e.g. `('The goal', 'A village is hiding werewolves. …')`).

- [ ] **Step 1: Write the failing tests**, group `'Rules page'`, pumping `MaterialApp(home: WThemeScope(theme: X, child: RulesScreen()))` for each theme:
  - `'lists every Werewolf role and no other'`: each of the 9 role titles found once in the roles part (scroll with `scrollUntilVisible`); `Godfather`, `Detective`, `Civilian` not found; title `📖 Werewolf rules`.
  - `'lists every Mafia role in Mafia words'`: 8 titles found; no text containing `wolf`, `Wolf`, `village`, `Village`, `Seer`, `narrator` anywhere (collect all `Text` data while scrolling to the end).
  - `'every role has rules text and a picture or emoji'`: unit check — for both themes, every role in `roleGroups` has a non-empty `roleRules` entry; groups contain no duplicates.
  - `'night order and the all-kills line are there'`: Werewolf finds `Night order` and text containing `Werewolves → White Werewolf`; Mafia finds `Mafia → Silencer`.
  - `'fits a small phone'`: at `t.view.physicalSize = Size(320, 568)` with `devicePixelRatio = 1`, scroll to the end; `t.takeException()` is null.
  - `'readable'`: every group heading colour has contrast ≥ 4.5 against every colour of the theme's `nightSky` (reuse the contrast helper style of `mafia_test.dart`).
- [ ] **Step 2: Run** `flutter test test/werewolf_rules_test.dart` — Expected: FAIL (`RulesScreen` undefined).
- [ ] **Step 3: Implement** the fields (const values in both themes) and `RulesScreen`.
- [ ] **Step 4: Run** `flutter test test/werewolf_rules_test.dart test/mafia_test.dart test/werewolf_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add the Werewolf and Mafia rules page"`

---

### Task 2: Open it from setup and from the narrator's screen

**Files:**
- Modify: `lib/games/werewolf/werewolf_setup.dart` (button at the top of the setup list)
- Modify: `lib/games/werewolf/werewolf_play.dart` (icon in the top row)
- Test: `test/werewolf_rules_test.dart`

**Interfaces:**
- Consumes: `RulesScreen` (Task 1).
- Both buttons: `Navigator.of(context).push(MaterialPageRoute(builder: (_) => WThemeScope(theme: <current theme>, child: const RulesScreen())))`.

- [ ] **Step 1: Write the failing tests:**
  - `'setup opens the rules for its own game'`: `WerewolfScreen()` → tap `ww_rules_setup` → `📖 Werewolf rules` shows; back (`t.pageBack()`) → setup still shows; same with `WerewolfScreen(theme: WTheme.mafia)` → `📖 Mafia rules`.
  - `'the narrator can open the rules mid-game and come back to the same spot'`: pump `WerewolfPlay` (as in `werewolf_solo_killers_test.dart`'s `pumpPlay`) with a dealt game; go to a night step (`ww_next`); record the step line text and `g.taps.length`; tap `ww_rules` → rules title shows and no player name (`A`…`F`) is found as a whole text; `pageBack()` → same step line, same `g.taps.length`.
  - `'rules button hides with the notebook on the end screen'`: game over (as in the solo-killers end-screen test) → neither `ww_notebook` nor `ww_rules` found.
- [ ] **Step 2: Run** — Expected: FAIL (keys not found).
- [ ] **Step 3: Implement** both buttons per Global Constraints.
- [ ] **Step 4: Run** `flutter test test/werewolf_rules_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer only the 3 known infos.
- [ ] **Step 5: Commit** `git commit -m "Open the rules from setup and from the narrator's screen"`
