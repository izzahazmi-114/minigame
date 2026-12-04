# Werewolf and Mafia: rule book — design (small project)

## Why

The user wants a rule book in the game so the host can explain each role
to the players. They want it reachable **any time**, including in the
middle of a game, for when someone asks "wait, what does the Hunter do?"

## Goals

- A **❔ Rules** screen in Werewolf and in Mafia, with each game's own words.
- Opened from the **setup screen** and from the **narrator's (host's)
  screen** during play.
- Explains how a game goes and **every role the game has**, with its card
  picture.

## Non-goals

- Changing any rule or screen of the games themselves.
- Translations, or a printable/shareable version.

## Anti-goals

- Giving away anything about the current game: which roles are in it,
  anyone's role, who is dead. So the rule book always lists **every** role
  the game has (Werewolf 9, Mafia 8), never only tonight's, and shows no
  names or game state. It is safe to open in front of everyone.
- Rules text that disagrees with what the app actually does.

## Approaches

1. **A Rules screen inside the game (chosen).** Built from the game's theme
   (names, pictures) plus the text below. Reachable from setup and from the
   narrator's screen.
2. A separate document or web page. Rejected: hard to reach at the table.
3. Longer text on the setup switches only. Rejected: not reachable during
   the game (user picked "any time").

## The screen

- A full-screen page over the current screen; a back arrow closes it and
  returns exactly where the host was. The game does not change while it is
  open (no tap counts, no timer is affected beyond normal time passing).
  *(My call.)*
- Top: title "❔ Werewolf rules" / "❔ Mafia rules", in the game's colours
  and background.
- Section 1, **How to play**: short headed paragraphs (text below).
- Section 2, **The roles**, grouped by team with a team heading in the
  team's colour; each role: card picture (small, left), name, and 2–4 short
  lines (text below). Roles with no picture show their emoji, as elsewhere.
- **Buttons** *(my call)*:
  - Setup screen: a "❔ Rules" button near the top of the setup list.
  - Narrator's screen: a "?" icon button on the left, next to the existing
    notebook button (the moon/sun fills the right corner), visible
    whenever the notebook is. Rules never uses a book symbol, so it can't
    be mistaken for the secret notebook.

## Text — Werewolf

**How to play**
- **The goal.** A village is hiding werewolves. The village must find and
  vote them out before the werewolves take over. Some players play alone.
- **The narrator.** One friend holds the phone and does not play. The phone
  tells them what to say and what to tap.
- **Night.** Everyone closes their eyes. The narrator calls each role in
  turn; they wake, point at a player, and close their eyes again. Nobody
  else may look.
- **Night order.** Werewolves → White Werewolf (only on night 2, 4, 6…) →
  Serial Killer → Doctor → Seer. Only the roles in the game are called.
- **All kills happen in the morning,** not when a role points. So the
  Doctor's save works against every killer: if the Doctor saves the same
  player the White Werewolf picks, even a werewolf, that player lives.
- **Morning.** Everyone wakes up. The narrator says who died in the night.
  If the "reveal roles" option is on, their role is shown.
- **Day.** Everyone talks: who is lying? Then everyone votes by pointing.
  The player with the most votes is out and may say last words. On a tie,
  the tied players face a re-vote; if it is still a tie, nobody is out.
- **Dead players** stay quiet for the rest of the game.
- **Winning.** The village wins when every werewolf (and the Serial Killer,
  if in the game) is gone. The werewolves win when they are as many as
  everyone else, once the White Werewolf and the Serial Killer (if in the
  game) are gone. Some roles win alone (see below).

**Village team**
- **Villager.** No special power. Listen, ask questions and vote out the
  werewolves. Wins with the village.
- **Seer.** Each night, point at one player. The narrator shows a thumbs
  up if they are a werewolf, thumbs down if not. Use it wisely: saying it
  out loud makes you a target.
- **Doctor.** Each night, point at one player to save from being killed
  that night. You can save yourself, and the same player two nights in a
  row.
- **Hunter.** If you die, by night or by vote, you shoot one player right
  away and they die too.
