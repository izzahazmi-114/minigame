# Monsoon Run, Batik Painter and Lompat Getah: design

## Intent

Add three new fun, quick mini games with a Malaysian flavour to the
Malaysian games section of the home screen. They should feel like the rest of
the app: fast, arcade-style, easy to pick up, with a best score to beat.

## Goals

- Three playable games, each with a home-screen card, tips, best score and
  results stats.
- Each fits the existing pattern: a pure rules class (no drawing code) plus a
  Flame game class using the `MiniGame` mixin.
- Unit tests for each rules class.

## Non-goals

- No new sound files (reuse the existing `Sfx` list).
- No image assets; everything is drawn on the canvas, like the other games.
- No online play or computer opponent for Lompat Getah.

## Anti-goals

- Batik Painter must not be a slow colouring book. The user chose the fast,
  reflex version.
- No game should end by surprise without the player seeing why (water,
  bleed, band touch must each show clear feedback).

## Constraints

- Flutter + Flame, same as the project. Logic in `<name>_logic.dart`, game in
  `<name>_game.dart`, under `lib/games/<name>/`.
- Registered as `_Entry` in `_malaysianGames` in `lib/ui/home_screen.dart`,
  with `scoreKey` matching the game's `scoreKey`.
- Hold mechanics use `MiniGame.onPress` / `onRelease`.
- Logic classes take an optional `Random` so tests are deterministic.

## Approaches

1. **Follow the existing game pattern (chosen).** Rules class plus Flame
   game, registered on the home screen. Matches the 73 games already there,
   testable, and reuses shared helpers (Burst, FloatingText, sfx, shake).
2. Build them as a new section with shared "festival" scaffolding. Rejected:
   more work and nothing in the request needs it.
3. Plain Flutter widgets instead of Flame. Rejected: Monsoon Run and Lompat
   Getah need a game loop, and it would break consistency.

## The games

### Monsoon Run (`monsoon_run`)

- Side-scrolling endless runner. Rooftops scroll toward the player; speed
  increases over time.
- Tap to jump; holding longer gives a higher jump (cut the upward speed on
  release).
- Flood water rises slowly. Rooftops whose top is below the water are
  flooded and cannot be stood on. New rooftops are generated above the
  water, with gaps and heights the player can always clear.
- Pickups: kuih (bonus points) and umbrella (one save: if you fall, you
  float back up to the next roof instead of dying).
- Touching the water ends the run. Score = distance in meters + pickups.
- Results: distance, kuih collected.

### Batik Painter (`batik_painter`), fast version

- Each cloth is a motif (flower, leaf, wau) split into sections outlined in
  wax. Each section shows the colour it needs.
- Press and hold inside a section: dye spreads from that point and the
  section's fill grows. Release to stop.
- Release at 85–100% fill: good. 95–100%: "Perfect!" bonus. Below 85%: weak,
  fewer points, section counts as done. Holding past 100%: the dye bleeds over the wax at once,
  the player loses one of 3 lives, and the section counts as done.
- Each cloth has a timer; finish all sections before it runs out or lose a
  life and move to the next cloth.
- Later cloths have more sections, smaller shapes and faster-spreading dye.
- Game over at 0 lives. Results: cloths finished, perfects.

### Lompat Getah (`lompat_getah`)

- Side view: two kids hold a rubber band. Heights rise in levels: ankle,
  knee, waist, chest, shoulder, head, hands up (then keep going up with
  "hands up +1", "+2" etc. for endless solo play).
- The player runs toward the band. Hold to charge jump power, release to
  jump. Each level needs more power and the release must be near the
  takeoff mark. Too early, too late or too little power touches the band:
  a miss.
- Solo: climb levels with 2 tries per level; missing both tries at one level
  ends the game. Score = levels cleared, bonus for first-try clears.
- 2 players on one phone: players take turns at each level, 2 tries each.
  Miss both and you are out; last one still in wins. If every remaining
  player is knocked out on the same level, they all replay that level
  (sudden death) until one clears it and another does not.
- A start menu inside the game picks Solo or 2 Players, like Reaction Duel.
- Results: highest level, first-try clears (solo) or winner (2 players).

## Left to the builder

- Exact physics constants, speeds, timing windows and level sizes, tuned so
  the first minute is easy.
- Motif shapes for Batik Painter, built from simple polygons or circles.
- Colours, drawing details and home-screen card colours/icons.
