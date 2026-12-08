# Suggested Roles Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Setup follows a suggested role mix for 5–20 players in Werewolf and Mafia until the narrator customises it.
**Architecture:** Pure suggestion functions in `werewolf_logic.dart`, chosen per theme through a new `WTheme.suggest`; setup applies them while `RoleSetup.suggested` is true.
**Tech Stack:** Flutter, `flutter_test`.
**Spec:** `docs/superpowers/specs/2026-12-08-werewolf-suggested-roles-design.md`

## Global Constraints
- Suggestion tables exactly as in the spec; werewolf count `defaultWolves(n)`; `n` clamped to 5–20.
- Every suggestion passes `RoleSetup.problem(n)` and leaves at least 1 villager.
- Keys: `ww_suggestion` (the line), `ww_suggest` (the button).

## Review Focus
1. Removing names after customising never changes roles (Task 2 test).
2. A narrator who changed only the werewolf count keeps that count, and roles stay put (Task 2 test).
3. Old saved setups (no `suggested` key) load as custom (Task 1 test).

### Task 1: Suggestions in the engine and themes
**Files:** `lib/games/werewolf/werewolf_logic.dart`, `lib/games/werewolf/werewolf_theme.dart`; test `test/werewolf_suggested_roles_test.dart`.
**Produces:** `RoleSetup werewolfSuggestion(int players)`, `RoleSetup mafiaSuggestion(int players)`; `bool RoleSetup.suggested` (default true, JSON `suggested`, missing → false); `void RoleSetup.useRoles(RoleSetup from)` (copies `wolves` and every role flag, not `vigilanteShots` or `suggested`); `WTheme.suggest` (`RoleSetup Function(int)`).
- [ ] Tests: for every n in 5..20 and both functions: `problem(n)` is null and at least 1 villager; the spec's thresholds (e.g. Werewolf 9 → seer, doctor, hunter, cursed, mayor on, tanner off, wolves 2; 12 → all on; Mafia 10 → all on, wolves 3); JSON round trip and missing key → false; `useRoles` copies roles but keeps shots.
- [ ] Run, see FAIL; implement; run PASS; commit.

### Task 2: Setup follows the suggestion
**Files:** `lib/games/werewolf/werewolf_setup.dart`; test as above.
- [ ] Widget tests: adding names to 9 turns on Werewolf's Hunter, Cursed, Mayor and shows `Suggested for 9 players: 🐺2 🔮 🩺 🏹 😈 👑`; Mafia at 10 has every switch on; flipping a switch then adding/removing names leaves switches as set and shows `ww_suggest`; tapping it restores the suggestion and hides the button; changing the werewolf count by hand keeps the count and roles when names change; no line below 5 names.
- [ ] Run, see FAIL; implement; run full suite PASS; commit.
