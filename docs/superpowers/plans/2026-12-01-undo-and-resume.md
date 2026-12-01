# Undo and Resume Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The host can undo any number of taps, and an unfinished Werewolf or Mafia game survives the app closing.

**Architecture:** The engine records every host action as a `Tap` and can rebuild itself by replaying taps on the dealt roles; undo = replay all but the last. The play screen records, for each tap, the host screen it was made on (`HostSpot`), so undo lands there. A `WSave` (names, roles, setup, options, taps, spots, current spot, reveal progress) is written to SharedPreferences after every change and offered back on the setup page.

**Tech Stack:** Flutter, shared_preferences, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-01-undo-and-resume-design.md`

## Global Constraints

- Both games; one save per theme: keys `werewolf_game` and `mafia_game`.
- Undo goes back as far as the host wants, one tap per press, no confirm, no redo. Shown on every host screen (game-over included) once a tap exists, labeled with what it undoes in the theme's words.
- Screen-only moves ("Next", timers running out) are not taps.
- Timers restart in full on landing via undo or resume. No sounds during replay.
- The resume card shows only Night/Day number (or "Roles being dealt") and player count. Never roles.
- Save deleted on: Quit in the quit dialog, Start new, Play again, New players, leaving a finished game. Unknown version or unreadable save: ignored and deleted.
- No Werewolf words in Mafia (the existing sweep test in `test/mafia_test.dart` must pass).
- Game flow unchanged when undo is never pressed: all existing tests pass.

## Review Focus

- A corrupt or old-version save must not crash the setup page (test `a broken save is ignored and deleted`, Task 3).
- Undo inside the full `WerewolfScreen` must not reset the play screen to night 1 (play's key must not change when the game object is replaced; test `undo keeps the place inside the full screen`, Task 4).
- Undoing the vote that ended the game returns to the vote with the game running again (test `undo from game over`, Task 2).
- Undoing back to the first tap hides the Undo button; undoing a Mayor reveal brings the Mayor button back (tests `undo all the way back`, `undo a mayor reveal`, Task 2).
- Resuming on a timer screen shows the full time, not 0:00 (test `resume on the talk screen restarts the timer`, Task 4).

---

### Task 1: Engine taps and replay

**Files:** Modify `lib/games/werewolf/werewolf_logic.dart`; Test `test/werewolf_undo_test.dart` (new).

**Interfaces (produces):**
- `enum TapKind { night, morning, hunter, vote, revote, tie, mayor }`
- `class Tap` (const): `final TapKind kind; final NightStep? step; final int? seat; final List<int> seats;` named constructors `Tap.night(NightStep step, int? seat)`, `Tap.morning()`, `Tap.hunter(int seat)`, `Tap.vote(int? seat)`, `Tap.revote(List<int> seats)`, `Tap.tie()`, `Tap.mayor()`; `Map<String, Object?> toJson()` and `factory Tap.fromJson(Map<String, Object?> j)` using short keys and enum `.name`.
- `WerewolfGame.dealtRoles` (`List<Role>`, seat order) and `WerewolfGame.startingShots` (`int`), set by `.dealt`.
- `WerewolfGame.taps` (`List<Tap>`, unmodifiable view; only applied taps).
- `bool apply(Tap tap)`: runs the matching engine call (`chooseNight`, `finishMorning`, `hunterShoot`, `vote`, `startRevote`, `tie`, `revealMayor`); returns true and records the tap only if the game changed. A `night` tap whose `step` isn't the current `step` returns false.
- `static WerewolfGame replay(List<String> names, List<Role> roles, List<Tap> taps, {bool skipDeadRoles = false, int vigilanteShots = 1})`: `.dealt` then `apply` each.
- `WerewolfGame undone()`: a new game from `replay` of all taps but the last (same names, `dealtRoles`, `skipDeadRoles`, `startingShots`). Throws `StateError` when `taps` is empty.

To know whether a call changed the game, make the existing action methods return `bool` (false on each early `return`); existing callers that ignore the result stay valid. `skipVote()` is unused by the screens; leave it as is and do not add a tap for it.

- [ ] **Step 1: Failing tests** in `test/werewolf_undo_test.dart`. Add a test helper `String state(WerewolfGame g)` that joins: each player's alive flag, `phase`, `step`, `night`, `shotsLeft`, `silenced`, `revealedMayor`, `canRevealMayor`, `hunter`, `winner`, `revote`, `lastDeaths`, `seerSawWolf`, and every log block's `night/number` with each line's `kind/seat/seats/sawWolf/shotsLeft`. Tests:
  - `replay rebuilds the same game`: a Mafia game `[godfather, silencer, bodyguard, doctor, seer, vigilante, v, v]` (shots 2) and a Werewolf game `[werewolf, seer, doctor, hunter, mayor, tanner, v, v]` each played live through two nights and days using every tap kind (night picks incl. a Vigilante pass, morning, Mayor reveal, a re-vote then a vote, a tie, a Hunter shot). After every applied tap, `state(WerewolfGame.replay(names, g.dealtRoles, g.taps, vigilanteShots: …))` equals `state(g)`.
  - `undone is the game one tap earlier`: after each tap n, `state(g.undone())` equals the state recorded after tap n-1 (the fresh game for n = 1).
  - `ignored taps are not recorded`: `apply(Tap.vote(0))` at night, `apply(Tap.night(NightStep.seer, 1))` during the wolves step, `apply(Tap.hunter(1))` with no Hunter all return false; `taps` stays empty.
  - `undo a mayor reveal`: after `apply(Tap.mayor())`, `g.undone().canRevealMayor` is true and `revealedMayor` is null.
  - `taps survive json`: every kind round-trips through `jsonDecode(jsonEncode(tap.toJson()))` to an equal `Tap` (compare `kind`, `step`, `seat`, `seats`).
  - `undone with no taps throws`: `expect(() => g.undone(), throwsStateError)`.
- [ ] **Step 2: Run `flutter test test/werewolf_undo_test.dart`.** Expected: FAIL (no `Tap`).
- [ ] **Step 3: Implement** the interfaces above in `werewolf_logic.dart`.
- [ ] **Step 4: Run `flutter test`.** Expected: all pass (new and existing).
- [ ] **Step 5: Commit** `Record the host's taps and rebuild a game by replaying them`.

