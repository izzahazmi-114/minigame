# Kutip Kelapa Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pass-the-phone push-your-luck card game (original Flip 7 base rules, kampung coconut theme) for 2–6 friends and computer players.

**Architecture:** Cards and seat scoring in `kelapa_cards.dart`; a pure rules engine `KutipKelapa` in `kelapa_logic.dart` that advances one draw / stay / target choice at a time, so the UI can pause between steps; computer decisions in `kelapa_bot.dart`; a Flame game with setup, pass, table, target and summary screens in `kutip_kelapa_game.dart`. Registered in `_classicGames`.

**Tech Stack:** Flutter, Flame, flame_test.

**Spec:** `docs/superpowers/specs/2026-11-30-kutip-kelapa-design.md`

## Global Constraints

- Files under `lib/games/kutip_kelapa/`; tests in `test/kutip_kelapa_test.dart`; score key `kutip_kelapa`.
- Deck: 94 cards = one 0, one 1, two 2s … twelve 12s; +2 +4 +6 +8 +10; ×2; 3 Hujan (Freeze), 3 Ribut (Flip Three), 3 Tangga (Second Chance).
- Bust on a duplicate number; 7 different numbers = +15 and the round ends; first to 200 wins, highest total wins, ties share.
- Score order: number sum, ×2 doubles that sum only, then + bonus cards, then +15.
- 2–6 seats, each Friend or Computer, at least one Friend. Seat names `Player N`.
- No Flip 7 name, art or card names anywhere in the app.
- View size `Vector2(420, 760)`, camera centred; `flutter analyze` adds no issues; `flutter test` green.

## Review Focus

- A Friend picking a target when the only player still in is themselves: the action auto-targets without a tap (Task 3 test `only one player in: actions target them`).
- The draw pile running out mid-round: discards reshuffle, table cards stay (Task 2 test `empty draw pile reshuffles the discards`).
- A Ribut target who busts mid-flips with set-aside actions: those actions are discarded (Task 3 test `bust during Ribut drops set-aside actions`).
- Taps during a computer turn or while the pass screen shows do nothing to the game (Task 5 play test taps during bot turns).
- Restart returns to setup with totals at 0 (Task 5 play test).

---

### Task 1: Cards, deck and seat scoring

**Files:**
- Create: `lib/games/kutip_kelapa/kelapa_cards.dart`
- Test: `test/kutip_kelapa_test.dart`

**Interfaces:**
- Produces:
  - `enum CardKind { number, plus, times2, hujan, ribut, tangga }`
  - `class KCard { const KCard(this.kind, [this.value = 0]); final CardKind kind; final int value; }` with named constructors `KCard.n(int v)`, `KCard.plus(int v)`, `const KCard.times2()`, `const KCard.hujan()`, `const KCard.ribut()`, `const KCard.tangga()`, and getter `bool get isAction` (hujan/ribut/tangga). Value equality (`==`/`hashCode` on kind+value).
  - `List<KCard> buildDeck()` — unshuffled, 94 cards.
  - `enum SeatState { active, stayed, frozen, busted }`
  - `class KSeat { final List<int> numbers = []; final List<KCard> bonuses = []; bool hasTangga = false; SeatState state = SeatState.active; int total = 0; bool get sevenUnique; int get roundScore; bool get inRound; void clearRound(); }` — `roundScore` is 0 when busted; `inRound` is `state == active`; `clearRound` empties numbers/bonuses, drops the Tangga, sets active.

- [ ] **Step 1: Write the failing tests**

