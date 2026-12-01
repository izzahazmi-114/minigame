# Undo and resume for Werewolf and Mafia: design

## Intent

The host runs the whole game on one phone. Two things can ruin a game
today:

- **A wrong tap** (wrong kill, save, check, vote) can't be taken back: the
  engine only moves forward.
- **The app closing** (phone locks and the OS kills it, a call, a crash)
  loses the game; only player names are saved.

Both games share the engine and host screens, so both get both fixes.

## Goals

1. **Undo, as far back as needed** (user's choice B). Each press takes
   back one host tap and returns to the screen where that tap was made,
   with the choice open again. The host judges whether undoing something
   already said aloud is fair.
2. **Resume.** After every tap the game is saved on the phone. Opening
   Werewolf (or Mafia) with an unfinished game offers to continue it on
   the same screen.

## Non-goals

- Redo. Undo is one way; the host simply taps again.
- Undo during the role reveal (pass-the-phone) or of setup choices.
- Saving more than one unfinished game per theme; syncing between phones.

## Anti-goals

- Undo or resume getting the game subtly wrong (a forgotten Silencer pick,
  Vigilante shots, a Mayor reveal, the night log). Replay must rebuild the
  exact same game.
- Resume showing anything secret in front of players: the resume card says
  only the night/day number and player count, never roles.
- Werewolf words in Mafia (the existing sweep test must still pass).
- Changing game rules or flow when undo is never pressed.

## Approaches

1. **Save the list of taps and replay it (chosen by the user).** A game
   is: names, dealt roles (in seat order), setup options, and the host's
   taps in order. Undo drops the last tap and replays the rest on a fresh
   `WerewolfGame.dealt(...)`. Saving writes that list after every tap.
   One mechanism for both features; new roles or engine fields need no
   extra save code because replay rebuilds them.
2. Save a full copy of the engine after each tap. Rejected: every field,
   now and future, must be serialized by hand; one forgotten field breaks
   undo and resume silently.
3. In-memory copies for undo, separate JSON for resume. Rejected: two
   mechanisms, same forgotten-field risk.

## Design

### Taps (engine)

Every engine-changing host action becomes one recorded tap:

| Tap | Engine call |
|---|---|
| night pick (seat or none) | `chooseNight(seat)` |
| morning news done | `finishMorning()` |
| Hunter shot | `hunterShoot(seat)` |
| vote (seat or nobody) | `vote(seat)` |
| re-vote between seats | `startRevote(seats)` |
| tie, nobody out | `tie()` |
| skip vote | `skipVote()` |
| Mayor reveals | `revealMayor()` |

Replay must be deterministic: the deal's randomness happens once (the
shuffle), and the dealt roles are what gets saved, so nothing random runs
during replay. A tap the engine ignores (out of phase, invalid seat) must
not be recorded.

### Screen

- Each tap also records the host screen it was made on and the screen
  state needed to show it again (e.g. the tie picker's ticked players, the
  stillTie flag, the day number shown on the "voted out" card). Undo
  returns to the screen the undone tap was made on.
- Screen-only moves ("Next" on close-your-eyes, the talk screen moving to
  the vote) are not taps and are not undone on their own: undoing jumps
  back over them to the screen of the last real tap.
- **Undo button**: on every host screen once at least one tap exists,
  including the game-over screen. Small, out of the way of the pick
  buttons, labeled with what it will undo in the game's words, e.g.
  "↶ Undo: Doctor → Ben", "↶ Undo: vote → Chong". No confirm (the label
  is the safeguard). *(Builder's call: exact wording and placement.)*
- Timers (talk, last words, the pretend-wait for dead roles) start over
  when undo or resume lands on their screen.
- Sounds don't replay during replay.

### Saving

- Saved after every tap and every screen change, under one key per theme
  (Werewolf and Mafia separately), using SharedPreferences like the names.
- Contents: a format version, names, dealt roles, options, the setup
  (for Play again / New players), the taps, the current screen and its
  state. Also the stage: during the role reveal, which player is next.
- If loading fails or the version is unknown, the save is ignored and
  deleted quietly.
- Deleted when: the host picks Quit in the quit dialog, starts a new game
  (Start new, Play again, New players), or leaves a finished game.

### Resume

- Opening Werewolf/Mafia with a save shows, at the top of setup, a card:
  "Unfinished game · Night 2 · 8 players" with **Continue** and **Start
  new**. *(Builder's call: wording/look, using the theme's words.)*
- Continue rebuilds the game by replay and opens the saved screen. If the
  save was made during the role reveal, it opens at "pass the phone to
  <next player>" (a player mid-look starts their look again).
- The quit dialog's text says the game will be lost (it is, since Quit
  deletes the save). Closing the app without Quit keeps it.

## Testing

- Engine: for games covering every role and tap kind, replaying the first
  n taps gives the same state (alive, phase, step, shots, Mayor, silenced,
  log) as playing them live; undo after each tap equals the game with one
  tap fewer.
- Save round-trip: save → load → identical game and screen.
- Widget: a wrong night pick undone returns to that step with the choice
  open; resume after a fresh screen shows the card and continues on the
  saved screen; Quit removes the save.

## Left to the builder

- Data shapes for taps and the save format; where the replay code lives
  (engine-side recorder vs. a wrapper), wording, layout.
