# Case 3: The Night Train — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Case 3, *The Night Train*: a locked-room murder on an overnight sleeper train with a killer who hunts you. It brings two new reusable puzzle types (Timetable and Hide), three new shocks, and a phone contact that closes.

**Architecture:**
- The case is a new folder, `lib/stories/cases/night_train/`, with the same file layout as Case 2: case, rooms, art, puzzles, script, phone.
- It's registered after Case 2.
- Each new puzzle type is a pure-Dart logic class plus a Flame `StoryPuzzleGame`, dispatched from `buildPuzzle`.
- Engine additions are small and backwards compatible: two `PuzzleType`s, three `ScareKind`s, and `Contact.closedBy`.
- All rooms are drawn with the existing paint kit, to the same standard as the polished Cases 1 and 2.

**Tech Stack:** Flutter, Flame, flame_test, flutter_test, Python `tool/make_sounds.py`.

**Spec:** `docs/superpowers/specs/2026-11-24-night-train-design.md` (story, chapters, puzzles, accusation, phone), built on `docs/superpowers/specs/2026-11-24-story-ui-polish-design.md` (the look and readability standard).

## Global Constraints

- **No image files** in the app. Font files are allowed only under `test/fonts/`.
- **Don't change Case 1 or Case 2** content, wording or saves. All their existing tests must pass.
- **The room world** is 420×760, centred at the origin. **Puzzles** are 420×600.
- **Every puzzle has exactly 3 hints.** Each shock plays once per playthrough and has a `quietText`.
- **Case wording (verbatim):**
  - `contentWarning`: `'Contains murder, a killer who hunts you, and sudden shocks.'`
  - `shockLabel`: `'Sudden shocks'`
  - `accuseQuestion`: `'Who killed Datuk Rahim Othman?'`
  - The 4th slot title: `'The Chain Explained'`
- **Case id:** `'night_train'`. **Accent:** `Color(0xFFD9A441)` (lamp amber). **Ambience:** `Sfx.trainRumble`.
- **Torch rooms:** every room except `dining_car`, `pantry` and `platform_padang_besar`, which use `SearchTool.lens` with darkness 0.
  - Torch rooms use the default darkness 0.82.
  - `cabin_7`, `luggage_van` and `carriage_b` use **0.9**.
- **Art** uses `lib/stories/scene/paint_kit.dart`, with unique cache keys prefixed `nt_`. Glows (`registerRoomGlow`) are only for torch rooms. There's no per-frame `Random`, no per-frame texture building, and no `saveLayer` in the art.
- **Timetable times** (from the spec):
  - KL Sentral departs 10:00 pm
  - Rawang 10:40–10:45 pm
  - Berkelah Tunnel 11:15–11:21 pm
  - Tanjung Malim 11:30–11:33 pm
  - body found 11:40 pm
  - Ipoh 1:30–1:40 am
  - Taiping 2:45–2:48 am
  - signal stop 3:20–3:50 am
  - Butterworth 4:30–4:45 am
  - Alor Setar 5:15–5:18 am
  - Padang Besar 6:00 am
- **Chapter `timeLabel`s:**
  1. `'11:50 pm · Next stop: Ipoh, 1:30'`
  2. `'12:30 am · Next stop: Ipoh, 1:30'`
  3. `'1:10 am · Ipoh in 20 minutes'`
  4. `'1:35 am · Stopped at Ipoh'`
  5. `'2:55 am · Leaving Taiping'`
  6. `'3:20 am · Signal stop, lights out'`
  7. `'6:00 am · Padang Besar, the border'`
- **Hide puzzle values:** cone **60°** and **180 px**, move time **0.8 s**, 8–10 hiding spots, a fixed looping patrol, at least **two** winning routes, and a run of about 60–90 s.
- **Being caught in Hide** restarts the puzzle, keeps hints used, and **does not count against the rating**.
- **Style:** never run `dart format` (the repo uses long lines). Match the surrounding style by hand.
- **Commits:** only when the user asks. Skip the per-task Commit steps unless the user has said to commit.

## Review Focus