- **Mayor.** Any day, you may say "I'm the Mayor!"; the narrator confirms
  it. From then on your vote counts as two. Wins with the village.

**Werewolf team**
- **Werewolf.** Each night, the werewolves wake together and choose one
  player to kill. They know each other. By day, pretend to be a villager.
  The werewolves win when they are as many as everyone else, once the
  White Werewolf and the Serial Killer (if in the game) are gone.
- **White Werewolf.** Wakes with the werewolves and kills with them. The
  other werewolves think you are one of them. Every second night (night 2,
  4, 6…) you wake again alone and may kill one of the other werewolves.
  You win alone: when you are the last one alive, or one of the last two
  with a player who can't stop you.

**On their own**
- **Tanner.** You hate your job and want to be voted out. If the village
  votes you out by day, you win alone and the game ends.
- **Serial Killer.** Each night you wake alone and kill any player. The
  werewolves can't kill you; only the vote or the Hunter can. You win
  alone: when you are the last one alive, or one of the last two with a
  player who can't stop you.

**Note under the roles:** "Not every role is in every game. The narrator
chooses which roles to use."

## Text — Mafia

Same structure, Mafia words (host, town, eliminate, Civilian, Detective).

**How to play**
- **The goal.** The Mafia is hiding in the town. The town must find and vote
  them out before the Mafia takes over.
- **The host.** One friend holds the phone and does not play. The phone
  tells them what to say and what to tap.
- **Night.** Everyone closes their eyes. The host calls each role in turn;
  they wake, point at a player, and close their eyes again.
- **Night order.** Mafia → Silencer → Bodyguard → Doctor → Detective →
  Vigilante. Only the roles in the game are called.
- **All eliminations happen in the morning,** not when a role points. So
  the Doctor's protection works against the Mafia and the Vigilante alike.
- **Morning.** Everyone wakes up. The host says who was eliminated. If the
  "reveal roles" option is on, their role is shown.
- **Day.** Everyone talks, then votes by pointing. The player with the most
  votes is out and may say last words. On a tie, the tied players face a
  re-vote; if it is still a tie, nobody is out.
- **Out players** stay quiet for the rest of the game.
- **Winning.** The town wins when every Mafia member is gone. The Mafia wins
  when they are as many as everyone else.

**Town team**
- **Civilian.** No special power. Talk, watch closely and vote out the
  Mafia.
- **Detective.** Each night, point at one player. The host shows a thumbs up
  if they are in the Mafia, thumbs down if not. The Godfather fools you.
- **Doctor.** Each night, point at one player to protect from being
  eliminated that night. You can protect yourself.
- **Vigilante.** Each night you may shoot one player, or hold your fire. You
  have only one or two shots for the whole game, so be sure.
- **Bodyguard.** Each night, guard one player. If the Mafia attacks them,
  you die instead, unless the Doctor protects you.

**Mafia team**
- **Mafia.** Each night, the Mafia wake together and choose one player to
  eliminate. They know each other. By day, act innocent.
- **Godfather.** The Mafia's boss. Eliminates with the Mafia, but the
  Detective sees you as innocent.
- **Silencer.** Eliminates with the Mafia. Each night, also choose one
  player who may not speak the next day.

**Note under the roles:** "Not every role is in every game. The host
chooses which roles to use."

*(All text is my wording, checked against how the app plays; the user may
edit any line.)*

## Where the text lives

In the theme (`WTheme`), next to the existing names and lines: a list of
"how to play" sections (heading + text) and a longer description per role,
so Werewolf and Mafia each keep their own words. *(Builder's choice of exact
field names.)*

## Tests

- The Rules screen lists every role of its game (Werewolf 9, Mafia 8) and
  no other; Mafia shows no Werewolf words (wolf, village, Seer, narrator).
- Opening it from setup and from the narrator's screen at night, morning
  and day, then going back, leaves the game exactly as it was (same view,
  same taps).
- It shows no player names.
- Every role has text in both themes.
- Text is readable on its background (existing contrast test style).

## Left to the builder

Exact layout, sizes, spacing; icon placement details.
