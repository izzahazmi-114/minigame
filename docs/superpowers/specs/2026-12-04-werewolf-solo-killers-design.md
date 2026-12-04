# Werewolf: White Werewolf and Serial Killer — design

## Why

The user wants two more roles in Werewolf (their own descriptions, pasted
in chat): a **White Werewolf** who hunts with the pack but secretly wants to
win alone, and a **Serial Killer** who kills alone every night and can't be
killed by the werewolves. Both add a third and fourth side to the game, so
the win rules change.

## Goals

- Two new roles in **Werewolf only**, each a setup switch, off by default.
- The narrator is guided through their night turns like every other role.
- Win rules exactly as the user set them (below), checked by the phone.

## Non-goals

- These roles in Mafia. Mafia plays exactly as before.
- More than one White Werewolf or Serial Killer.
- Online play, computer players (as for the rest of Werewolf).

## Anti-goals

- Any change to Werewolf when both switches are off: today's tests pass
  unchanged.
- The phone giving away who is dead or which roles exist (same "pretend to
  wait" rule as other roles when roles are secret).
- Old saved games or saved setups failing to load.

## Approaches

1. **Extend the shared rules engine (chosen).** Same as the Mafia roles and
   the Mayor were added: new roles, setup switches, night steps, win checks
   in `werewolf_logic.dart`; names, lines, emoji in the Werewolf theme.
2. A separate game or mode. Rejected: it would copy the whole engine and
   screens for two roles.

## The roles (user's rules)

**White Werewolf** — werewolf team for everyone else's eyes, but wins alone.
- Counts as one of the werewolves in setup; needs at least 2 werewolves when
  switched on, so there is someone to betray. *(My call.)*
- Wakes with the werewolves **every night** and helps choose their victim
  (a non-werewolf). Once every ordinary werewolf is dead, it makes this
  nightly kill alone. (User's house rules.)
  The pack sees it as an ordinary werewolf on the role reveal ("Your pack:
  …"); its own card says White Werewolf.
- On **even nights** (2, 4, 6…) it wakes **alone** after the pack and **may**
  choose one other werewolf to kill, or nobody. *(User: "can kill" — so
  optional.)*
- The Seer sees it as 👍 Werewolf.

**Serial Killer** — on its own.
- Takes the place of a villager in setup.
- Wakes **alone every night** (night 1 included) after the werewolves (and
  after the White Werewolf on even nights) and **must** choose one player to
  kill, like the werewolves must. *(My call.)*
- **The werewolves can't kill it at night**, the White Werewolf included.
  The pack may still pick it (they don't know who it is); it survives, and
  if nobody else died the morning says nobody died.
- It can die only by the day vote or the Hunter's shot (the White
  Werewolf's solo kill can only target werewolves).
- The Seer sees it as 👎 Not a werewolf.

**Doctor** saves from every night kill: werewolves, White Werewolf and
Serial Killer. *(My call.)*

**Pack turn with nobody to kill.** When only werewolves are alive (the
White Werewolf among them, the Serial Killer dead), the pack's turn has no
one it may kill and is **skipped** (user's house rules). Then the White
Werewolf's even-night kill and the day vote decide it; with 2+ ordinary
werewolves left the game goes on. When roles are secret the narrator still
reads the pack's line and waits, so nobody learns why. *(My call.)*

## Night order

| Night | Order |
|-------|-------|
| 1, 3, 5… | Werewolves → Serial Killer → Doctor → Seer |
| 2, 4, 6… | Werewolves → White Werewolf (alone) → Serial Killer → Doctor → Seer |

The White Werewolf's solo step exists only on even nights. When roles are
secret, a dead White Werewolf or Serial Killer is still called and the
narrator pretends to wait (and a dead White Werewolf is still called on even
nights). When roles are revealed on death, dead roles are skipped, as now.

Narrator lines *(my wording)*:
- White Werewolf: "White Werewolf, open your eyes. You may kill one of the
  other werewolves tonight, or no one."
- Serial Killer: "Serial Killer, open your eyes. Choose someone to kill."

All kills land at dawn together. Several can die in one morning.

## Who wins (user's rules)

"Helpless" (user's definition): a player in a final 1 against 1 who has no
way to eliminate the solo killer by day or night. In this game everyone is
helpless **except the Hunter** (shoots when they die) **and the Mayor** (their
vote counts as two, so they can vote the killer out). A single ordinary
werewolf is helpless against **either** solo killer: it can't kill the
Serial Killer (immune) or the White Werewolf (its own pack) at night, and a
1-against-1 vote is a tie. (User's house rules.)

Checked after every death, in this order:

1. **Tanner** voted out → Tanner wins (unchanged).
2. **Nobody alive** → **Nobody wins.** *(My call; e.g. the Serial Killer
   kills the Hunter and the Hunter's shot kills the Serial Killer.)*
3. **White Werewolf** wins when the Serial Killer is dead and it is the
   last one alive, or 1 against 1 with a helpless player — including a
   single ordinary werewolf.
4. **Serial Killer** wins when the White Werewolf is dead, and it is the
   last one alive, or 1 against 1 with a helpless player.
5. **Village** wins when every werewolf (White included) and the Serial
   Killer are dead.
6. **Werewolves** win when the White Werewolf and the Serial Killer are dead
   and the werewolves are at least as many as everyone else (today's rule).
7. Otherwise the game goes on.

With both switches off, rules 2–4 can never fire and 5–6 are today's rules.

End screen: "The White Werewolf wins alone!", "The Serial Killer wins!",
"Nobody wins." alongside today's lines.

## Screens

- **Setup:** two new switches in Werewolf's list, after Mayor, with emoji
  🤍🐺 (White Werewolf) and 🔪 (Serial Killer) and the role's one-line power.
  Problems shown like today: "The White Werewolf needs at least 2
  werewolves." / "Too many roles for N players."
- **Role reveal:** White Werewolf card with its power and the pack line
  listing the other werewolves; regular werewolves see the White Werewolf
  in their pack line as an ordinary werewolf. Serial Killer card says "On
  your own."
- **Night:** the two new steps, with pick lists:
  - White Werewolf: living werewolves other than itself, plus "No one".
  - Serial Killer: every living player except itself.
- **Narrator's notebook:** "White Werewolf → Ali", "White Werewolf chose no
  one", "Serial Killer → Ali", and the usual deaths.
- **Pictures:** emoji only until the user sends cards (as the Mayor did).

## Saving

- New setup fields default to off when missing, so old saved setups and
  unfinished games load.
- Unfinished games replay taps as today; the new steps are new night-step
  names, so old saves (which never contain them) replay unchanged.

## Tests

- Setup: switches, at-least-2-werewolves problem, roles dealt, old setup
  JSON without the new fields loads.
- Night order on odd and even nights; White Werewolf step skipped on odd
  nights; dead roles called or skipped by the setting.
- White Werewolf may pass; can kill only other werewolves; Seer sees it as a
  werewolf; it joins the pack's kill.
- Serial Killer kills; can't be killed by the werewolves (pack picks it →
  survives, "nobody died" if no other death); Doctor saves from it; Seer
  sees "not a werewolf".
- Pack turn skipped when only werewolves are alive; White Werewolf vs 1
  ordinary werewolf wins; vs 2 ordinary werewolves goes on.
- Each win rule, including: Serial Killer vs a regular werewolf 1 against 1
  wins; vs Hunter or Mayor goes on; White Werewolf vs a Villager wins; both
  solo killers alive → nobody wins yet; everyone dead → nobody wins;
  werewolves can't win while the Serial Killer lives.
- Undo and save/resume across the new steps.
- With both off, every existing Werewolf and Mafia test passes unchanged.

## Left to the builder

Exact narrator wording, emoji, colours of the new end screens, where
"Nobody wins" sits in the code (a new `Winner` value is fine).