1. **Quitting Hide halfway and coming back.** It must start clean: player at the start, patrol at t=0, hints kept. → Task 3, test `reopening hide starts fresh`.
2. **Shocks switched off.** Getting caught in Hide shows the quiet text with no flash or sting. The three new shocks show their `quietText`. → Task 3, test `caught with shocks off is quiet`. Task 5, test `new scares have quiet versions`.
3. **Pairing a true timetable entry, or the same false entry twice.** Neither is ever solved or double-counted. → Task 1, test `true entries and repeats are refused`.
4. **Nurul's chat after she dies.** It's read-only, nothing more can be asked, there's no patience dot, it isn't counted as a silence, and new evidence about her never reopens it. → Task 4, test `closed contact stays closed`.
5. **A Case 3 save loaded mid-chapter.** It reopens correctly in its room, with chips in the bottom bar. → Task 7, test `mid-case save resumes` (chapter 4, explore step, `luggage_van`).

---

### Task 1: Timetable puzzle

**Files:**
- Create: `lib/stories/puzzles/timetable/timetable_logic.dart`, `lib/stories/puzzles/timetable/timetable_game.dart`
- Modify: `lib/stories/engine/case_data.dart` (`PuzzleType` gains `timetable`), `lib/stories/puzzles/story_puzzle.dart` (`buildPuzzle`), `lib/stories/engine/case_check.dart`
- Test: `test/stories/puzzles_f_test.dart` (create)

**Interfaces:**
- Produces, in `timetable_logic.dart`:
  - `class TimetableRow { const TimetableRow({required this.id, required this.label, required this.time}); final String id, label, time; }`. `time` is display text such as `'10:40–10:45 pm'`.
  - `class TimetableEntry { const TimetableEntry({required this.id, required this.text, this.isFalse = false}); }`
  - `class TimetableProof { const TimetableProof({required this.id, required this.label}); }`
  - `class TimetableConfig { const TimetableConfig({required this.rows, required this.entries, required this.proofs, required this.accepted}); final Map<String, Set<String>> accepted; }`. This maps each false entry id to the accepted proof ids. A proof id may be a row id or a proof id.
  - `enum PairResult { paired, fitsTimetable, wrongProof, alreadyPaired }`
  - `class TimetablePuzzle { TimetablePuzzle(this.config); PairResult pair(String entryId, String proofId); Set<String> get paired; bool get solved; }`
  - `List<String> timetableProblems(TimetableConfig c)`. It returns problem strings for: an unknown id in `accepted`; a false entry with no accepted proof; a key in `accepted` that isn't a false entry.
- Produces, in `timetable_game.dart`: `class TimetableGame extends StoryPuzzleGame`.
  - Layout: the rows as a strip down the left (x −200..−60); the entries as cards on the right (−50..200); the proofs as chips along the bottom.
  - Tapping an entry, then a proof or row, calls `pair`.
  - Feedback copy:
    - `fitsTimetable` → `'That one fits the timetable.'`
    - `wrongProof` → `"That doesn't disprove it."`
  - It solves when `solved` is true.
  - All text goes through `drawTextIn`.

- [ ] **Step 1: Write the failing tests** in `puzzles_f_test.dart`, using a fixture config with the spec's 3 false entries (`'11:12 pm, seat B14, punched'`, `'11:18 pm, cabin A5, punched'`, `'11:25 pm, seat B09, punched'`), 2 true entries, the timetable rows, and proofs `stub_b14_rwg`, `stub_a5_tjm`, `ticket_b09_unpunched`:
  - `pairs each false entry with its proof`: three `pair` calls return `paired`, then `solved` is true.
  - `true entries and repeats are refused`: pairing a true entry gives `fitsTimetable`; pairing a false entry twice gives `alreadyPaired`; the size of `paired` is unchanged.
  - `wrong proof is refused`: `pair('e1218', 'stub_b14_rwg')` gives `wrongProof`.
  - `timetableProblems flags bad configs`: a config whose false entry has no proof → a non-empty list.
  - `timetable game draws`: `GameTester<StoryPuzzleGame>` renders it at 420×600 with `drawTextOverflows == 0` (call `loadRealFonts()` first).
