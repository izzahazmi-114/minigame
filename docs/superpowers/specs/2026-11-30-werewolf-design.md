# Werewolf: design

## Intent

A Werewolf party game for a group sitting together with **one phone**, on
the home screen's **Friends** tab. One friend volunteers as **narrator** and
holds the phone; the phone does the hard work (says what to read aloud,
remembers roles, records night choices, counts the dead, checks who won), so
the narrator needs no rules knowledge. Everyone else plays.

## Goals

- 5 to 12 players plus one narrator who does not play.
- Classic theme and the original role names (user's choice): **Werewolf,
  Seer, Doctor, Hunter, Villager, Tanner**.
- Secret roles shown privately as the phone is passed round once.
- A guided night and day loop the narrator reads from, until a side wins.

## Non-goals

- Online or multi-phone play.
- Computer players (the game is talking and bluffing).
- Other roles (Witch, Cupid, Mayor and so on), a kampung theme, or renamed
  roles.

## Anti-goals

- A role being seen by the wrong person (over a shoulder, left on screen).
- The narrator getting lost: every step must say what to say and what to tap.
- The phone giving away who is dead or which roles exist (see "Dead roles").

## Approaches

1. **Normal Flutter screens (chosen).** Like the Mystery and Cooking tabs:
   text, lists, buttons and text fields. Werewolf is mostly reading,
   typing names and tapping players, which plain widgets do best.
2. Flame canvas like Kutip Kelapa. Rejected: long text, name typing and
   scrolling lists are slow to build and hard to read on a canvas.

## Rules

**Teams.** Village (Villager, Seer, Doctor, Hunter) wins when every Werewolf
is dead. Werewolves win when living Werewolves are at least as many as all
other living players. The Tanner wins alone, only by being voted out by day,
and that ends the game.

**Role counts.** Werewolves: 1 for 5–6 players, 2 for 7–9, 3 for 10–12; the
narrator may change it (1 up to fewer than half the players). Seer and Doctor
on by default, Hunter and Tanner off by default; each can be toggled. Everyone
else is a Villager. Start is blocked if the roles don't fit the players.

**Night** (in this order; night 1 included):
1. Werewolves wake and agree on one player to kill (not a Werewolf). The
   narrator taps that player.
2. Doctor wakes and picks one player to protect (may pick themselves, and
   may pick the same player as last night — user's choice).
3. Seer wakes and picks one player; the phone shows the narrator 👍 Werewolf
   or 👎 not a Werewolf, and the narrator shows it silently with a thumb.

**Morning.** The kill happens unless the Doctor protected that player. The
phone says who died ("Nobody died last night" if saved). If the dead player
is the Hunter, the Hunter picks one living player to shoot, who also dies.

**Day.** Discussion timer (default 3 minutes; 1–5 in setup; can be skipped
or extended by 1 minute). Then a vote: players raise hands; the narrator taps
the player with the most votes, or "No one" for a tie or skip. That player
dies. Tanner voted out → Tanner wins. Hunter voted out → shoots someone.

**Win check** after every death (night kill, Hunter shot, vote).

**Showing roles of the dead.** Setup toggle "Reveal role when someone dies",
on by default (easier for new players). When off, roles show only at the end.

**Dead roles.** When roles are revealed on death, everyone already knows who
died, so a dead Seer or Doctor is simply not called at night. When roles are
secret, the narrator still calls them and waits ~8 seconds (the phone shows a
countdown and "Pretend to wait"), so nobody learns they died.

## Screens

1. **Setup** — narrator's screen: player names (add, remove, rename;
   remembered on the phone for next time), werewolf count, role toggles,
   discussion length, reveal-on-death toggle, Start.
2. **Roles** — for each player in turn: "Pass the phone to Ali" → Ali taps
   "I'm Ali" → "Press and hold to see your role" (shows a role card with
   picture, name, team and one-line power while held) → "Got it" →
   next player. Werewolves also see who the other Werewolves are. After the
   last player: "Give the phone back to the narrator".
3. **Narrator script** — every night/morning/day step is a card: the line to
   read aloud in quotes, a small hint ("Wait for them to point"), and the
   choices to tap (player list) or a Next button. Dark moonlit background at
   night, warm light by day, with a fade between.
4. **Day timer** — big countdown, Skip, +1 minute, then the vote list.
5. **Game over** — winning side (or Tanner) and every player's role, plus
   "Play again" (same players, new roles) and "New players".

Leaving mid-game asks "Quit this game?".

## Fit with the app

- Pure rules engine in `lib/games/werewolf/werewolf_logic.dart` with unit
  tests; screens in `lib/games/werewolf/`.
- Opened from a card on the **Friends** tab ("Pass the phone" section),
  using the existing `_Entry` with its `build` returning these screens
  directly (no Flame game). It keeps no score; `scoreKey: 'werewolf'`.
- Sounds from the existing `Sfx` list (no new files).

## Left to the builder

- Role card pictures (drawn or icons), colours and exact wording of lines.
- The random role deal and how names are stored.
- Exact layout, as long as it works at phone width.
