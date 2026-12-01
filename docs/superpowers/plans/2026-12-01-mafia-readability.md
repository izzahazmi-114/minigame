# Mafia Readability Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every Mafia text colour reaches at least 4.5 : 1 contrast on its background.

**Architecture:** The Mafia theme gains a darker day sky, team text colours and a notebook background; screens read text colours from the theme instead of the fixed team colours. Werewolf's values stay as they are.

**Tech Stack:** Flutter, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-01-mafia-readability-design.md`

## Global Constraints

- Mafia day sky `#37474F, #263238, #15191C`; team text `wolves #FFABA5`, `village #A5D6A7`; notebook `#1A1014`.
- Werewolf: day sky, team colours and notebook `#14183A` unchanged.
- WCAG contrast ≥ 4.5 : 1.

## Review Focus

- The winner headline and the Detective's answer on Mafia backgrounds (covered by the contrast test using the same theme getters the screens use).

---

### Task 1: Readable Mafia colours

**Files:**
- Modify: `lib/games/werewolf/werewolf_theme.dart`, `lib/games/werewolf/werewolf_play.dart`
- Test: `test/mafia_test.dart`

**Interfaces:**
- Produces on `WTheme`: `Map<Team, Color> teamText` (default empty), `Color sheet` (default `Color(0xFF14183A)`), `Color teamTextColor(Team t)` → `teamText[t]` or Werewolf's `teamColor(t)`.
- Screens: notebook role names, game-over role names, winner headline and the Detective's 👍/👎 line use `teamTextColor`; notebook sheet uses `sheet`.

- [ ] **Step 1: Write the failing test** `Mafia text is readable on every background`: helper `double contrast(Color a, Color b)` (WCAG relative luminance); assert white on each `WTheme.mafia.daySky` and `nightSky` colour ≥ 4.5; `teamTextColor(Team.wolves)` and `(Team.village)` on `sheet` and on `nightSky.last` and `daySky.first` ≥ 4.5.
- [ ] **Step 2: Run `flutter test test/mafia_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement** the theme fields and screen wiring.
- [ ] **Step 4: Run `flutter test && flutter analyze`.** Expected: all pass, no new issues; `werewolf_test.dart` unchanged.
- [ ] **Step 5: Commit** `Make Mafia's day, vote, notebook and game-over text readable`.
