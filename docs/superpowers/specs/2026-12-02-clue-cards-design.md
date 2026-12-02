# Clue Cards: design

## Intent

A simple word-clue game for family and friends sitting together with **one
phone**, on the home screen's **Friends** tab. The app is only a deck of word
cards. Two pairs play: one clue-giver from each pair sees the word, and the
clue-givers take turns giving one clue at a time. After each clue, that
pair's guesser tries to guess the word. The first pair to guess wins the card.
The family keeps score themselves if they want to.

The aim is to keep it easy. There are no teams, names, scores or timers in
the app.

## Goals

- Pick a category, then flip through word cards.
- Categories: Animals, Things at Home, Food, Places, Jobs, Actions, plus
  "All mixed".
- Words in **English, Malay or Mixed**, picked on the category screen. About
  30 words per category per language.
- Any number of players. Four play at a time and the rest take turns.

## Non-goals

- Teams, player names, scores, timers or rounds in the app.
- Forbidden-word lists.
- Players adding their own words.
- Changing Imposter Word or sharing its word lists.

## Anti-goals

- A guesser seeing the word by accident, either while the phone moves
  between cards or because it was left on screen.
- The same word coming up again before the deck runs out.
- Words too hard for kids or too vague to give clues for.

## Approaches

1. **Plain Flutter screens, like Imposter Word (chosen).** It's three simple
   screens: category, hide and card. The game gets its own folder, word
   lists and logic.
2. Reuse Imposter Word's word lists. Rejected: those are pairs of similar
   words for a different game, and that game should stay untouched.
3. A Flame canvas. Rejected: it's not needed for buttons and text.

Earlier ideas the user turned down: a 60-second timed rush with scores, and
a points-per-clue match. Both were too complicated.

## How it plays

1. **Category screen:** pick a language (English / Malay / Mixed) and a
   category.
2. **Hide screen:** "Clue-givers only! Guessers, look away." Then **Tap to
   show**.
3. **Card screen:** the category icon and name, then the word in big
   letters. Below them are **Hide** (back to the hide screen, showing the
   same word) and **Next card** (draws a new word, then the hide screen).
   A back button returns to the category screen.

**Deck:** the words of the chosen category and language are shuffled. A word
doesn't come back until every word has been shown, and then the deck
reshuffles. In Mixed, both languages' words go into one deck. In All mixed,
every category goes in and each card shows its own category.

## Home entry

A new `_Entry` in `lib/ui/home_screen.dart` next to Imposter Word, with:
- the title **Clue Cards**
- a subtitle such as "4 or more players. Give clues, take turns, guess the
  word first!"
- a how-to-play line and 3–4 tips, matching the other Friends games.

## Left to the builder

- The colours, icon and card look. They should follow Imposter Word's style
  file.
- The exact word lists. Use common, kid-friendly words that are easy to
  give clues for, plus Malaysian ones (rambutan, kopitiam, pasar malam).
- Unit tests for the deck: no repeats before the deck runs out, Mixed and
  All mixed draw correctly, and the deck reshuffles when empty.
