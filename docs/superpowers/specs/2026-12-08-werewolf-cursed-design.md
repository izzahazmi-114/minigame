# Werewolf Cursed (Mafia Recruit): design

**Why:** the user wants a Cursed role: "a villager who becomes a werewolf if
the wolves attack them", in both games (the Recruit in Mafia).

## Rules

- **Cursed** (Werewolf) / **Recruit** (Mafia): one role, `Role.cursed`,
  at most 1, a setup switch in **both** themes, off by default. Dealt on
  the Village (Town) team; counts as a village special, not as a wolf.
- **Before turning** it plays as a Villager (Civilian): no night turn; the
  Seer (Detective) sees "not a werewolf".
- **The turn:** when the pack's pick is the Cursed and the bite lands, the
  Cursed does not die; they join the werewolf team for the rest of the
  game. The morning says nothing about it ("nobody died" if nobody else
  died).
- **Protection blocks the turn (user's choice):** if the Doctor saves the
  Cursed, nothing happens. If the Bodyguard guards the Cursed, the
  Bodyguard takes the hit as today (and the Doctor may save the Bodyguard
  as today); the Cursed does not turn.
- **Only the pack's bite turns.** The White Werewolf, Serial Killer,
  Vigilante, Hunter or the vote kill the Cursed like anyone else. If the
  pack bites the Cursed and another killer also picks them the same night,
  they die (my call: a death beats a turn).
- **Learning it:** on the next night's werewolf turn, the narrator's screen
  adds: "Tap Aina on the shoulder: they've joined you." (Mafia: "…they've
  joined the Mafia."). Shown on that one night only. So during the day
  after the bite, the Cursed still believes they are a villager: this is
  how the role is usually played, and it keeps the morning silent.
- **After turning** they count as a werewolf everywhere: they wake and pick
  with the pack, the pack can't pick them, the White Werewolf may kill
  them, the Seer sees "werewolf", they count as a wolf for winning and win
  or lose with the pack.
- **Notebook and end screen** show "Cursed → turned night 2" in the wolf
  team colour; the night log gets a line "Aina was bitten and turned".
- **Picture:** emoji until card art arrives: 😈 Cursed, 🤝 Recruit.

## Approaches

1. **Chosen — keep the role, mark the turn.** `WPlayer` keeps
   `Role.cursed` and gains the night it turned; a per-player `team` is the
   werewolf team once turned, otherwise `role.team`. All team checks read
   the player's team. The end screen can show the turn; undo and saved
   games work unchanged because the turn is rebuilt by replaying taps.
2. Swap the role to Werewolf when bitten: less code, but the game forgets
   the player was Cursed, the dealt roles stop matching, and the end-screen
   reveal is lost. Rejected.

## Non-goals and anti-goals

- **Non-goals:** a private phone screen for the Cursed; telling the
  Cursed in the morning; more than one Cursed; the Seer seeing "Cursed".
- **Anti-goals:** any change to either game when the Cursed is off; the
  morning or the narrator's spoken lines giving the turn away to the table.

## For the builder

- **Engine** (`werewolf_logic.dart`): `Role.cursed` (Village team, power
  line, title); `RoleSetup.cursed` in `specials`, JSON with `?? false`;
  `WPlayer.turnedNight` (`int?`) and `WPlayer.team`; replace every
  `role.team` check in the engine with the player's team (pack choices,
  `_packHasNoTargets`, White Werewolf choices, Seer answer, `wolfSeats`,
  `_roleDead`, `_checkWin`). In `_dawn`, when the pack's victim (after the
  Bodyguard swap and Doctor check) is a living Cursed not also picked by
  another killer: set `turnedNight`, note `LogKind.turned`, no death.
  A getter for "newly turned, tell them" on the next night's wolf step.
- **Themes:** both themes list `Role.cursed` in `toggles`, with title,
  power, rules text, emoji; Mafia names it Recruit. The rule book lists it
  under the village team with "joins the werewolves if bitten".
- **Screens:** setup switch; wolf-turn reminder line; notebook and end
  screen show the turn with team colour; log line text.
- **Deal-time reveal** (`werewolf_reveal.dart`) still uses dealt teams:
  the Cursed is not shown to the wolves at the start.
- **Tests:** bite turns; Doctor save blocks; Bodyguard guard blocks and
  Bodyguard dies; Doctor saves the Bodyguard; other killer + bite = death;
  vote kills an unturned Cursed; turned Cursed is excluded from pack
  choices, is a White Werewolf choice, reads as wolf to the Seer, counts
  for the wolves' win; reminder shows the next night only; undo across a
  turn; old saved setups load with the Cursed off; nothing changes with the
  Cursed off.
