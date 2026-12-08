# Werewolf and Mafia suggested roles: design (small change)

**Why:** the user wants setup to suggest which roles suit the group, from
5 to 20 players, so small groups get a few roles and groups of about 10+
play almost every role. The narrator can still pick any roles.

**Suggestions** (werewolf count = `defaultWolves(n)` in both games):
- Werewolf: Seer and Doctor always; Hunter from 6; Cursed from 8; Mayor
  from 9; Tanner from 10; Serial Killer from 11; White Werewolf from 12
  (counted among the werewolves). Villagers left: 2, 2, 2, 2, 2, 1, 1, 2,
  then 2–5 (13–16), 5–8 (17–20).
- Mafia: Detective and Doctor always; Vigilante from 6; Godfather from 7;
  Bodyguard from 8; Recruit from 9; Silencer from 10. Civilians left: 2 at
  5–10, then rising to 10 at 20.

**Behaviour**
- Setup roles follow the suggestion for the number of names (below 5
  names, the 5-player suggestion) while `RoleSetup.suggested` is true.
- Flipping any role switch makes the setup custom (`suggested = false`):
  adding or removing players no longer changes the roles. The werewolf
  count keeps today's rule: it follows the group size until changed by hand.
- Changing the werewolf count by hand also makes the setup custom.
- Under the player names, once there are 5+: "Suggested for 9 players:
  🐺2 🔮 🩺 🏹 😈 👑" (theme emojis). While custom, a "Use suggested roles"
  button puts the suggestion back and follows again.
- `suggested` is saved with the setup (JSON `suggested`; missing = false,
  so setups saved before this keep their roles). "New players" keeps it.
- Setup's existing problem checks still apply to custom mixes.

**Approaches:** (1, chosen by the user) follow the suggestion automatically
until the narrator changes a role; (2) suggestion shown, applied only on a
button tap — more taps every game.

**Non-goals:** changing the 5-player minimum; new roles; Vigilante shots.
**Anti-goals:** overriding a narrator's hand-picked roles.
