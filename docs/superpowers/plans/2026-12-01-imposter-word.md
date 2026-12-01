# Imposter Word Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A one-phone word imposter game (Kata Rahsia rules) called Imposter Word, on the Friends tab.

**Architecture:** Word pairs in a data file, a pure rules engine (`imposter_logic.dart`) that moves one step at a time (clue, discuss, vote, voted out, Blank guess, over), and plain Flutter screens (setup, word reveal, round play, game over) driven by one stateful root widget. Opened from an `_Entry` whose `build` returns the root widget directly (no Flame). Follows Werewolf's layout but shares no code with it.

**Tech Stack:** Flutter widgets, shared_preferences, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-01-imposter-word-design.md`

## Global Constraints

- Display name exactly **Imposter Word**. Roles shown as Civilian, Imposter, Blank.
- 3–10 players, one phone, no narrator, no computer players. Clues are said aloud, never typed.
- Imposters: 1 for 3–6 players; 7–10 may set 1 or 2, default 2. Two imposters share the same imposter word.
- Imposter is never told they are the imposter. Blank sees "You have no word". Blank allowed from 5 players, default off.
- Start blocked unless civilians > imposters + Blank, names unique (case-insensitive) and non-blank, at least one pack.
- Language: English / Malay / Mixed. Packs: Food, Places, Animals, Things at Home, Raya; 15 pairs per pack per language. A pair is always one language.
- Discussion default 2 minutes, settable 1–5, Skip and +1 minute. Tie = nobody out.
- Voted-out screen never shows either word.
- Score: civilian win +1 per civilian; imposter win +2 per imposter and Blank; Blank right guess +2 to the Blank alone. Kept across Play again, reset on New players, not saved.
- Files under `lib/games/imposter_word/`; tests `test/imposter_word_test.dart`; `scoreKey: 'imposter_word'`; names key `imposter_word_names`; only existing `Sfx` sounds; Werewolf files untouched.
- `flutter analyze` adds no issues; `flutter test` green; screens work at 360 px width.

## Review Focus

- A word showing before "I'm <name>" is tapped or after letting go (Task 4 test `each player sees their word only while holding`).
- Either word showing on the voted-out screen (Task 5 test `the voted-out screen never shows a word`).
- A quick double tap on a vote counting twice (Task 2 test `votes outside the vote step are ignored`).
- Removing players after choosing 2 imposters, leaving 2 imposters for 5 players (Task 3 test `the imposter count follows the group size`).
- A pair whose two words are the same, or a pack with fewer than 15 pairs in a language (Task 1 test `every pack has 15 distinct pairs per language`).

---

### Task 1: Word pairs and the pair deck

**Files:**
- Create: `lib/games/imposter_word/imposter_words.dart`
- Test: `test/imposter_word_test.dart`

**Interfaces:**
- Produces:
  - `enum WordLang { english, malay }`
  - `enum LangChoice { english, malay, mixed }` with `String get title` ('English', 'Malay', 'Mixed').
  - `enum Pack { food, places, animals, home, raya }` with `String get title` ('Food', 'Places', 'Animals', 'Things at Home', 'Raya').
  - `class WordPair { const WordPair(this.a, this.b); final String a, b; }`
  - `const Map<WordLang, Map<Pack, List<WordPair>>> wordPairs`
  - `class PairDeck { PairDeck({Random? rng}); WordPair next(LangChoice lang, Set<Pack> packs); }` — returns a pair from the chosen packs (Mixed: both languages) not yet returned for that same pool; once the pool is used up it starts over.

Pairs are close but not the same thing (Nasi Lemak / Nasi Kerabu, Pantai / Tasik, Kucing / Harimau, Ketupat / Lemang). Malay pairs are in Malay, English pairs in English.

- [ ] **Step 1: Write the failing tests**

```dart
test('every pack has 15 distinct pairs per language', () {
  for (final lang in WordLang.values) {
    for (final pack in Pack.values) {
      final pairs = wordPairs[lang]![pack]!;
      expect(pairs.length, 15, reason: '$lang $pack');
      for (final p in pairs) {
        expect(p.a.trim(), isNotEmpty);
        expect(p.a.toLowerCase() == p.b.toLowerCase(), isFalse, reason: '${p.a}/${p.b}');
      }
      expect(pairs.map((p) => p.a.toLowerCase()).toSet().length, 15);
    }
  }
});
test('the deck does not repeat until the packs run out', () {
  final deck = PairDeck(rng: Random(1));
  final seen = {for (var i = 0; i < 15; i++) deck.next(LangChoice.english, {Pack.food})};
  expect(seen.length, 15);
  expect(wordPairs[WordLang.english]![Pack.food], containsAll(seen));
  deck.next(LangChoice.english, {Pack.food}); // starts over, no throw
});
test('mixed draws from both languages', () {
  final deck = PairDeck(rng: Random(2));
  final got = {for (var i = 0; i < 30; i++) deck.next(LangChoice.mixed, {Pack.raya})};
  expect(got.length, 30);
  expect(got, containsAll(wordPairs[WordLang.malay]![Pack.raya]!));
});
```

- [ ] **Step 2: Run `flutter test test/imposter_word_test.dart`.** Expected: FAIL (missing file).
- [ ] **Step 3: Write the 150 pairs and `PairDeck`.**
- [ ] **Step 4: Run tests.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Imposter Word word pairs`.

