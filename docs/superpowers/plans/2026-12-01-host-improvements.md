# Host Improvements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Night log, role announcement, tie re-vote, last words, silence reminder and plural grammar for Mafia and Werewolf.

**Architecture:** The engine records a log and runs the re-vote; `WOptions` gains two settings with theme defaults; the host screens add the new cards.

**Tech Stack:** Flutter, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-01-host-improvements-design.md`

## Global Constraints

- Applies to both games. Announce default: Mafia on, Werewolf off. Last words: Off/15/30/60 s, default 30, Skip and +10 s, day vote-outs only, before the role line.
- One re-vote between tied players (at least 2); a second tie = nobody out.
- Log only in the host's notebook, in the theme's role words. No Werewolf words in Mafia.

## Review Focus

- Re-vote with fewer than 2 tied picked (button disabled; test `a re-vote needs two tied players`).
- Last words for a voted-out Hunter: words first, then the shot (test `last words come before the Hunter shoots`).
- Log for a dead role's pretend step: no fake pick logged (test `the log skips steps nobody took`).

---

### Task 1: Engine log and re-vote

**Files:** Modify `lib/games/werewolf/werewolf_logic.dart`; Test `test/host_extras_test.dart` (new).

**Interfaces (produces):**
- `enum LogKind { target, silence, guard, save, check, shot, pass, died, nobodyDied, votedOut, tie, skipped, mayor, hunterShot }`
- `class LogLine { final LogKind kind; final int? seat; final bool? sawWolf; final int? shotsLeft; }`
- `class LogBlock { final bool night; final int number; final List<LogLine> lines; }`
- `WerewolfGame.log` (`List<LogBlock>`, oldest first; a night block opens at each night, a day block when the day starts).
- `WerewolfGame.revote` (`List<int>?`); `void startRevote(List<int> tied)` (day only, ≥ 2 living seats; `choices` becomes `tied`); `vote(null)` during a re-vote logs `tie` and ends the day; `void skipVote()` logs `skipped` and ends the day; plain `vote(null)` keeps working as before.

- [ ] **Step 1: Failing tests:** `the log records a night` (wolves, doctor save, seer check with result, died / nobodyDied), `the log skips steps nobody took` (dead role step passed with null: no line), `the log records the day` (votedOut, mayor, hunterShot), `a re-vote limits the choices to the tied players`, `a second tie means nobody is out`, `a re-vote needs two tied players`.
- [ ] **Step 2: Run `flutter test test/host_extras_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run `flutter test test/host_extras_test.dart test/werewolf_test.dart test/mafia_test.dart test/werewolf_mayor_test.dart`.** Expected: PASS.
- [ ] **Step 5: Commit** `Log each night and day, and allow a tie re-vote`.

### Task 2: Options and host screens

**Files:** Modify `werewolf_theme.dart` (`bool announceByDefault`: Werewolf false, Mafia true), `werewolf_setup.dart` (`WOptions.announceRoles`, `WOptions.lastWords = 30`; switch `ww_announce_toggle`; stepper `ww_words_minus`/`ww_words_plus` cycling 0/15/30/60 shown as `Off`/`15 s`…), `werewolf_play.dart`; Test `test/host_extras_test.dart`.

**Screens:** announcement card first when on (`ww_next` continues to night intro); news card plural `were`; silence line on talk and vote; vote screen `ww_tie` (It's a tie) and `ww_no_one` (Skip: nobody is out); tie picker `ww_tied_<seat>` + `ww_revote` (enabled at ≥ 2) + `ww_no_one`; re-vote screen picks + `ww_still_tie`; last-words card `ww_words_timer`, `ww_words_skip`, `ww_words_more` before the voted-out card; notebook log section `ww_log` under the players, newest first.

- [ ] **Step 1: Failing widget tests:** `two deaths read "were killed"`, `the silence reminder stays all day`, `Mafia announces its roles, Werewolf does not by default`, `a tie can go to a re-vote`, `a re-vote needs two tied players`, `last words come before the role, and can be skipped`, `last words come before the Hunter shoots`, `last words can be turned off`, `the notebook shows the night log in Mafia words`.
- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run `flutter test && flutter analyze`.** Expected: all pass (update older tests only where the vote screen's tie button or the new last-words card changes their tap path; log each such change as a ruling); no new issues.
- [ ] **Step 5: Commit** `Add the night log, role announcement, tie re-vote and last words`.