- [ ] **Step 2:** Run `flutter test test/stories/puzzles_f_test.dart`. Expected: FAIL (the files don't exist).
- [ ] **Step 3:** Implement the logic, the game, `PuzzleType.timetable`, and the `buildPuzzle` case. In `validateCase`, add `timetableProblems` for every timetable puzzle.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 5:** Commit (only if the user asked) with the message `feat(stories): timetable puzzle`.

---

### Task 2: Hide puzzle logic

**Files:**
- Create: `lib/stories/puzzles/hide/hide_logic.dart`
- Test: `test/stories/hide_logic_test.dart` (create)

**Interfaces:**
- Produces:
  - `class HideSpot { const HideSpot({required this.id, required this.pos, this.exposed = false}); final String id; final Offset pos; final bool exposed; }`
  - `class PatrolStep { const PatrolStep({required this.to, required this.walk, this.pause = 0, this.lookDeg}); final Offset to; final double walk, pause; final double? lookDeg; }`. `walk` is the seconds taken to reach `to`. `lookDeg` is the heading during the pause; when it's null, the walking heading is kept.
  - `class HideConfig { const HideConfig({required this.spots, required this.edges, required this.patrol, required this.start, required this.exit, this.coneDeg = 60, this.coneLength = 180, this.moveTime = 0.8, this.patrolStart = Offset.zero}); final List<(String, String)> edges; }`
  - `enum HideState { playing, caught, escaped }`
  - `class HideLogic`, with:
    - `HideLogic(this.config)`;
    - `HideState get state`;
    - `String get spotId` (the last spot reached);
    - `Offset get playerPos`;
    - `bool get moving`;
    - `bool canMoveTo(String id)` (a neighbour, not while moving, while playing);
    - `bool moveTo(String id)`;
    - `void tick(double dt)`;
    - `(Offset pos, double headingRad) patrolAt(double t)` (the patrol loops; `t` is seconds since reset);
    - `double get time`;
    - `bool inCone(Offset p, Offset at, double heading)`;
    - `void reset()`.
  - `List<String> hideProblems(HideConfig c)`. It flags unknown edge ids, and a graph with no path from start to exit.
- **Rules:**
  - The player is **exposed** while moving, and while standing on an `exposed` spot.
  - Each `tick`, if exposed and `inCone(playerPos, patrol position, heading)`, the state becomes `caught`.
  - Reaching `exit` sets `escaped`.
  - `inCone`: the distance is ≤ `coneLength`, and the absolute angle between `heading` and `(p - at)` is ≤ `coneDeg/2`.
  - The patrol is deterministic: a pure function of `time`.

- [ ] **Step 1: Write the failing tests:**
  - `patrol is deterministic`: `patrolAt(12.3)` is equal twice, and equal after `reset()` plus ticks summing to 12.3.
  - `cone edges`: with heading 0 (pointing +x), at = origin, cone 60°/180:
    - `inCone(Offset(179, 0))` is true; `Offset(181, 0)` is false;
    - the point at 29° and distance 100 is true; at 31° it's false.
  - `moving while lit is caught`: in a 2-spot config where the patrol stands still facing the path, `moveTo` then `tick(0.4)` gives `caught`.
  - `waiting in a safe spot is never caught`: on a non-exposed start spot, `tick(1/30)` for 300 s never gives `caught`.
  - `two scripted routes escape`: on the real P12 config (exported from Task 7 as `nightTrainHideConfig`; here use a local fixture with the same shape), two different move schedules, each a list of `(atTime, spotId)`, both reach `escaped`.
  - `hideProblems finds unreachable exit`: a config with the exit not connected → a non-empty list.
- [ ] **Step 2:** Run `flutter test test/stories/hide_logic_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implement. The player's position interpolates linearly between spots over `moveTime`.
- [ ] **Step 4:** Run it. Expected: PASS.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): hide puzzle logic`.

---

### Task 3: Hide puzzle game

**Files:**
- Create: `lib/stories/puzzles/hide/hide_game.dart`
- Modify: `lib/stories/engine/case_data.dart` (`PuzzleType.hide`), `lib/stories/puzzles/story_puzzle.dart` (`buildPuzzle` passes `shocksOn: runner.progress.jumpScares`), `lib/stories/engine/case_check.dart` (`hideProblems`), `lib/services/sound.dart` and `tool/make_sounds.py` (`Sfx.caught`, a short sting)
- Test: `test/stories/hide_game_test.dart` (create)

**Interfaces:**
- Consumes: `HideLogic`, `HideConfig` and `hideProblems` (Task 2).
- Produces: `class HideGame extends StoryPuzzleGame { HideGame(this.config, {required this.shocksOn}); }`
- **Drawing:**
  - A dark carriage seen from above: berths on both sides of the aisle.
  - Spots are drawn as hiding-place shapes, with exposed ones in the aisle marked subtly.
  - The patrol is a figure with a torch cone, a soft warm gradient.
  - The player is a small dot.
  - Tappable neighbours get a faint ring.
- **Input:** tapping within 30 px of a spot calls `moveTo`.
- **Caught:** if `shocksOn`, a white flash fading over 0.5 s plus `Sfx.caught`; otherwise the centred text `'He found you.'`. After 1.2 s, `reset()`.
- **Escaped:** the puzzle is solved.
- **Hints:** the 3 hint strings come from the `PuzzleSpec`, as usual.

- [ ] **Step 1: Write the failing tests:**
  - `hide game draws`: `GameTester` renders it at 420×600 without errors.
  - `caught with shocks off is quiet`: build with `shocksOn: false`, force a catch by moving into the cone, then `update(0.1)`. The game's `@visibleForTesting String? get banner == 'He found you.'` and `flashAlpha == 0`.
  - `caught resets after 1.2s`: after a catch, `update(1.3)`, then `logic.state == playing`, `logic.spotId == config.start` and `logic.time < 0.1`.
  - `reopening hide starts fresh`: build, move one step, dispose. Build a new game from the same spec: the player is at start and `time == 0`.
  - `escape solves`: drive a winning schedule through `tapAt` plus `update`, then the solved callback fires.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement the game, the `buildPuzzle` case, the case-check hook, and `Sfx.caught` (add it to `make_sounds.py`, run `python3 tool/make_sounds.py`, and register the asset like the existing sounds).
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): hide puzzle`.

---

### Task 4: A contact that closes

**Files:**
- Modify: `lib/stories/engine/phone_data.dart` (`Contact.closedBy`), `lib/stories/engine/story_runner.dart`, `lib/stories/engine/case_check.dart`, `lib/stories/ui/phone/chat_screen.dart`
- Test: `test/stories/phone_logic_test.dart` (add a group), `test/stories/phone_ui_test.dart` (add a test)

**Interfaces:**
- Produces:
  - `Contact({..., Need? closedBy})`. The contact is closed once `closedBy.met(progress)`.
  - `bool StoryRunner.isClosed(String contactId)`.
  - `availableQuestions` returns `[]` for a closed contact. `ask` on a closed contact throws `StateError`. A closed contact is never added to `silenced`, and `_addEvidence` never reopens it.
  - **Chat screen:** when the contact is closed, the history stays, and the question chips and patience dots are hidden. A footer reads `'This chat has ended.'` (key `Key('chat_closed')`).
  - **Case check:** for every `ChatQuestion` whose `gives` includes needed evidence (explore goals or accepted accusation evidence), its `need` must be satisfiable before the contact's `closedBy`. Check it as: the question's `need.chapter` < `closedBy.chapter`, or `closedBy.done` is not a subset of `need.done`. Otherwise it's an error: `'<q.id>: needed clue only after <contact> closes'`.

- [ ] **Step 1: Write the failing tests:**
  - `closed contact stays closed`: on a fixture case with contact `nurul` (`closedBy: Need(done: {'e_nurul_found'})`), after adding `e_nurul_found`:
    - `isClosed('nurul')` is true;
    - `availableQuestions('nurul')` is empty;
    - adding new evidence with `about: ['nurul']` leaves it closed;
    - `silencedCount` is unchanged.
  - `case check refuses a needed clue after close`: a fixture question that gives a needed clue with `need: Need(done: {'e_nurul_found'})` → `validateCase` reports the error.
  - `chat shows ended footer`: pump `ChatScreen` for a closed contact. Expect `Key('chat_closed')` and no question chips.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS. Case 2 has no `closedBy`, so its behaviour is unchanged.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): contacts that close`.