### Task 2: Game engine

**Files:**
- Create: `lib/games/imposter_word/imposter_logic.dart`
- Test: `test/imposter_word_test.dart`

**Interfaces:**
- Consumes: Task 1 (`WordPair`, `LangChoice`, `Pack`).
- Produces:
  - `enum IRole { civilian, imposter, blank }` with `String get title` ('Civilian', 'Imposter', 'Blank').
  - `const int minPlayers = 3, maxPlayers = 10;` `int defaultImposters(int players)` (1 below 7, else 2); `int maxImposters(int players)` (same values).
  - `class IpSetup { int imposters = 1; bool blank = false; LangChoice lang = LangChoice.english; Set<Pack> packs = {...Pack.values}; int talkMinutes = 2; String? problem(int players); }` — null when fine, else a sentence: outside 3–10; imposters outside 1..maxImposters; blank with fewer than 5 players; civilians ≤ imposters + blank; no packs.
  - `class IPlayer { final String name; final IRole role; bool alive = true; }`
  - `enum IPhase { clues, discuss, vote, votedOut, blankGuess, over }`
  - `enum IWinner { civilians, imposters, blank }`
  - `class ImposterGame`:
    - `ImposterGame({required List<String> names, required IpSetup setup, required WordPair pair, Random? rng})` shuffles roles and picks at random which word of the pair the civilians get.
    - `ImposterGame.dealt(List<String> names, List<IRole> roles, {required String civilianWord, required String imposterWord, Random? rng})` for tests.
    - Fields/getters: `players`, `civilianWord`, `imposterWord`, `String? wordOf(int seat)` (null for Blank), `int round` (starts 1), `IPhase phase` (starts `clues`), `List<int> clueOrder`, `int clueIndex`, `int get clueSeat`, `int? lastOut`, `IWinner? winner`, `List<int> get living`.
    - Methods: `void nextClue()` (after the last clue → `discuss`), `void startVote()` (discuss → vote), `void vote(int? seat)` (null = tie: `round++`, new clue order, `clues`; seat must be living and phase `vote`, else ignored; kills, sets `lastOut`, → `votedOut`), `void continueAfterVote()` (from `votedOut`: Blank out → `blankGuess`; else win check, then next round), `void blankGuess(bool right)` (right → winner `blank`, `over`; wrong → win check, then next round), `Map<int, int> points()` (seat → points per the score rule; empty until over).

Clue order: a random living non-Blank seat starts, then the other living seats in seat order, wrapping. Win check: no living imposter and no living Blank → civilians; living civilians ≤ living imposters + Blank → imposters (Blank shares this win).

- [ ] **Step 1: Write the failing tests** (names `['A','B','C','D','E']`, roles `[imposter, civilian, civilian, civilian, blank]` via `.dealt`, words `'Nasi Lemak'` / `'Nasi Kerabu'`)

```dart
test('setup problems are explained', () {
  expect(IpSetup().problem(3), isNull);
  expect(IpSetup().problem(2), isNotNull);
  expect(IpSetup().problem(11), isNotNull);
  expect((IpSetup()..blank = true).problem(4), isNotNull);
  expect((IpSetup()..blank = true).problem(5), isNull);
  expect((IpSetup()..imposters = 2).problem(6), isNotNull);
  expect((IpSetup()..imposters = 2..blank = true).problem(7), isNull);
  expect((IpSetup()..packs = {}).problem(5), isNotNull);
  expect([3, 6, 7, 10].map(defaultImposters), [1, 1, 2, 2]);
});
test('the deal gives the imposter the other word and the Blank none', () { /* real constructor, 7 players, 2 imposters, blank: 2 imposters share imposterWord, 1 blank with wordOf null, 4 civilians with civilianWord; civilianWord != imposterWord; both words from the pair */ });
test('clue order starts with a living non-Blank and goes round', () { /* for seeds 0..20: clueOrder has every living seat once, first is not seat 4, and the rest follow in seat order wrapping */ });
test('a round goes clues, discuss, vote', () { /* nextClue x5 → discuss; startVote → vote */ });
test('a tie starts the next round with nobody out', () { /* vote(null) → round 2, phase clues, all alive */ });
test('votes outside the vote step are ignored', () { /* vote(1) during clues → no change; in vote: vote(1) then vote(2) → only B out; vote on a dead seat ignored */ });
test('voting out every imposter and the Blank wins for civilians', () { /* vote 0, continue; round 2 vote 4, continue → blankGuess; blankGuess(false) → winner civilians; points {1:1,2:1,3:1} */ });
test('a Blank who guesses right wins alone', () { /* vote 4, continue → blankGuess; blankGuess(true) → winner blank, points {4:2} */ });
test('imposters win when civilians are no more than them', () { /* 3 players [imposter, civilian, civilian]: vote 1, continue → winner imposters, points {0:2} */ });
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run tests.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Imposter Word game engine`.

