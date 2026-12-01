# Killer Imposter: design

## Intent

A hidden-role party game for a group with **one phone** and a host, on the
**Friends** tab as its own card. Everyone belongs to a secret group; one or
more **Imposters** secretly eliminate players at night, a **Detective**
investigates and a **Doctor** protects, and the **Civilians** talk and vote
by day to find the Imposters. (User's own design, pasted in chat.)

It plays by the same rules as the app's Werewolf game, so it is built on
Werewolf's rules engine and screens with a different theme, not as a copy.

## Goals

- Title **Killer Imposter**. Roles: **Imposter, Detective, Doctor,
  Civilian** (user's choice of "Civilian" so the Imposter Word art can be
  reused).
- A host (narrator) who does not play; 5–12 players.
- Imposters see each other on the role reveal.
- Night: Imposters eliminate one player, Doctor protects one, Detective
  checks one ("Imposter" or "not an Imposter"). Day: talk, then vote one out.
- Civilians win when every Imposter is out; Imposters win when they equal or
  outnumber everyone else.

## Non-goals

- Hunter and Tanner (Werewolf extras the user did not list).
- New rules beyond Werewolf's.
- Online or multi-phone play.

## Anti-goals

- Any change to how Werewolf looks or plays.
- Werewolf words (wolf, village, Seer, moon pack) showing in Killer Imposter.
- Using the name "Among Us".

## Approaches

1. **One engine, two themes (chosen).** Werewolf's screens take a theme
   object holding every name, line, emoji, picture and colour; Werewolf
   passes its classic theme, Killer Imposter passes the new one. No copied
   rules or screens to keep in step.
2. Copy the Werewolf files and rename. Rejected: ~2,000 duplicated lines;
   every later fix would be needed twice.
3. A theme switch inside Werewolf's setup. Rejected by the user: they want
   a separate game.

## Mapping

| Werewolf | Killer Imposter |
|---|---|
| Werewolf | Imposter |
| Seer | Detective |
| Doctor | Doctor |
| Villager | Civilian |
| Hunter, Tanner | not offered |
| Narrator | Host |
| Night / day | Night / day (kept; "Everyone, close your eyes" works for both) |

Default Imposter counts follow Werewolf's (1 for 5–6, 2 for 7–9, 3 for
10–12). Detective and Doctor on by default and can be switched off.
"Reveal role when someone dies" works as in Werewolf.

## Look

- Dark red and charcoal "secret agent" colours instead of the moonlit
  village sky; no moon or pine trees.
- Role cards: Imposter and Civilian use the Imposter Word art
  (`assets/imposter_word/imposter.png`, `civilian.png`). Detective and
  Doctor show big 🔍 and 🩺 until the user sends pictures, then those are
  swapped in.

## Fit with the app

- New `_Entry` on the Friends tab after Imposter Word: title
  `Killer Imposter`, its own icon, colours, tips, `scoreKey:
  'killer_imposter'`.
- Player names remembered separately from Werewolf's.
- Werewolf's existing tests must still pass unchanged.

## Left to the builder

- Exact narrator wording, as long as it fits the story and has no Werewolf
  words.
- How the theme object is shaped and where it lives.