---

### Task 5: New shocks and train sounds

**Files:**
- Modify: `lib/stories/engine/case_data.dart` (`ScareKind` gains `lightsOut`, `note` and `footsteps`), `lib/stories/ui/scare_overlay.dart`, `lib/services/sound.dart`, `tool/make_sounds.py`, plus `pubspec.yaml` if the assets are listed one by one
- Test: `test/stories/scare_test.dart` (add tests), `test/stories/sound_test.dart` (if it lists sounds)

**Interfaces:**
- Produces:
  - `ScareKind.lightsOut`, `ScareKind.note` and `ScareKind.footsteps`, each with a drawn overlay as the spec describes:
    - **lightsOut:** black, a faint figure in a doorway, then the lights return.
    - **note:** a folded note slides under a door and unfolds, showing the note's words.
    - **footsteps:** a cabin door seen from inside, a shadow under the gap, and the handle turning.
  - The `note` overlay shows the note's words from a new optional `ScareSpec.caption` (a `String?`, default null). Case 1 and 2 scares are unchanged.
  - New `Sfx` values, made by `make_sounds.py`:
    - `trainRumble` (a loopable, low rhythmic clack);
    - `tunnel` (a roar swell);
    - `footsteps` (slow steps, plus a handle creak);
    - `paperSlide`;
    - `powerDown` (a clunk, then the hum dying);
    - `stationChime`;
    - `radioStatic`;
    - `whistle`;
    - `torchClick`.

