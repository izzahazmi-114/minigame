# Tolak Kotak: tricky levels — design

## Why

The user played Tolak Kotak and found it too easy. They don't want longer
levels; they want *tricky* ones that make you think. Fewest pushes alone does
not measure that: a long level can still be obvious.

## Approaches considered

- **A. Smarter level picker (picked).** Keep endless generated levels, but
  score each candidate for trickiness and keep only tricky ones.
- B. About 30 hand-made levels, each built on one trick. Most "aha", but they
  run out.

## What makes a level tricky (the score)

The level maker already knows the fewest pushes from every solvable position
in a room. Following a shortest solution from a candidate start, it counts:

- **Traps:** at each position on the way, the pushes that look possible but
  lead to a position that can never be solved. More traps = more ways to go
  wrong. Only counted when the whole room was searched, so "unsolvable" is
  certain.
- **Crate switches:** how often the solution has to change which crate it
  pushes (order matters). The path prefers to keep pushing the same crate
  when two pushes are equally good, so this isn't inflated.
- **Wrong-way pushes:** pushes that move a crate farther from its nearest
  goal: detours you must see before you can win.

Tricky score = traps + 2 × switches + 3 × wrong-way pushes. *(My call; the
builder tunes the weights.)*

## Levels

- Every level needs at least a few pushes (8+) so it isn't trivially short,
  but length is no longer the target. The target is the tricky score, rising
  each level and then levelling off at a cap *(builder tunes the numbers)*.
- Rooms get **smaller and more crowded**: 6×6 to 8×8 inside the walls, with
  noticeably more inner walls than now, and 2 crates at first rising to 3,
  then 4. Tight rooms are trickier, and small enough to search completely,
  which the trap count needs.
- The maker scores many candidate starts per room and many rooms per level,
  and keeps the trickiest. If it can't reach the target, it uses the
  trickiest one found.
- The status pill still shows `Target` = fewest pushes, and stars still come
  from pushes. Nothing changes for the player except the levels.

## Not changing

Rules, controls, stars, hint, undo, the web build's short search, and Jalan
Sesak.

## Tests

- The score counts traps, switches and wrong-way pushes correctly on small
  hand-made rooms (one with a known trap, one needing a switch, one needing a
  detour).
- Generated levels: closed rooms, solvable, fewest pushes correct, and tricky
  score at or above the level's target (with a generous search in the test).
- Later levels score higher than early ones on average.

## Left to the builder

Score weights, the target curve and cap, wall density, how many candidates
to score.
