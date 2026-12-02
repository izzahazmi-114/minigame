# Clue Cards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Clue Cards to the Friends tab. It's a one-phone deck of word cards by category, which two pairs use to give clues and guess.

**Architecture:** There's a new folder `lib/games/clue_cards/` with a pure-Dart word list and deck (tested on their own), and one Flutter screen that switches between three views: category, hide and card. The home screen gets one new `_Entry` in `_passPhoneGames`. Imposter Word is not touched.

**Tech Stack:** Flutter / Dart (sdk ^3.13.4), flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-02-clue-cards-design.md`

## Global Constraints

- There are no teams, names, scores, timers or rounds anywhere in the game.
- The languages are English, Malay and Mixed. The categories are Animals, Things at Home, Food, Places, Jobs and Actions, plus All mixed.
- Each category has about 30 words per language. The tests pin at least 30 distinct words.
- Words are common, kid-friendly and easy to give clues for, including Malaysian ones (for example rambutan, kopitiam, pasar malam).
- Don't import from or change `lib/games/imposter_word/`.
- Colours follow Imposter Word's look (deep teal background, cream text). Copy the values into the game's own style file.
- The home entry is titled **Clue Cards**, and its subtitle is "4 or more players. Give clues, take turns, guess the word first!"

## Review Focus

1. **A long word on a small phone** (for example "Pemadam Api" or "Ice Cream Seller" at 360 px wide) should shrink to fit on the card with no overflow. *Test in Task 2.*
2. **Hide then Tap to show** should show the **same** word, not draw a new one. *Test in Task 2.*
3. **Next card always goes through the hide screen.** The new word must not be on screen until the player taps Tap to show. *Test in Task 2.*
4. **A word that's the same in both languages** (for example "Durian") should come up only once per pass through the Mixed deck. The deck treats a word and category pair as one card. *Test in Task 1.*
5. **Going back to the category screen and picking another category** should draw only from the new category. *Test in Task 2.*

---

### Task 1: Word lists and deck

**Files:**
- Create: `lib/games/clue_cards/clue_words.dart`
- Test: `test/clue_cards_test.dart`

**Interfaces:**
- Produces:
  - `enum CardLang { english, malay }`
  - `enum LangPick { english, malay, mixed }` with `String get title` ('English' / 'Malay' / 'Mixed') and `List<CardLang> get langs`
  - `enum ClueCategory { animals, home, food, places, jobs, actions }` with `String get title` ('Animals', 'Things at Home', 'Food', 'Places', 'Jobs', 'Actions') and `IconData get icon`
  - `class ClueCard { const ClueCard(this.word, this.category); final String word; final ClueCategory category; }` with value `==`/`hashCode` on both fields
  - `const Map<CardLang, Map<ClueCategory, List<String>>> clueWords`
  - `class ClueDeck { ClueDeck({Random? rng}); ClueCard next(LangPick lang, Set<ClueCategory> cats); }`

- [ ] **Step 1: Write the failing tests** in `test/clue_cards_test.dart`, under `group('Clue Cards deck', ...)`:

```dart
test('every category has at least 30 distinct words per language', () {
  for (final l in CardLang.values) {
    for (final c in ClueCategory.values) {
      final words = clueWords[l]![c]!;
      expect(words.toSet().length, words.length, reason: '$l $c has a repeat');
      expect(words.length, greaterThanOrEqualTo(30), reason: '$l $c');
    }
  }
});

test('the deck does not repeat until the category runs out, then reshuffles', () {
  final deck = ClueDeck(rng: Random(1));
  final all = clueWords[CardLang.english]![ClueCategory.animals]!;
  final seen = {for (var i = 0; i < all.length; i++) deck.next(LangPick.english, {ClueCategory.animals}).word};
  expect(seen, all.toSet());
  expect(all, contains(deck.next(LangPick.english, {ClueCategory.animals}).word));
});