- [ ] **Step 1: Write the failing tests:**
  - `new scares draw`: for each new kind, `showScare(..., loud: true)` pumps without exception at 390×844.
  - `new scares have quiet versions`: with `loud: false`, each shows its `quietText` and no overlay drawing (match the existing quiet-scare test pattern).
  - `train sounds exist`: every new `Sfx` maps to an asset file that exists on disk.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the overlays (drawn in code, in the style of the existing overlays) and the sounds. Run `python3 tool/make_sounds.py` to write the wav files into `assets/audio/`.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): train shocks and sounds`.

---

### Task 6: The case, rooms and Chapters 1–3

**Files:**
- Create: `lib/stories/cases/night_train/night_train_case.dart`, `night_train_rooms.dart`, `night_train_puzzles.dart`, `night_train_script.dart`, `night_train_phone.dart`, and `night_train_art.dart` (registration only, with plain placeholder painters per art id for now: shaded walls and floor via the kit)
- Modify: `lib/stories/story_registry.dart` (append `buildNightTrainCase`)
- Test: `test/stories/night_train_test.dart` (create)

**Interfaces:**
- Consumes:
  - `PuzzleType.timetable` and `TimetableConfig` (Task 1);
  - `PuzzleType.hide` and `HideConfig` (Tasks 2–3);
  - `Contact.closedBy` (Task 4);
  - the new `ScareKind`s and `ScareSpec.caption` (Task 5);
  - `Sfx.trainRumble`.
- Produces:
  - `StoryCase buildNightTrainCase()`;
  - art ids `nt_<room id>`;
  - `const HideConfig nightTrainHideConfig` (exported for tests; it's filled in Task 7, and a stub is fine here).
- **Rooms** (ids from the spec): `a_corridor`, `cabin_3`, `cabin_6`, `cabin_7`, `carriage_b`, `dining_car`, `pantry`, `staff_compartment`, `luggage_van`, `platform_padang_besar`. Exits follow the carriage order **C → A → B → D**:
  - `dining_car` ↔ `a_corridor`, and `dining_car` ↔ `pantry`;
  - `a_corridor` ↔ `cabin_3`, `cabin_6`, `cabin_7`, and `carriage_b`;
  - `carriage_b` ↔ `staff_compartment` ↔ `luggage_van`.
- **Suspects:** `roslan`, `weijie`, `salmah`, `victor` and `nurul`, with names, roles and colours from the spec. **Extra speakers:** `meiling` ("Inspector Tan"), `wong` ("Dr. Wong") and `conductor`.
- **Evidence ids:** `e_<short>`, with every clue in the spec's Ch 1–3 bullets as its own evidence. Lies are `kind: EvidenceKind.lie` with `about: [suspect]`.
- **Puzzles P1–P6** use the spec's types:
  - `p1_cabin7` (roomSearch, torch, 6 targets);
  - `p2_briefcase` (codeLock);
  - `p3_tunnel` (logicGrid, 5×5, one person per place, with the spec's places and answer);
  - `p4_lies` (present: Wei Jie ← order pad, Victor ← notebook);
  - `p5_cabin6` (roomSearch, 5 targets);
  - `p6_doorlog` (logReader, 3 suspicious entries).
- **Chapters 1–3:** steps and scares follow the spec:
  - `s1_lights` is `lightsOut`;
  - `s2_note` is `note`, with caption `'Get off at Ipoh, Inspector. Before it\'s you.'`;
  - the Ch 2 "stamp" line from Roslan, verbatim: `"My punch stamps the code of the station we're at, so nobody can say they were checked when they weren't."`;
  - the evidence fact `e_stamp_rule`: `'Ticket stamps show the station where the ticket was punched.'`
- **Chapters 4–7:** for now each is a single `DialogueStep` stub plus the Ch 7 `AccuseStep`, so the case is valid. Task 7 replaces them.
- **The phone:** contacts `wong` (friendly, appears in Ch 1), and `roslan`, `weijie`, `salmah`, `victor` and `nurul` (suspects, appear in Ch 2). `nurul` has `closedBy: Need(done: {'e_nurul_found'})`. Each suspect has 4–6 questions, at least one of them bad. No needed clue comes from chats.

- [ ] **Step 1: Write the failing tests** in `night_train_test.dart`:
  - `case is valid`: `validateCase(buildNightTrainCase())` is empty.
  - `registered after case 2`: `allCases.map((b) => b().id)` ends with `['frangipani', 'penthouse', 'night_train']`.
  - `case 3 wording`: the four verbatim strings from Global Constraints.
  - `chapter time labels`: chapters 1–3 have the three verbatim `timeLabel`s.
  - `p3 tunnel grid has exactly one solution`: `solutionsFor(config).length == 1` (the existing logic-grid helper).
  - `p6 flags exactly the three Cabin 6 entries`: the 11:16 STAFF-02 entry, the 11:20 STAFF-02 entry, and "check-in: none".
  - `chapters 1-3 can be played with the intended answers`: drive the runner as `penthouse_test.dart` does (inspect every goal hotspot, solve each puzzle) to the start of Ch 4.
  - `every suspect has a bad question`.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement. The dialogue is written from the spec outline: short, tense lines, with Roslan warm and helpful, and no gore.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS. The existing layout sweep in `story_layout_test.dart` now also covers Case 3, and must pass with no overlaps.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): night train case, chapters 1-3`.

