# Host improvements for Mafia and Werewolf: design

## Intent

Make the host's job easier and the days fairer in Mafia, and in Werewolf
too since the two games share the host screens (user's choice for 6 and 7).
Items chosen by the user from a list: 1, 2, 3, 5, 6, 7.

## Goals

1. **Grammar:** "Last night, A and B **were** killed." for two deaths.
2. **Silence reminder:** "🤐 <name> may not speak today." also on the talk
   and vote screens, while that player is alive.
3. **Night log in the host's notebook:** below the player list, one block
   per night and day, newest first:
   - Night: Mafia/Werewolves → target · Silencer → pick · Bodyguard → pick ·
     Doctor → saved pick · Detective/Seer → pick: 👍/👎 · Vigilante → shot
     pick / passed (shots left) · result: who died, or "nobody".
   - Day: Mayor revealed · voted out, re-vote, or nobody · Hunter shot.
   Uses the game's own role words (theme).
5. **Role announcement:** setup switch "Announce roles at the start" —
   **on by default in Mafia, off in Werewolf** (user's choice). When on,
   after the role reveal the host reads one card before night 1, e.g.
   "This game has: 🎩 Godfather, 🕴️ 1 Mafia, 🔍 Detective, 🩺 Doctor and
   5 🧑 Civilians." (Mafia team first, then specials, then plain players.)
6. **Tie re-vote** (user's choice: one re-vote, then nobody): the vote
   screen offers **It's a tie** and **Skip (nobody is out)**. "It's a tie" →
   the host taps every tied player (at least 2) → **Re-vote** between only
   them, with **Still a tie: nobody is out**.
7. **Last words** (user's choice: host sets it): setup option Off / 15 / 30
   / 60 seconds, **default 30** (my call). After a day vote-out, a card
   "<name>, any last words?" with a countdown, Skip and +10 s; then the
   usual "voted out" card with the role (if roles are revealed), then a
   Hunter shot if any. Not for night deaths or Hunter shots.

## Non-goals

- Vote counting by the phone; more than one re-vote; last words at night.

## Anti-goals

- The log or announcement showing in front of players: the log lives only
  in the host's notebook; the announcement shows only the setup's roles.
- Werewolf words in Mafia (the existing sweep test must still pass).
- Werewolf's game flow changing when its new options are off — except 6,
  which applies to both games (tie now offers a re-vote).

## Approaches

1. **Engine keeps a log; screens show it (chosen).** The engine records
   each night's picks and each day's result as plain data; the notebook and
   tests read it. Re-vote is an engine step (`tieVote(List<int> seats)`).
2. Screens record what the host tapped. Rejected: the engine already knows
   the picks and outcomes; doing it in the screen duplicates the rules.

## Left to the builder

- Data shapes for the log, exact wording, layout, sounds.