test('mixed draws from both languages without showing a shared word twice', () {
  final deck = ClueDeck(rng: Random(2));
  final all = {
    for (final l in CardLang.values) ...clueWords[l]![ClueCategory.food]!.map((w) => ClueCard(w, ClueCategory.food)),
  };
  final got = [for (var i = 0; i < all.length; i++) deck.next(LangPick.mixed, {ClueCategory.food})];
  expect(got.toSet(), all);
  expect(got.length, got.toSet().length);
});

test('all mixed cards carry their own category', () {
  final deck = ClueDeck(rng: Random(3));
  final cats = <ClueCategory>{};
  for (var i = 0; i < 200; i++) {
    final card = deck.next(LangPick.english, ClueCategory.values.toSet());
    expect(clueWords[CardLang.english]![card.category], contains(card.word));
    cats.add(card.category);
  }
  expect(cats, ClueCategory.values.toSet());
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `flutter test test/clue_cards_test.dart`
Expected: FAIL to compile with errors such as "Undefined name 'clueWords'".

- [ ] **Step 3: Implement `clue_words.dart`**

Write the enums, `ClueCard` and the word map (6 categories × 2 languages, 30+ words each, following the spec's word rules). `ClueDeck.next` builds the pool of `ClueCard`s for the chosen languages and categories as a **Set** (so a word shared by both languages is one card), draws at random from the cards not yet used in that pool, and when none are left it clears that pool's cards from the used set and draws again. This is the same approach as `PairDeck` in `lib/games/imposter_word/imposter_words.dart:224`. Copy the idea but don't import it. Icons: `Icons.pets`, `Icons.chair`, `Icons.restaurant`, `Icons.place`, `Icons.work`, `Icons.directions_run`.

- [ ] **Step 4: Run the tests to confirm they pass**

Run: `flutter test test/clue_cards_test.dart`
Expected: All tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/games/clue_cards/clue_words.dart test/clue_cards_test.dart
git commit -m "Add Clue Cards word lists and deck"
```

---

### Task 2: The game screen (category → hide → card)

**Files:**
- Create: `lib/games/clue_cards/clue_style.dart`, `lib/games/clue_cards/clue_cards_screen.dart`
- Test: `test/clue_cards_test.dart` (add `group('Clue Cards screen', ...)`)

**Interfaces:**
- Consumes: everything from Task 1.
- Produces: `class ClueCardsScreen extends StatefulWidget { const ClueCardsScreen({super.key, this.rng}); final Random? rng; }`. Pass `rng` to its `ClueDeck` so tests can control the draws.

Screen text, which the tests depend on:
- **Category view:** an AppBar titled 'Clue Cards'; three language chips 'English' / 'Malay' / 'Mixed' (English selected by default); one tile per `ClueCategory.title`; and a tile 'All mixed'.
- **Hide view:** 'Clue-givers only!', 'Guessers, look away', and a button 'Tap to show'.
- **Card view:** the category icon and title, the word in big letters inside a `FittedBox(fit: BoxFit.scaleDown)`, and the buttons 'Hide' and 'Next card'.
- The AppBar back button on the hide and card views goes back to the category view. On the category view it leaves the game (normal `Navigator.pop`).

- [ ] **Step 1: Write the failing widget tests.** Each pumps `MaterialApp(home: ClueCardsScreen(rng: Random(5)))`. A helper `String shownWord(WidgetTester t)` reads the `Text` with key `ValueKey('clue-word')`.

```dart
testWidgets('picking a category shows the hide screen, then the word', (t) async {
  // tap 'Animals' → expect 'Clue-givers only!' and no ValueKey('clue-word')
  // tap 'Tap to show' → expect clueWords[english][animals] contains shownWord(t)
});

testWidgets('Hide keeps the same word', (t) async {
  // Animals → Tap to show → w = shownWord; tap 'Hide'; expect 'Clue-givers only!'; tap 'Tap to show'; expect shownWord == w
});

testWidgets('Next card hides the new word until Tap to show', (t) async {
  // Animals → Tap to show → w1; tap 'Next card'; expect 'Clue-givers only!' and no clue-word;
  // tap 'Tap to show'; expect shownWord != w1
});

testWidgets('Malay and back to another category draws from the new list', (t) async {
  // tap 'Malay', tap 'Food', Tap to show → expect clueWords[malay][food] contains word;
  // tap back (find.byTooltip('Back')) → category view; tap 'Places', Tap to show → clueWords[malay][places] contains word
});

testWidgets('the longest word fits a small phone', (t) async {
  // t.view.physicalSize = Size(360, 760); devicePixelRatio = 1; addTearDown(t.view.reset)
  // for every category in both languages, find the longest word; use 'All mixed' + Mixed and flip
  // Next card / Tap to show 400 times; expect(t.takeException(), isNull) after each pump
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `flutter test test/clue_cards_test.dart`
Expected: FAIL to compile because `ClueCardsScreen` isn't defined.

- [ ] **Step 3: Implement `clue_style.dart`** with `class CColors` holding `deep` `0xFF0F2A2E`, `teal` `0xFF00897B`, `tealLight` `0xFF4DB6AC`, `coral` `0xFFFF7043`, `cream` `0xFFFFF3E0` and `card` `0x22FFFFFF`.

- [ ] **Step 4: Implement `clue_cards_screen.dart`.** The state holds `LangPick lang`, `Set<ClueCategory>? cats` (null means the category view), `ClueCard? card` and `bool showing`. Picking a category sets `cats`, draws `card` and sets `showing = false`. 'Tap to show' sets `showing = true`. 'Hide' sets `showing = false`. 'Next card' draws a new card and sets `showing = false`. Back clears `cats`. Keep one `ClueDeck` for the screen's lifetime.

- [ ] **Step 5: Run the tests to confirm they pass**

Run: `flutter test test/clue_cards_test.dart`
Expected: All tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/games/clue_cards/ test/clue_cards_test.dart
git commit -m "Add the Clue Cards screen"
```

---

### Task 3: Home entry on the Friends tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (add the import near line 86, and add an `_Entry` in `_passPhoneGames` right after the Imposter Word entry, around line 1798)
- Test: `test/friends_tab_test.dart`

**Interfaces:**
- Consumes: `ClueCardsScreen` from Task 2.

- [ ] **Step 1: Add the failing check** to the first test in `test/friends_tab_test.dart`: `expect(find.text('Clue Cards'), findsOneWidget);` after the Imposter Word line. If the Friends list scrolls and the entry is off screen, use `await t.scrollUntilVisible(find.text('Clue Cards'), 200)` first.

- [ ] **Step 2: Run the test to confirm it fails**

Run: `flutter test test/friends_tab_test.dart`
Expected: FAIL, because 'Clue Cards' is found 0 times.

- [ ] **Step 3: Add the `_Entry`:**
  - title 'Clue Cards'
  - the subtitle from Global Constraints
  - `icon: Icons.style`
  - `colors: const [Color(0xFF00897B), Color(0xFF0F2A2E)]`
  - `scoreKey: 'clue_cards'`
  - `howToPlay: 'Pick a category. Two clue-givers see the word, then take turns giving clues to their partners'`
  - `tips`:
    - 'Guessers, look away until the word is hidden.'
    - 'Clue-givers take turns, one clue each. Never say the word!'
    - 'The first pair to guess wins the card.'
    - 'Swap who gives clues, or let others play, whenever you like.'
  - `build: (e) => const ClueCardsScreen()`

- [ ] **Step 4: Run the whole test suite**

Run: `flutter test`
Expected: Every test passes. Also run `flutter analyze`, which should report no new issues in `lib/games/clue_cards/` or `home_screen.dart`.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/home_screen.dart test/friends_tab_test.dart
git commit -m "Add Clue Cards to the Friends tab"
```