---

### Task 7: Chapters 4–7, the accusation and the ending

**Files:**
- Modify: `lib/stories/cases/night_train/night_train_case.dart`, `night_train_puzzles.dart`, `night_train_script.dart`, `night_train_phone.dart`
- Test: `test/stories/night_train_test.dart` (add tests)

**Interfaces:**
- Consumes: Tasks 1–6.
- Produces: the full `nightTrainHideConfig` (8–10 spots, a looping patrol along the aisle with a 3-beat "listen" pause at the toilet door, cone 60°/180, move 0.8 s, at least two winning routes, a run of about 60–90 s).
- **Puzzles P7–P12:**
  - `p7_van` (soundSearch, the dark luggage van; config darkness 0.9 as with the other sound searches);
  - `p8_nurul_phone` (phoneUnlock), unlocking seized phone `nurul_phone`, whose items include the unsent draft, the 11:15 photo in Recently deleted (deleted at 1:36 am), and everyday filler;
  - `p9_diary` (jigsaw), the diary text from the spec;
  - `p10_timetable` (timetable), with the 3 false entries + proofs from the spec, 2–3 true entries outside the tunnel, and the rows from Global Constraints;
  - `p11_door_print` (fingerprint): the match is Roslan, an arch with a ridge break, and exactly one candidate matches every visible feature;
  - `p12_hide` (hide, `nightTrainHideConfig`). Hints:
    1. `'Watch his torch, not him. Move only when the beam points away.'`
    2. `'He stops at the toilet door and listens for three beats. Don't move then.'`
    3. the exact route.
- **Scares:** `s3_footsteps` (`footsteps`, after P8).
- **Incoming messages:**
  - Nurul's text at the start of Ch 4: `'Inspector, I saw who went into Cabin 6. Not a passenger. Meet me at the pantry after Ipoh. Don't tell anyone.'`
  - Dr. Wong before P11: `'Send me the lifts. I'll talk you through the features.'`
