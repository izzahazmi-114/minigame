# Imposter Word: design

## Intent

A word imposter game for family and friends sitting together with **one
phone**, on the home screen's **Friends** tab. Everyone gets a secret word,
but the imposter gets a word that is close yet different (Nasi Lemak /
Nasi Kerabu) and isn't told they are the imposter. Players take turns giving
one clue each, talk, and vote to find the imposter. No narrator: everyone
plays and the phone runs the turns.

## Goals

- 3 to 10 players on one phone.
- Word pairs in **English, Malay or Mixed**, chosen in setup, with Malaysian
  packs: Food, Places, Animals, Things at Home, Raya. About 15 pairs per pack
  per language.
- Secret words shown privately as the phone goes round once.
- Clue rounds, a discussion timer and a vote until one side wins.
- A running score for the same group across games.

## Non-goals

- Online or multi-phone play, computer players.
- Typing clues into the phone (clues are said aloud).
- Players writing their own word pairs.
- Changing Werewolf or sharing code with it.

## Anti-goals

- A word seen by the wrong person (over a shoulder, left on screen).
- The phone giving away the civilians' word before the game ends (for
  example by showing it when someone is voted out).
- Two words in a pair so close they are the same thing, or so far apart the
  imposter is obvious from the first clue.

## Approaches

1. **Plain Flutter screens following Werewolf's layout (chosen).** Names,
   pass-the-phone, a timer and a vote list are what Werewolf's screens
   already do well. New files, Werewolf untouched.
2. Pull Werewolf's setup and reveal out into shared widgets. Rejected for
   now: it means changing a game that was just finished and works.
3. Flame canvas like Kutip Kelapa. Rejected: typing and lists are awkward on
   a canvas.

## Rules

**Roles.**
- **Civilian**: gets the main word.
- **Imposter**: gets the other word of the pair. Not told they are the
  imposter. With 2 imposters, both get the same imposter word.
- **Blank** (optional, off by default): sees "You have no word" and knows it.
- **Imposter knows** (setup option, off by default): each player also sees
  their role card (Civilian or Imposter art) with their word. The imposter
  still gets the other word; two imposters are not told about each other.

**Counts.** Imposters: 1 for 3–6 players; for 7–10 the setup can set 1 or 2
(default 2). Blank toggle allowed from 5 players (with 4, civilians and
hidden players would start even). Start is blocked unless
civilians outnumber imposters + Blank.

**Deal.** Pick a random pair from the chosen packs and language (Mixed draws
from both lists; a pair is always one language). Which word of the pair is
the civilians' word is chosen at random. Pairs already used this session are
not repeated until the packs run out.

**Round.**
1. **Clues**: a random living player starts, then going round in seat order.
   The phone shows "Ali, give your clue" and a Next button; the player says
   one word or short phrase aloud. A Blank player is never picked first.
2. **Discuss**: timer, default 2 minutes (1–5 in setup); Skip and +1 minute.
3. **Vote**: players point or raise hands; one person taps the player with
   the most votes, or "Tie, no one" (nobody out, next round).

**Voted out.** The phone shows only **"Imposter!"**, **"Blank!"** or **"Not
the imposter"**, never the words.
- If a **Blank** is voted out, they say a guess aloud and the players who
  know the word decide together, tapping **Right** or **Wrong**. The phone
  does not show the word (if the game goes on, the imposter would learn
  it). Right ends the game: the Blank wins alone.

**Win check** after every vote:
- Every imposter and Blank is out → **civilians win**.
- Living civilians ≤ living imposters + Blank → **imposters (and Blank) win**.
  With one imposter this means the last 2 players include the imposter.

**Score** (kept while the same group plays, reset on New players, not saved):
+2 to each imposter/Blank on their side's win (Blank alone on a right
guess), +1 to each civilian on a civilian win.

## Screens

1. **Setup**: player names (add, remove, rename; remembered on the phone
   under their own key), language (English / Malay / Mixed), packs (all on by
   default, at least one), imposter count when allowed, Blank toggle,
   discussion length, Start.
2. **Words**: for each player in turn: "Pass the phone to Ali" → "I'm Ali" →
   "Press and hold to see your word" (shown only while held) → "Got it" →
   next. After the last player: "Put the phone in the middle".
3. **Round**: clue turn cards, then the timer, then the vote list of living
   players.
4. **Voted out**: name and the role line above, then Next (or the Blank
   guess step).
5. **Game over**: who won, every player's role and word, both words of the
   pair, the score table, "Play again" (same players, new words) and "New
   players".

Leaving mid-game asks "Quit this game?". Setup and a finished game leave
freely.

## Fit with the app

- Pure rules engine `lib/games/imposter_word/imposter_logic.dart` with unit
  tests; word pairs in `lib/games/imposter_word/imposter_words.dart`; screens
  in `lib/games/imposter_word/`.
- New `_Entry` on the Friends tab after Werewolf, `build` returns the screen
  directly, `scoreKey: 'imposter_word'`, with how-to-play tips.
- Sounds from the existing `Sfx` list (no new files). Own colour style, not
  Werewolf's night sky.

## Left to the builder

- The word pairs themselves, following the anti-goal on closeness.
- Colours, card art (icons are fine), exact wording.
- Exact layout, as long as it works at phone width.