### Task 3: Setup screen, root screen and home card

**Files:**
- Create: `lib/games/imposter_word/imposter_screen.dart` (root `ImposterWordScreen`, stages setup → reveal → play; holds the `PairDeck`, the last `IpSetup` and the score `Map<String, int>` by name), `lib/games/imposter_word/imposter_setup.dart`, `lib/games/imposter_word/imposter_style.dart` (own colours, teal and coral rather than Werewolf's night sky; background widget; `roleIcon(IRole)`).
- Modify: `lib/ui/home_screen.dart` (import + `_Entry` in `_passPhoneGames` right after Werewolf)
- Test: `test/imposter_word_test.dart`, `test/friends_tab_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces: `ImposterWordScreen()`; `ImposterSetup({required void Function(List<String> names, IpSetup setup) onStart, IpSetup? setup})`; `Future<List<String>> loadImposterNames()` / `saveImposterNames(List<String>)` (key `imposter_word_names`, failures ignored as in Werewolf). Keys: `iw_name_field`, `iw_add`, `iw_remove_<i>`, `iw_lang_<LangChoice.name>`, `iw_pack_<Pack.name>`, `iw_imp_minus`, `iw_imp_plus`, `iw_blank_toggle`, `iw_talk_minus`, `iw_talk_plus`, `iw_start`, `iw_problem`.

Setup shows `iw_problem` for `IpSetup.problem`, blank names, or duplicates (case-insensitive) and blocks Start. Imposter count follows `defaultImposters` until changed, and is clamped to `maxImposters` when players are removed; the imposter row is shown only from 7 players; the Blank toggle is disabled below 5 (and turned off if players drop below 5). Back leaves freely from setup.

Card: title `Imposter Word`, subtitle `3 to 10 players. Everyone gets a secret word, but the imposter's is a little different. Find them!`, icon `Icons.theater_comedy`, colors `[Color(0xFF00897B), Color(0xFF263238)]`, `scoreKey: 'imposter_word'`, howToPlay `Pass the phone so everyone sees their word, give one clue each, then vote`, tips: `Hold to see your word, then let go before passing the phone.`, `The imposter isn't told. If the clues don't match your word, it might be you!`, `Give clues that are clear but not too obvious.`, `Vote someone out each round. Find every imposter to win.`.

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('setup needs 3 to 10 unique names', (t) async { /* pump ImposterWordScreen; 2 names → iw_start → iw_problem; add 'ali' after 'Ali' → problem; 3 unique → Start shows 'Pass the phone to Ali' */ });
testWidgets('names are remembered', (t) async { /* add, start; re-pump → names listed */ });
testWidgets('the imposter count follows the group size', (t) async { /* 7 names → shows 2 imposters; iw_imp_minus → 1; add 8th → still 1; back to 7, iw_imp_plus → 2; remove to 6 → imposter row gone and Start works with 1 imposter */ });
testWidgets('the Blank needs 5 players', (t) async { /* 4 names: iw_blank_toggle disabled; 5th name → enabled */ });
```

In `test/friends_tab_test.dart` add `expect(find.text('Imposter Word'), findsOneWidget);` to the Friends tab test (scroll with `t.scrollUntilVisible` if needed).

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement setup, style, root screen, names storage and the home card.**
- [ ] **Step 4: Run tests + `flutter analyze`.** Expected: PASS, no new issues.
- [ ] **Step 5: Commit** `Add Imposter Word setup`.

### Task 4: Secret word reveal

**Files:**
- Create: `lib/games/imposter_word/imposter_reveal.dart`
- Modify: `lib/games/imposter_word/imposter_screen.dart`
- Test: `test/imposter_word_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces: `ImposterReveal({required ImposterGame game, required VoidCallback onDone})`. Keys: `iw_im`, `iw_hold`, `iw_got_it`, `iw_to_middle`.

Per player: "Pass the phone to <name>" + `iw_im` ("I'm <name>") → "Press and hold to see your word"; while held: "Your word" and the word large (Blank: "You have no word" and "Listen to the clues and blend in"); never shows the role for Civilian/Imposter. Releasing hides it; `iw_got_it` appears after the first hold → next player. After the last: "Put the phone in the middle" + `iw_to_middle` → `onDone`. Back during reveal asks "Quit this game?" (as in Werewolf). Sounds: `Sfx.flip` on hold, `Sfx.whoosh` on next, `Sfx.shuffle` on deal.

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('each player sees their word only while holding', (t) async {
  /* dealt 5 as in Task 2; 'Nasi Kerabu' absent; tap iw_im; still absent; startGesture on iw_hold → 'Nasi Kerabu' shown, 'Imposter' text absent; up → hidden; iw_got_it → 'Pass the phone to B'; B holds → 'Nasi Lemak'; … E holds → 'You have no word'; iw_to_middle → onDone */
});
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run tests.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Imposter Word reveal`.

### Task 5: Round play, voting and game over

**Files:**
- Create: `lib/games/imposter_word/imposter_play.dart`
- Modify: `lib/games/imposter_word/imposter_screen.dart`
- Test: `test/imposter_word_test.dart`

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: `ImposterPlay({required ImposterGame game, required IpSetup setup, required Map<String, int> scores, required VoidCallback onPlayAgain, required VoidCallback onNewPlayers})` — adds `game.points()` to `scores` by name once when the game ends. Keys: `iw_clue_next`, `iw_timer`, `iw_skip_talk`, `iw_more_time`, `iw_pick_<seat>`, `iw_tie`, `iw_out_next`, `iw_guess_show`, `iw_guess_right`, `iw_guess_wrong`, `iw_play_again`, `iw_new_players`.

Screens:
- Clues: "Round <n>", "<name>, give your clue", "Say one word or a short phrase about your word", the order with done names ticked, `iw_clue_next`.
- Discuss: `iw_timer` m:ss from `talkMinutes`, `iw_skip_talk`, `iw_more_time` (+60 s); at zero or skip → vote.
- Vote: "Point at who you think is the imposter. Tap the player with the most votes.", `iw_pick_<seat>` for living players, `iw_tie` ("Tie, no one is out").
- Voted out: "<name> is out", then "Imposter!" / "Blank!" / "Not the imposter", `iw_out_next`. No word appears.
- Blank guess: "<name>, say your guess out loud", `iw_guess_show` → shows the civilians' word, `iw_guess_right` / `iw_guess_wrong`.
- Game over: "Civilians win!" / "The imposter wins!" (or "The imposters win!" with 2) / "<name> the Blank wins!", both words ("Civilians: X", "Imposter: Y"), every player's name, role and word, score table sorted high to low, `iw_play_again` (same names and setup, next pair from the deck, scores kept) and `iw_new_players` (setup, scores cleared).
- Back mid-game asks "Quit this game?"; a finished game leaves freely.
- Sounds: vote out `Sfx.select`, imposter found `Sfx.success`, not the imposter `Sfx.error`, win `Sfx.win`, timer end `Sfx.ding`.

- [ ] **Step 1: Write the failing widget tests**

```dart
testWidgets('a whole game plays through to civilians winning', (t) async {
  /* dealt 4 [imposter, civilian, civilian, civilian]; iw_clue_next x4; iw_skip_talk; iw_pick_0 → 'Imposter!'; iw_out_next → 'Civilians win!', 'Nasi Kerabu' and 'Nasi Lemak' listed; scores B,C,D == 1; iw_play_again → called */
});
testWidgets('the voted-out screen never shows a word', (t) async { /* vote out B: 'Not the imposter' shown; find.textContaining('Nasi') findsNothing */ });
testWidgets('a voted-out Blank can guess the word', (t) async { /* dealt 5 with blank at 4; vote 4 → 'Blank!'; iw_out_next → guess; iw_guess_show → 'Nasi Lemak'; iw_guess_right → 'E the Blank wins!' */ });
testWidgets('a tie goes to the next round', (t) async { /* iw_tie → 'Round 2' */ });
testWidgets('the timer counts down and can be extended', (t) async { /* talkMinutes 1: '1:00'; pump 10 s → '0:50'; iw_more_time → '1:50' */ });
testWidgets('leaving mid-game asks first', (t) async { /* ImposterWordScreen inside a Navigator, start a game, maybePop → 'Quit this game?' */ });
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run `flutter test && flutter analyze`; check at 360 px width that setup, reveal, vote list (10 players) and game over show no overflow.** Expected: green, no new issues, no overflow.
- [ ] **Step 5: Commit** `Add Imposter Word play`.