- **The accusation:** the killer is `roslan`. The accepted evidence per slot is exactly the spec's table. The master key is evidence but isn't accepted in any slot. The confession and epilogue follow the spec.
- **The rating:** this uses the existing rating rules. Hide catches are not counted, so nothing is recorded for them.

- [ ] **Step 1: Write the failing tests:**
  - `case is valid` (re-run).
  - `chapter time labels`: all 7.
  - `p10 timetable pairs exactly the three false entries`: on its config, `timetableProblems` is empty; the 3 entries are false; their accepted proofs match the spec.
  - `p11 exactly one candidate matches`: Roslan.
  - `p12 hide has two winning routes`: the two scripted schedules from `hide_logic_test`, run on `nightTrainHideConfig`, both escape; `hideProblems` is empty; the escape time is between 60 and 90 s.
  - `full play-through reaches the good ending`: drive the runner through all 7 chapters, with the correct accusation using one accepted item per slot, so `finished` is true and the rating is `Sharp-eyed Detective` with 0 hints.
  - `silencing every living suspect still reaches the ending`: ask a bad question of each living suspect until silenced, then complete the case.
  - `nurul closes when found`: after `e_nurul_found`, `isClosed('nurul')`.
  - `mid-case save resumes`: `CaseProgress.fromJson(p.toJson())` at chapter 4, explore step, room `luggage_van`. Pump `CaseScreen` at 390×844 with real fonts: the top title is `'Luggage van'`, the chips are in the bottom bar, and there's no exception.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement Ch 4–7, P7–P12, the phone additions, and the accusation.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS, including the layout sweep over Case 3.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): night train chapters 4-7`.

---

### Task 8: Draw the train

**Files:**
- Create: `lib/stories/cases/night_train/art/common.dart`, plus one file per room (`a_corridor.dart`, `cabin_3.dart`, `cabin_6.dart`, `cabin_7.dart`, `carriage_b.dart`, `dining_car.dart`, `pantry.dart`, `staff_compartment.dart`, `luggage_van.dart`, `platform.dart`)
- Modify: `lib/stories/cases/night_train/night_train_art.dart` (registration only), `test/stories/visibility_test.dart` (the Case 3 threshold)
- Test: the existing `drawing_test.dart` guards (textures build once, every hotspot sits on drawn art), `visibility_test.dart`, and `screenshots_test.dart`

**Interfaces:**
- Consumes: `paint_kit.dart`, `registerRoomArt` and `registerRoomGlow`. Follow `lib/stories/cases/frangipani/art/` and `lib/stories/cases/penthouse/art/` as the quality bar and structure.
- **Art direction (spec):** a 1980s–90s Malaysian sleeper train at night.
  - Varnished wood panelling and brass fittings in Carriage A.
  - Curtained berths in B.
  - A dining car with lamp-lit tables and a counter.
  - A pantry with a tea urn.
  - A staff compartment with a desk, jacket hooks and a key cabinet.
  - A luggage van with parcels and cages, and the guard's radio.
  - A platform at dawn with a station sign and police.
  - Window blinds with passing lights.
  - **Glows:** compartment lamps, the moon through the window, and the radio LED.
  - Every hotspot object is drawn under its rect.
  - Darkness keeps the dread: cold blue-black outside the torch.

- [ ] **Step 1:** Implement each room's painter and glow.
- [ ] **Step 2:** Run `flutter test test/stories/drawing_test.dart`. Expected: PASS, including `case art builds textures once` and `every hotspot sits on drawn art` for Case 3.
- [ ] **Step 3: Add the Case 3 visibility threshold.** For each Case 3 torch room, with the torch at world `(-190, -360)`, the whole-frame mean luminance must be ≥ `T3`. `T3` = 80% of the lowest measured value, with the numbers written in a comment.
- [ ] **Step 4:** Run `SHOTS_DIR=<scratch>/after flutter test test/stories/screenshots_test.dart` and `STORY_DUMP=<scratch>/after flutter test test/stories/drawing_test.dart`. Read the `night_train_*` images, and iterate until each room reads as a real, lit place with no clutter over the scene.
- [ ] **Step 5:** Run `flutter test`, the whole suite. Expected: all PASS. Commit (only if asked) with the message `art(stories): draw the night train`.
