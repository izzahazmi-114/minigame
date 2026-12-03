# Tolak Kotak: continue where you left off — design

## Why

The user played to level 12, left to the menu, and expects to come back to
level 12, not level 1.

## Design (approved)

- When a level is cleared, save the next level number and the run's score.
- Opening the game continues at the saved level with the saved score.
- The pause menu's Restart (MiniGame.restart → resetGame) starts over at
  level 1 with score 0 and clears the saved progress. The Restart button
  under the board still only restarts the current puzzle.
- Coming back mid-level gives a fresh puzzle at the same level, not the
  half-done one (builder's call, accepted).
- Best score is saved as before. Jalan Sesak is not changed.

## Approaches considered

- Save level + score (picked): small, matches "continue".
- Also save the exact half-done room: more work; not asked for.