---

### Task 2: Undo on the host screen

**Files:** Create `lib/games/werewolf/werewolf_save.dart`; Modify `lib/games/werewolf/werewolf_play.dart`; Test `test/werewolf_undo_test.dart`.

**Interfaces:**
- Consumes: Task 1's `Tap`, `apply`, `undone`, `taps`.
- Produces (in `werewolf_save.dart`):
  - `enum HostView` = the current private `_View` values, made public and moved here (`announce, nightIntro, nightStep, seerAnswer, closeEyes, wake, news, hunter, shot, talk, vote, tiePick, revote, lastWords, voted, over`); `werewolf_play.dart` uses it in place of `_View`.
  - `class HostSpot` (const): `final HostView view; final int day; final List<int> tied; final String? tieEnd; final NightStep? closing;` with `toJson()` / `HostSpot.fromJson(...)`. It is everything the play screen needs to show a screen again besides the game.
- Produces (on `WerewolfPlay`): new optional params `List<HostSpot> spots = const []` (one per tap in `game.taps`: the spot the tap was made on), `HostSpot? spot` (screen to open on; default = today's start: announce or nightIntro), and `void Function(WerewolfGame game, List<HostSpot> spots, HostSpot spot)? onProgress`, called after every screen change, tap, and undo.

The play state now owns the game: `late WerewolfGame _g = widget.game;` (replace `g => widget.game`). Every engine call in the screen goes through one helper `bool _tap(Tap t)`: capture the current spot, `_g.apply(t)`, and if it returns true push that spot onto `_spots`. `_undo()`: `_g = _g.undone()`, pop the last spot, restore `_view/_day/_tied/_tieEnd/_closing` from it, then `_go(view)` (so pretend/talk/last-words timers restart). Sounds play only from user taps, never from undo. The timer callbacks that switch `_view` directly (talk → vote, last words → voted) also call `onProgress`.

Undo button: `_quiet('ww_undo', '↶ Undo: <label>', _undo)` below the body on every view once `_g.taps` is non-empty, including `over` (below New players). Labels, using `t.stepName` / `t.roleTitle` / names:
- night with seat: `'<stepName> → <name>'`; night with null: `'<stepName>: no pick'`
- morning: `'morning news'`; hunter: `'<Hunter title> shot → <name>'`
- vote with seat: `'vote → <name>'`; vote null: `'vote: nobody out'`
- revote: `'re-vote'`; tie: `'tie: nobody out'`; mayor: `'<Mayor title> reveal'`

- [ ] **Step 1: Failing widget tests** (pump `WerewolfPlay` like `pumpPlay` in `test/werewolf_test.dart`, roles `[werewolf, seer, doctor, villager, villager]`, names A–E):
  - `undo a wrong night pick`: Next, pick C (`ww_pick_2`) as the wolves' target, then on close-eyes `ww_undo` shows `'↶ Undo: Werewolves → C'` (use the werewolf theme's actual `stepName(NightStep.wolves)`); tap it → the wolves' step line and `ww_pick_2` are showing again; pick D → the night log in the game has target D only.
  - `undo jumps over next-only screens`: after the Doctor's pick and its close-eyes Next, undo returns to the Doctor's step, not close-eyes.
  - `undo all the way back`: one tap, one undo → `ww_undo` is gone and the screen is the wolves' step.
  - `undo a re-vote`: tick B and C on the tie picker, Re-vote, Undo → tie picker with B and C still ticked.
  - `undo from game over`: play to a vote that ends the game; Undo → vote screen, `ww_play_again` gone, `game.winner` null.
  - `undo a mayor reveal` (with a Mayor dealt): tap `ww_mayor`, Undo → `ww_mayor` showing again.
  - `onProgress reports each tap`: callback receives `spots.length == game.taps.length` after every tap.
  - Mafia: in `test/mafia_test.dart`'s existing word sweep, also make an undo label visible (one night pick) so the sweep covers it.
