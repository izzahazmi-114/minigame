# Werewolf Mayor: design (small change)

**Why:** the user wants a Mayor in Werewolf: "Gets a double vote once
revealed, helping the Village break ties in the late game."

**Rules**
- Mayor: Village team, at most 1, a setup switch in **Werewolf only**,
  off by default. Plays as a Villager until revealed.
- Any day (talk or vote screen), the Mayor may say "I'm the Mayor!"; the
  narrator taps **👑 Mayor reveals** and the phone names the real Mayor
  ("Ali is the Mayor!"). The button shows only while the Mayor is alive and
  unrevealed. A false claim: the narrator doesn't tap.
- Once revealed, the vote screen reminds: "👑 Ali is the Mayor: their hand
  counts as two." The narrator counts hands as now (user's choice: the
  phone does not count votes).
- If the Mayor dies, the double vote ends; nothing else (user's choice).
- Picture: 👑 emoji until the user sends a card.

**Approaches:** (1, chosen) reveal button plus a reminder on the vote
screen; (2) the phone counts every vote — rejected by the user, more taps
each day.

**Non-goals:** Mayor in Mafia; a successor Mayor; vote counting by phone.
**Anti-goals:** any change to Werewolf when the Mayor is off.

**Builder:** engine gets `Role.mayor` (Village), `RoleSetup.mayor`,
`int? mayor` revealed seat with `revealMayor()` (day only, Mayor alive);
Werewolf theme lists the Mayor in its setup switches; tests cover the
reveal, the reminder, the reminder vanishing after the Mayor dies, and no
button when the Mayor is off or dead.