```dart
test('the deck has 94 cards in the right mix', () {
  final d = buildDeck();
  expect(d.length, 94);
  for (var v = 1; v <= 12; v++) { expect(d.where((c) => c == KCard.n(v)).length, v); }
  expect(d.where((c) => c == KCard.n(0)).length, 1);
  for (final v in [2, 4, 6, 8, 10]) { expect(d.where((c) => c == KCard.plus(v)).length, 1); }
  expect(d.where((c) => c.kind == CardKind.times2).length, 1);
  for (final k in [CardKind.hujan, CardKind.ribut, CardKind.tangga]) { expect(d.where((c) => c.kind == k).length, 3); }
});
test('round score: numbers, then x2, then bonuses, then +15', () {
  final s = KSeat()..numbers.addAll([1, 2, 3])..bonuses.addAll([const KCard.times2(), KCard.plus(4)]);
  expect(s.roundScore, (1 + 2 + 3) * 2 + 4);
  s.numbers.addAll([4, 5, 6, 0]);
  expect(s.sevenUnique, isTrue);
  expect(s.roundScore, (21 * 2) + 4 + 15);
  s.state = SeatState.busted;
  expect(s.roundScore, 0);
});
test('bonus cards do not count toward seven different', () { /* 6 numbers + plus cards: sevenUnique false */ });
```

- [ ] **Step 2: Run `flutter test test/kutip_kelapa_test.dart`.** Expected: FAIL (file missing).
- [ ] **Step 3: Implement `kelapa_cards.dart`.**
- [ ] **Step 4: Run `flutter test test/kutip_kelapa_test.dart`.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Kutip Kelapa cards`.

### Task 2: Rules engine — dealing, turns, busts, rounds, game end

**Files:**
- Create: `lib/games/kutip_kelapa/kelapa_logic.dart`
- Test: `test/kutip_kelapa_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `enum KPhase { dealing, turn, chooseTarget, roundOver, gameOver }`
  - `enum DrawOutcome { added, bust, saved, seven, action, tanggaKept, discarded }`
  - `class KDraw { final int seat; final KCard card; final DrawOutcome outcome; }`
  - `class KutipKelapa({required int players, Random? rng})` with fields `List<KSeat> seats`, `List<KCard> deck` (draws take `deck.removeLast()`), `List<KCard> discard`, `int dealer` (starts 0), `int round` (starts 1), `KPhase phase`, `List<int> winners`; getters `int get actor` (whoever must act now), `bool get mustHit` (dealing or forced Ribut flips), `bool get canStay` (`phase == turn && !mustHit`); methods `KDraw hit()`, `void stay()`, `void nextRound()`, `void reset()`; constant `static const int target = 200`.
  - `void startRound()` is called by the constructor and `nextRound`; it shuffles if needed but draws nothing (so tests can stack `deck`).

Rules (from the spec): dealing gives one card to each seat in order starting left of the dealer (`(dealer + 1) % n`), skipping seats no longer in; then `phase = turn` with `actor` = first seat still in after the dealer. After each turn action, the turn passes to the next seat still in. Duplicate number → busted (Task 3 adds Tangga). Seven different → `+15`, round ends at once. Round ends when nobody is in. At round end: add `roundScore` to `total`, move all table cards to `discard`, `phase = roundOver`; if any total ≥ 200, `winners` = all seats with the max total and `phase = gameOver`. `nextRound` moves the dealer one seat on and clears seats. Empty `deck` on a draw: shuffle `discard` into `deck`.

- [ ] **Step 1: Write the failing tests** (helper `stack(g, cards)` sets `g.deck = cards.reversed.toList()`)