- [ ] **Step 2: Run `flutter test test/werewolf_undo_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement** `werewolf_save.dart` (`HostView`, `HostSpot` only) and the play-screen changes above.
- [ ] **Step 4: Run `flutter test`.** Expected: all pass.
- [ ] **Step 5: Commit** `Let the host undo any tap`.

---

### Task 3: The save format and storage

**Files:** Modify `lib/games/werewolf/werewolf_save.dart`, `lib/games/werewolf/werewolf_logic.dart` (RoleSetup json), `lib/games/werewolf/werewolf_setup.dart` (WOptions json), `lib/games/werewolf/werewolf_theme.dart`; Test `test/werewolf_undo_test.dart`.

**Interfaces (produces):**
- `RoleSetup.toJson()` / `RoleSetup.fromJson(Map)` covering every field (`wolves`, the ten role flags, `vigilanteShots`); `WOptions.toJson()` / `WOptions.fromJson(Map)` (`talkMinutes`, `revealOnDeath`, `announceRoles`, `lastWords`).
- `WTheme.saveKey` (`String`, required): `'werewolf_game'` / `'mafia_game'`.
- `class WSave`: `static const int version = 1;` fields `List<String> names; List<Role> roles; RoleSetup setup; WOptions options; bool revealing; int revealIndex; List<Tap> taps; List<HostSpot> spots; HostSpot? spot;` with `toJson()` (includes `version`) and `static WSave? fromJson(Object? j)` (null on any error or other version). `WerewolfGame game()` = `WerewolfGame.replay(names, roles, taps, skipDeadRoles: options.revealOnDeath, vigilanteShots: setup.vigilanteShots)`.
- `Future<WSave?> loadWerewolfGame(String key)` (deletes the key and returns null when unreadable), `Future<void> saveWerewolfGame(String key, WSave s)`, `Future<void> clearWerewolfGame(String key)`. All swallow storage errors like `saveWerewolfNames`.

- [ ] **Step 1: Failing tests:**
  - `setup and options survive json`: a RoleSetup with every flag flipped from default and `vigilanteShots: 3`, and WOptions `(4, false, true, 15)`, round-trip equal field by field.
  - `a save survives storage`: play a few taps, build a `WSave`, `saveWerewolfGame('werewolf_game', s)`, `loadWerewolfGame` → `state(loaded.game())` equals `state(original)` (Task 1 helper), and `spots`, `spot`, `revealing`, `revealIndex` match.
  - `a broken save is ignored and deleted`: mock prefs `{'werewolf_game': 'not json'}` and separately `{'werewolf_game': '{"version": 99}'}` → load returns null and the key is gone.
- [ ] **Step 2: Run `flutter test test/werewolf_undo_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement.** Store the save as one JSON string (`prefs.setString`).
- [ ] **Step 4: Run `flutter test`.** Expected: all pass.
- [ ] **Step 5: Commit** `Save an unfinished Werewolf or Mafia game`.

