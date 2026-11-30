# Kutip Kelapa: design

## Intent

A push-your-luck card game the user can play **with friends on one phone**,
passing it around. It follows the rules and special cards of the base Flip 7
card game exactly (the user asked for the original rules), dressed in the
app's own kampung coconut theme. Name, art and card names are our own; no
Flip 7 branding, art or look.

## Goals

- 2–6 players on one phone. Each seat is a Friend or a Computer, so it also
  works solo.
- Original Flip 7 base-game rules and card effects (below), first to 200 wins.
- A clear "pass the phone" moment between friends' turns.
- Computer players with three personalities: careful, greedy, crazy.
- Home card in the Classic games section, next to Big Two and Last Card.

## Non-goals

- Online or multi-phone play (user chose same phone).
- Typing player names. Seats are "Player 1…6" with a colour each, like Hot
  Potato.
- The "With a Vengeance" edition rules.

## Anti-goals

- Copying Flip 7's name, card art or look.
- A friend being unsure whose turn it is, or a computer turn flashing by too
  fast to follow.

## Approaches

1. **Same phone, pass it around (chosen).** Fits the app (every multiplayer
   game is same-phone), works offline, and suits this game because every
   card is face up, so nothing needs hiding.
2. Online rooms on separate phones. Rejected by the user: needs Firebase,
   internet, accounts and about 3× the work.

## The rules (original Flip 7 base game)

**Deck (94 cards), our names in brackets:**
- 79 number coconuts: one 0, one 1, two 2s, three 3s, … twelve 12s.
- 6 bonus cards: +2, +4, +6, +8, +10, ×2 (shown as Durian bonuses and a
  Kelapa Emas ×2).
- 9 action cards, 3 of each:
  - Freeze (**Hujan**, rain): the target banks their points now and is out
    for the round.
  - Flip Three (**Ribut**, storm): the target must take the next 3 cards one
    at a time, stopping early on a bust or 7 different numbers.
  - Second Chance (**Tangga**, ladder): kept face up; if its holder would
    bust, the duplicate and the Tangga are discarded and play goes on.

**A round:**
- The dealer deals one card face up to each player in turn order. Action
  cards dealt this way are resolved at once.
- Then turns go round: each player still in either takes a card or stays
  (banks). Players who stayed, froze or busted are out of the round.
- Bust: taking a number you already hold scores 0 for the round (unless you
  hold a Tangga).
- 7 different numbers: +15 bonus and the round ends at once for everyone.
- The round also ends when nobody is still in.
- Drawing an action card: its drawer picks any player still in the round
  (themselves included) as the target. With only one player still in, it
  targets them.
- Tangga: you may hold only one. Drawing a second one means giving it to
  another player still in who has none; if nobody can take it, it is
  discarded. Unused Tangga cards are discarded at round end.
- Ribut: action cards drawn during the 3 are set aside and resolved after
  the 3 (a Tangga drawn during them is kept straight away, so it can save
  the rest of the flips).

**Scoring a round:** sum of number cards; ×2 doubles that sum only; then add
+2…+10 cards; then +15 for 7 different numbers. Busted players score 0.
Bonus cards don't count toward the 7 different numbers.

**Game end:** after a round, if anyone has 200 or more, the highest total
wins (ties share the win). Dealer moves one seat left each round. When the
draw pile runs out, the discard pile is shuffled to make a new one; cards
in front of players stay until the round ends.

## Playing with friends

- **Setup screen:** + / − for 2–6 players; tap a seat to switch Friend ↔
  Computer. At least one Friend. Each seat has a colour.
- **Pass screen:** before each Friend's turn, when the previous turn was a
  different Friend, show "Pass to Player 2 🔵" with a Ready button. Skipped
  when the same Friend goes again or only one Friend is playing.
- **Table:** scores along the top; the current player's coconuts large in
  the middle with their round total; other players' coconuts small below,
  with Stayed / Busted / Frozen tags.
- **Buttons:** Petik (take a card) and Turun (stay).
- **Choosing a target:** when a Friend draws Hujan or Ribut (or must give
  away a Tangga), the eligible players' rows light up to be tapped.
- **Computer turns** play out with a short pause (~0.8 s per card) so
  everyone can follow.
- **Round summary** after each round: each player's round score and total.
  A tap starts the next round.

## Computer players

- **Careful:** stays when the chance of busting on the next card passes
  about 25%, or round total ≥ 20.
- **Greedy:** stays at about 40% bust chance, or ≥ 30, and always pushes for
  7 different when holding 6.
- **Crazy:** random-ish, stays at about 55% bust chance.
- All take a card when holding a Tangga unless they're close to 7 different.
- Targets: Hujan on the leader who is still in (or itself when it's
  ahead and holding a good total); Ribut on the player most likely to bust.
  *(Builder's call within these lines.)*

## Score and best

The `MiniGame` score is the highest Friend total at game end, so the best
score is the best friend total ever reached. Results show the winner, and
the winner's total.

## Left to the builder

- Card drawing, colours and layout details, following the app's style.
- Exact computer thresholds, tuned so careful bots don't feel dull.
- Sound choices from the existing `Sfx` list.