```dart
test('dealing gives one card each starting left of the dealer, then turns start', () {
  final g = KutipKelapa(players: 3, rng: Random(1));
  stack(g, [KCard.n(5), KCard.n(6), KCard.n(7)]);
  expect(g.phase, KPhase.dealing);
  expect(g.actor, 1);
  g.hit(); g.hit(); g.hit();
  expect(g.seats.map((s) => s.numbers.single), [7, 5, 6]);
  expect(g.phase, KPhase.turn);
  expect(g.actor, 1);
  expect(g.canStay, isTrue);
});
test('a duplicate number busts', () { /* deal 5,6,7 then seat1 draws 5: outcome bust, state busted, roundScore 0, actor 2 */ });
test('staying banks and passes the turn', () { /* seat1 stays: state stayed, actor 2 */ });
test('seven different numbers ends the round with +15', () { /* stack so seat 1 collects 0..6 while others stay: outcome seven, phase roundOver, seat1.total == 21 + 15 */ });
test('the round ends when nobody is still in, and totals add up', () { /* all stay: roundOver, totals == dealt numbers */ });
test('reaching 200 ends the game; ties share the win', () {
  /* set totals [195, 195, 10], seats 0 and 1 each bank 5: gameOver, winners [0, 1] */
});
test('next round moves the dealer and clears the table', () { /* after roundOver: nextRound → dealer 1, round 2, actor 2, all numbers empty, discard holds old table cards */ });
test('empty draw pile reshuffles the discards', () { /* deck = [], discard = [n(3)] → hit draws n(3) */ });
test('hit and stay do nothing between rounds', () { /* in roundOver: stay() no change; hit() throws StateError */ });
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement the engine (no action cards yet: in this task an action card drawn is set aside as `DrawOutcome.discarded`).**
- [ ] **Step 4: Run tests.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Kutip Kelapa rules engine`.

### Task 3: Action and bonus cards

**Files:**
- Modify: `lib/games/kutip_kelapa/kelapa_logic.dart`
- Test: `test/kutip_kelapa_test.dart`

**Interfaces:**
- Consumes: Task 2.
- Produces on `KutipKelapa`: `int? chooser` (who picks a target, set in `chooseTarget` phase), `KCard? pendingAction`, `List<int> targetChoices`, `void chooseTarget(int seat)`, `int forcedLeft` (Ribut flips still owed), `int? forcedSeat`.

Rules: dealing skips any seat that already holds a card (e.g. after Ribut flips). Bonus cards go to `bonuses` (outcome `added`). Hujan/Ribut: targets = seats still in (drawer included); one choice → resolves at once; otherwise `phase = chooseTarget`, `chooser` = drawer, outcome `action`. Hujan → target `frozen`. Ribut → target owes 3 flips (`mustHit`, `actor` = target), stopping early on bust or seven; Hujan/Ribut drawn during flips are set aside and resolved (with the flipper choosing) after the flips; if the flipper busted, they are discarded. Tangga: first one → `hasTangga`, outcome `tanggaKept` (also during Ribut); second → give to a seat still in without one (choice as above; none → `discarded`). Busting with a Tangga: discard the duplicate and the Tangga, outcome `saved`. After the action resolves, the turn continues from the drawer as normal (dealing continues with the next seat).

- [ ] **Step 1: Write the failing tests**

```dart
test('bonus cards add to the score', () { /* +4 and x2 dealt: bonuses length 2, roundScore follows Task 1 order */ });
test('Hujan freezes the chosen player', () {
  /* seat1 draws hujan: phase chooseTarget, chooser 1, targetChoices [0,1,2]; chooseTarget(2): seat2 frozen, phase turn, actor 2 skipped → next in */
});
test('Ribut makes the target flip three', () { /* chooseTarget(0): forcedSeat 0, mustHit, three hits go to seat 0, then forcedLeft 0 and the turn moves on */ });
test('Ribut stops early on a bust', () { /* second forced flip duplicates: busted, forcedLeft 0 */ });
test('actions drawn during Ribut resolve after the flips', () { /* flips: n(2), hujan, n(9) → after third, phase chooseTarget, chooser = flipper */ });
test('bust during Ribut drops set-aside actions', () { /* flips: hujan then duplicate → no chooseTarget, hujan in discard */ });
test('Tangga saves one bust', () { /* hasTangga, duplicate → outcome saved, still in, hasTangga false, duplicate not in numbers */ });
test('a second Tangga goes to another player or is discarded', () { /* holder draws tangga: chooseTarget among seats in without one; when none, outcome discarded */ });
test('only one player in: actions target them', () { /* others stayed; draw hujan → resolves at once on drawer, no chooseTarget */ });
test('actions dealt during the deal resolve before dealing continues', () { /* seat1 is dealt ribut and picks seat2; seat2 flips 3; dealing then skips seat2 (it already holds cards) and deals seat0 */ });
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run tests.** Expected: PASS (Task 2 tests still pass).
- [ ] **Step 5: Commit** `Add Kutip Kelapa action cards`.

### Task 4: Computer players

**Files:**
- Create: `lib/games/kutip_kelapa/kelapa_bot.dart`
- Test: `test/kutip_kelapa_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces: `enum BotStyle { careful, greedy, crazy }`; `double bustChance(KutipKelapa g, int seat)` (share of `deck` cards that are numbers the seat holds; 0 for an empty deck); `class KelapaBot { KelapaBot(this.style, {Random? rng}); final BotStyle style; bool wantsHit(KutipKelapa g, int seat); int pickTarget(KutipKelapa g, int chooser); }`.