---

### Task 4: Save, resume and clear in the game screen

**Files:** Modify `lib/games/werewolf/werewolf_screen.dart`, `lib/games/werewolf/werewolf_reveal.dart`; Test `test/werewolf_undo_test.dart`.

**Interfaces:**
- Consumes: Task 2's `WerewolfPlay(spots:, spot:, onProgress:)`; Task 3's `WSave`, load/save/clear, `theme.saveKey`.
- Produces: `WerewolfReveal` gains `int startIndex = 0` and `ValueChanged<int>? onProgress` (called with the next player's index each time "Got it" moves on).

`_WerewolfScreenState`:
- `initState` loads the save; while on the setup stage with a save, show above `WerewolfSetup` a card (key `ww_resume`) reading `'Unfinished game · <when> · <n> players'`, where `<when>` is `'Roles being dealt'` when `revealing`, `'Game over'` when the game has a winner, `'Day <spot.day>'` when `spot.view` is a day view (same set as the play screen's `_isDay`), else `'Night <game.night>'`; buttons **Continue** (`ww_continue`) and **Start new** (`ww_start_new`, clears the save and hides the card).
- Continue: rebuild the game with `save.game()`, restore names/setup/options, and open the reveal at `revealIndex` or the play screen with `spots` and `spot`.
- Write the save on `_start` (revealing, index 0), on every reveal `onProgress`, on leaving the reveal (revealing false, no taps, no spot), and on every play `onProgress`. Keep `_game` updated from `onProgress` (the quit check reads it).
- Play's key: replace `ObjectKey(_game)` with a `ValueKey<int>` counter bumped on each `_start` and Continue, so replacing the game on undo doesn't rebuild the play screen.
- Clear the save on Quit, `_start` of a new game (before writing the new one), Play again, New players, and when back is pressed on a finished game.
- Quit dialog text: `'Everyone will lose their roles and the game can't be continued.'`

- [ ] **Step 1: Failing widget tests** (mock prefs with 5 names as in `the screen follows the reveal setting`):
  - `resume where the host left off`: Start, go through the reveal for all 5, play two night picks; `pumpWidget(Container())` then pump `WerewolfScreen` again → `ww_resume` shows `'Unfinished game · Night 1 · 5 players'`; Continue → the same night step as before; `ww_undo` works.
  - `resume in the middle of the reveal`: after 2 players have seen their role, re-pump → card says `'Roles being dealt'`; Continue → `'Pass the phone to Cai'`.
  - `resume on the talk screen restarts the timer`: reach the talk screen, let 10 s pass, re-pump and Continue → `ww_timer` shows `'3:00'`.
  - `undo keeps the place inside the full screen`: in `WerewolfScreen`, on night 1's second step, Undo → the first step (not the announce or night-intro screen).
  - `quit deletes the save`: back → Quit → re-pump → no `ww_resume`. Also `start new deletes the save`.
  - `Mafia has its own save`: a Werewolf save doesn't show a card on `WerewolfScreen(theme: WTheme.mafia)`.
- [ ] **Step 2: Run `flutter test test/werewolf_undo_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement** the changes above.
- [ ] **Step 4: Run `flutter test` and `flutter analyze`.** Expected: all pass, no new issues.
- [ ] **Step 5: Commit** `Resume an unfinished game, and forget it on quit or a new game`.
