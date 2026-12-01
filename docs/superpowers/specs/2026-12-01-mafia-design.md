# Mafia: design

## Intent

A hidden-role party game for a group with **one phone** and a **host**, on
the **Friends** tab as its own card. The Mafia secretly eliminate players at
night; the Townspeople, who don't know who anyone is, talk and vote by day to
find them. Special roles on both sides add powers at night. (User's own role
list, pasted in chat.)

It shares Werewolf's rules engine and screens: the engine gains the new night
powers, and a theme gives Mafia its own names, lines, colours and pictures.
Werewolf does not offer the new roles and plays exactly as before.

## Goals

- Title **Mafia**. 5–12 players plus a host who does not play.
- Roles (user's list):
  - **Mafia team:** Mafia, Godfather, Silencer.
  - **Town team:** Detective, Doctor, Vigilante, Bodyguard, Civilian.
- The Mafia see each other on the role reveal.
- A guided night and day loop the host reads from, until a side wins.

## Non-goals

- Werewolf's Hunter and Tanner in Mafia; Mafia's new roles in Werewolf.
- Online or multi-phone play, computer players.

## Anti-goals

- Any change to how Werewolf looks or plays (its tests pass unchanged).
- Werewolf words (wolf, village, Seer, pack, moon) showing in Mafia.
- A power that lets the phone give away who is dead or which roles exist
  (same "pretend to wait" rule as Werewolf when roles are secret).

## Approaches

1. **One engine, two themes (chosen).** The engine learns the new powers;
   Werewolf's screens take a theme holding every name, line, emoji, picture
   and colour. No copied rules or screens.
2. Copy the Werewolf files into a Mafia game. Rejected: ~2,000 duplicated
   lines, every later fix needed twice.
3. A theme switch inside Werewolf. Rejected by the user: they want a
   separate game.

## Roles and rules

**Classic game** (the defaults, user's choice): Mafia, Detective, Doctor and
Civilians. The host may add the Godfather, Silencer, Vigilante and Bodyguard.

**Counts.** Mafia team size follows Werewolf's default (1 for 5–6, 2 for
7–9, 3 for 10–12; host can change it, fewer than half the players). The
Godfather and Silencer are part of that count; the rest are plain Mafia.
Switching on the Godfather or Silencer always leaves room for at least one
plain Mafia (user's choice), as long as the team stays under half the
players; the count never drops below that, and it shrinks to fit when
players are removed.
Town specials fill seats, everyone else is a Civilian. Start is blocked if
the roles don't fit.

| Role | Default | Power |
|---|---|---|
| Mafia | always | Wake together each night and agree on one player to eliminate (not a Mafia-team player). |
| Godfather | off | Mafia. Shows as **Innocent** to the Detective. |
| Silencer | off | Mafia. Each night picks one living player; in the morning the host announces "X may not speak today". The silenced player can still vote. |
| Detective | on | Each night checks one other player: 👍 Mafia or 👎 Innocent (Godfather shows Innocent). |
| Doctor | on | Each night protects one player, themselves included, any night (user's choice). |
| Vigilante | off | Each night may shoot one player or pass. Shots per game: 1 or 2, chosen in setup, default 1 (user's choice). |
| Bodyguard | off | Each night guards one other player. If the Mafia target that player, the Bodyguard dies instead. |
| Civilian | always | No power. |

**Night order:** Mafia → Silencer → Bodyguard → Doctor → Detective →
Vigilante. Night 1 included.

**Morning, in order:**
1. Mafia target: if the Doctor protected them, nobody dies; else if the
   Bodyguard guarded them, the Bodyguard dies instead; else the target dies.
2. Vigilante target: dies unless the Doctor protected them (the Bodyguard
   guards only against the Mafia).
3. The host reads who died ("Nobody died last night" if no one), then who is
   silenced today (skipped if that player died).

**Day:** discussion timer and vote as in Werewolf.

**Win check** after every death: Town wins when every Mafia-team player is
dead; Mafia wins when living Mafia-team players are at least as many as
everyone else.

**Dead roles at night:** as in Werewolf. With roles revealed on death, a dead
role is skipped; with roles secret, it is still called and the host waits
with the countdown. A Vigilante with no shots left is called the same way
(so nobody learns they've used them).

## Screens

As Werewolf's (setup, role reveal, host script, day timer, game over), with:
- Setup: Mafia team count, toggles for Godfather, Silencer, Detective,
  Doctor, Vigilante (with 1/2 shots), Bodyguard; talk time; reveal on death.
- Host lines in Mafia words ("Mafia, open your eyes. Choose someone to
  eliminate.", "Detective…", and so on).
- Morning also shows "X may not speak today" when someone is silenced.
- Game over: "The town wins!" / "The Mafia wins!" and every role.

## Look

- Dark red and charcoal colours, a city skyline at night instead of the moon
  and pines.
- Pictures: every role has its own card from the user's art, in
  `assets/mafia/` (Mafia, Godfather, Silencer, Detective, Doctor, Vigilante,
  Bodyguard, Civilian), shown at a 1:2 shape.

## Fit with the app

- New `_Entry` on the Friends tab after Imposter Word: title `Mafia`, own
  icon, colours and tips, `scoreKey: 'mafia'`.
- Player names remembered separately from Werewolf's.

## Left to the builder

- Exact host wording, as long as it fits the story and has no Werewolf words.
- How the theme is shaped and where it lives; how the engine's role list is
  extended.