Thresholds (spec): careful stays when bust chance > 0.25 or round total ≥ 20; greedy at > 0.40 or ≥ 30 and always hits holding 6 different; crazy stays at > 0.55 with a 15% random stay/hit flip. Holding a Tangga: hit unless already at 6 different and bust chance > 0.5. Targets: Hujan → the leader still in other than itself, or itself if its own round total ≥ 25; Ribut → the other seat still in with the highest bust chance; Tangga gift → the seat still in with the lowest total.

- [ ] **Step 1: Write the failing tests**

```dart
test('bust chance counts held numbers left in the pile', () { /* seat holds 12; deck has four 12s of 10 cards → 0.4 */ });
test('careful stays sooner than greedy', () { /* same table at bust chance 0.3: careful false, greedy true */ });
test('greedy goes for seven when holding six', () { /* six numbers, high bust chance: wantsHit true */ });
test('Hujan goes to the leader, Ribut to the riskiest', () { /* set up totals / hands; pickTarget returns expected seat */ });
test('a full bot-only game finishes', () {
  final g = KutipKelapa(players: 4, rng: Random(9));
  final bots = [for (var i = 0; i < 4; i++) KelapaBot(BotStyle.values[i % 3], rng: Random(i))];
  var steps = 0;
  while (g.phase != KPhase.gameOver && steps++ < 20000) {
    switch (g.phase) {
      case KPhase.roundOver: g.nextRound();
      case KPhase.chooseTarget: g.chooseTarget(bots[g.chooser!].pickTarget(g, g.chooser!));
      default: (g.mustHit || bots[g.actor].wantsHit(g, g.actor)) ? g.hit() : g.stay();
    }
  }
  expect(g.phase, KPhase.gameOver);
  expect(g.seats.map((s) => s.total).reduce(max), greaterThanOrEqualTo(200));
});
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run tests.** Expected: PASS.
- [ ] **Step 5: Commit** `Add Kutip Kelapa computer players`.

### Task 5: Game screens and home card

**Files:**
- Create: `lib/games/kutip_kelapa/kutip_kelapa_game.dart`
- Modify: `lib/ui/home_screen.dart` (import + `_Entry` at the end of `_classicGames`, before its `];`)
- Test: `test/kutip_kelapa_test.dart`

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: `class KutipKelapaGame extends FlameGame with TapCallbacks, MiniGame<World>` with `KutipKelapaGame({Random? rng})`, `enum KScreen { setup, pass, play, summary }`, fields `KScreen screen`, `int playerCount` (default 3), `List<bool> isFriend` (length 6, default `[true, false, false, false, false, false]`), `KutipKelapa? match`, `final ValueNotifier<String> status`; methods `void changePlayers(int delta)` (clamped 2–6), `void toggleSeat(int i)` (refuses to make the last Friend a Computer), `void startMatch()`, `void petik()`, `void turun()`, `void pickTarget(int seat)`, `void ready()` (leaves the pass screen), `void continueRound()` (from the summary), `String nameOf(int i)` (`Player ${i + 1}`), `static const List<Color> seatColors` (6 colours).

Behaviour: setup screen = −/+ buttons, seat chips (tap toggles Friend/Computer), Start. Computers get styles careful, greedy, crazy in seat order. Dealing and computer actions run automatically, one step every 0.5 s (deal) / 0.8 s (computer). A Friend acts with Petik / Turun buttons (Turun hidden when `!canStay`); forced Ribut flips need Petik taps. Pass screen ("Pass to Player N", seat colour, Ready) shows before a Friend's turn or target choice when the last Friend to act was someone else and there are 2+ Friends. Target choice: eligible seat rows glow; tapping one calls `pickTarget`. Round summary lists round scores and totals; tap continues; at game over, score = highest Friend total, then `endGame()`. Feedback: bust → `Sfx.crash` + shake + "Jatuh!"; seven → `Sfx.cheer` + "Panjat Juara! +15"; saved → "Tangga!"; Hujan → `Sfx.rain`; Ribut → `Sfx.wind`; draw → `Sfx.card`. Status: `Round 3 · Player 2's turn` / `Pick a player` / `Pass the phone`. Taps on the play area while a computer acts or the pass screen shows only work through `ready()`.

