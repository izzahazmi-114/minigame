# Werewolf Mayor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An optional Mayor in Werewolf whose hand counts as two after they reveal.

**Architecture:** Engine gains `Role.mayor` and a revealed-Mayor seat; the Werewolf theme lists the Mayor in setup; the narrator's talk and vote screens get a reveal button and a reminder.

**Tech Stack:** Flutter, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-01-werewolf-mayor-design.md`

## Global Constraints

- Mayor: Village team, at most 1, Werewolf setup only, off by default, emoji 👑.
- Reveal button `ww_mayor` label `👑 Mayor reveals`, shown on talk and vote screens only while the Mayor is alive and unrevealed.
- After reveal: say `<name> is the Mayor!`; vote screen line `👑 <name> is the Mayor: their hand counts as two.` while the Mayor is alive.
- Werewolf with the Mayor off is unchanged; Mafia never offers the Mayor.

## Review Focus

- Revealing at night or twice (engine ignores; test `the mayor reveals only by day, once`).
- The reminder after the Mayor dies (test `the reminder ends when the Mayor dies`).

---

### Task 1: Mayor

**Files:** Modify `lib/games/werewolf/werewolf_logic.dart`, `werewolf_theme.dart`, `werewolf_setup.dart`, `werewolf_play.dart`; Test `test/werewolf_mayor_test.dart` (new), `test/mafia_test.dart` (theme toggles list).

**Interfaces (produces):** `Role.mayor` (appended; team village; title `Mayor`); `RoleSetup.mayor = false` (in `specials`); `WerewolfGame.canRevealMayor` (day, Mayor alive, not yet revealed); `void revealMayor()`; `int? get revealedMayor` (seat while alive and revealed).

- [ ] **Step 1: Write failing tests:** engine (`the mayor reveals only by day, once`, `the reminder ends when the Mayor dies`, `setup deals one mayor when on`); widgets (`the narrator can reveal the Mayor and the vote screen reminds`, `no Mayor button without a Mayor`, `Werewolf setup offers the Mayor, Mafia does not`).
- [ ] **Step 2: Run `flutter test test/werewolf_mayor_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run `flutter test && flutter analyze`.** Expected: green, no new issues.
- [ ] **Step 5: Commit** `Add the Mayor to Werewolf`.