Card: title `Kutip Kelapa`, subtitle `Pick coconuts or climb down. Pick the same number twice and you fall! Play with friends on one phone.`, icon `Icons.forest`, colors `[Color(0xFF6D8B3A), Color(0xFF2E3B1F)]`, howToPlay `Petik to take a coconut, Turun to bank your points`, tips: `Two of the same number and you fall: 0 points this round.`, `Collect 7 different numbers for a +15 bonus.`, `Hujan stops a player, Ribut makes them pick 3, Tangga saves you once.`, `Pass the phone when it says so. First to 200 wins!` Results: `('Winner', winners joined with " & ")`, `('Top score', '<max total>')`.

- [ ] **Step 1: Write the failing play tests**

```dart
testWithGame<KutipKelapaGame>('setup rules: 2 to 6 seats, always one friend', () => KutipKelapaGame(rng: Random(1)), (game) async {
  expect(game.screen, KScreen.setup);
  for (var i = 0; i < 10; i++) { game.changePlayers(1); }
  expect(game.playerCount, 6);
  for (var i = 0; i < 10; i++) { game.changePlayers(-1); }
  expect(game.playerCount, 2);
  game.toggleSeat(0);
  expect(game.isFriend[0], isTrue); // last friend can't become a computer
});
testWithGame<KutipKelapaGame>('two friends pass the phone; a friend can finish a game against a computer', () => KutipKelapaGame(rng: Random(2)), (game) async {
  game.changePlayers(1); // 4 seats
  game.toggleSeat(1);    // seats 0 and 1 friends
  game.startMatch();
  var sawPass = false;
  for (var i = 0; i < 200000 && !game.isGameOver.value; i++) {
    switch (game.screen) {
      case KScreen.pass: sawPass = true; game.ready();
      case KScreen.summary: game.continueRound();
      default:
        final m = game.match!;
        game.petik(); // ignored unless it's a friend's move
        if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
        if (m.canStay && game.isFriend[m.actor] && m.seats[m.actor].numbers.length >= 3) game.turun();
        game.update(0.2);
    }
  }
  expect(sawPass, isTrue);
  expect(game.isGameOver.value, isTrue);
  expect(game.score.value, game.match!.seats.take(2).map((s) => s.total).reduce(max));
  game.restart();
  expect(game.screen, KScreen.setup);
  expect(game.score.value, 0);
});
testWithGame<KutipKelapaGame>('taps during a computer turn do nothing', () => KutipKelapaGame(rng: Random(3)), (game) async {
  /* 1 friend + computers; advance until actor is a computer in phase turn; record its numbers; petik()/turun() → unchanged */
});
```

- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement the game and the home card.** Layout: scores row at y −330; current seat's coconuts as round cards in rows at y −120; other seats as compact rows from y 60; Petik/Turun buttons at y 290; deck pile beside the current hand.
- [ ] **Step 4: Run `flutter test && flutter analyze`.** Expected: suite green, no new issues.
- [ ] **Step 5: Commit** `Add Kutip Kelapa game`.
