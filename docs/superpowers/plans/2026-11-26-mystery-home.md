# Mystery Home: Case Files Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Mystery Stories tab into a wooden desk of distinct case files: each case is a coloured folder with a case-number tab, a Polaroid of one of its own rooms, typewriter text and progress stamps. The "More cases" card becomes a sealed CLASSIFIED envelope.

**Architecture:**
- **Case data:** `StoryCase` gains `coverRoom` and `coverColor`, with defaults.
- **Status:** a pure `caseFileStatus()` turns a case and its saved progress into what the folder shows.
- **New widgets:** `CaseFolder`, `SealedEnvelope` and a `PolaroidPainter`, which draws the room's registered art, live in a new `lib/stories/ui/case_file.dart`. `StoriesHome` lays them out.
- **The desk:** the home screen swaps its background for a painted desk while the Mysteries tab is on.

**Tech Stack:** Flutter, flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-26-mystery-home-design.md`

## Global Constraints

- No image files. Everything is drawn in code. No new sounds.
- Case content, wording and saves don't change. The only case edits are the two new cover values.
- **Cover values (verbatim):**

  | Case | coverRoom | coverColor |
  |---|---|---|
  | `frangipani` | `'garden'` | `Color(0xFFE8B4A8)` |
  | `penthouse` | `'living_room'` | `Color(0xFFA8C0E8)` |
  | `night_train` | `'a_corridor'` | `Color(0xFFE8D0A0)` |
  | `unit_901` | `'corridor_9'` | `Color(0xFFB4DCD4)` |
  | `dead_air` | `'studio_on_air'` | `Color(0xFFD8B8E4)` |

- **Defaults:**
  - `coverRoom` → the first room's id.
  - `coverColor` → `Color.lerp(accent, Color(0xFFF2E8D8), 0.6)`.
- **The status line text stays exactly as today:** `'New case'`, `'Chapter x of y'`, `'Solved'` and `'Solved · another path'`. The existing `stories_home_test.dart` must pass unchanged.
- **The envelope keeps the text `'More cases coming…'`.**
- **Stamp text:**
  - `'NEW'` for a new case;
  - `'CH x/y'` for a case in progress;
  - `'SOLVED'` for a solved one;
  - the sticky note reads `'another path…'`.
- **Case numbers:** `'CASE 01'`, `'CASE 02'` and so on, by list order. The envelope is the next number, e.g. `'CLASSIFIED · CASE 06'`.
- **Performance:** no per-frame `Random` and no `saveLayer`. The Polaroid paints the art once at time 0. It doesn't animate and doesn't repaint unless the case changes.
- **Style:** never run `dart format`. Match the file's long-line style. Commit only when the user asks.

## Review Focus

1. **The smallest phone (320 wide) with long titles and taglines** (Dead Air's tagline is the longest): there must be no overflow, and the Polaroid must not cover the text. → Task 2, test `folders fit every phone size`.
2. **A torch room as a cover:** it must still look lit (only the room art is drawn, no darkness or torch), and so must a cover room that has no art registered. → Task 2, test `polaroid draws art without darkness` and `missing art draws a blank photo`.
3. **A save from an old version with no rating:** a solved case with `bestRating == null` shows SOLVED with no rating line and no crash. → Task 1, test `solved without rating`.
4. **The chapter count on a two-path case** (Unit 9-01, where 5A and 5B both show as "Chapter 5"): the dots and the stamp follow the shown numbers, not chapter indexes. → Task 1, test `branching case counts shown chapters`.
5. **A tap during the 150 ms lift:** a second tap mustn't open the intro twice. → Task 2, test `double tap opens one intro`.

---

### Task 1: Cover settings and the folder status

**Files:**
- Modify:
  - `lib/stories/engine/case_data.dart`: `StoryCase` constructor, fields and `copyWith`.
  - Each `lib/stories/cases/*/*_case.dart`: add the two cover values only.
- Create: `lib/stories/ui/case_file_status.dart`
- Test: `test/stories/case_file_test.dart` (create)

**Interfaces:**
- Produces:
  - `StoryCase.coverRoom` (`String`, the resolved id) and `StoryCase.coverColor` (`Color`, resolved). Constructor parameters: `String? coverRoom`, `Color? coverColor`.
  - `enum FileState { fresh, inProgress, solved }`
  - `class CaseFileStatus { final FileState state; final int chapter; final int chapters; final String? rating; final bool otherPath; String get line; String get stamp; }`
    - `line` is the exact status text from Global Constraints.
    - `stamp` is `'NEW'`, `'CH x/y'` or `'SOLVED'`.
    - `chapter` is the shown chapter number, starting at 1; `chapters` is `chapterTotal`.
  - `CaseFileStatus caseFileStatus(StoryCase c, CaseProgress? p)`. The logic matches `_StoriesHomeState._status` today, plus `rating: p.bestRating` and `otherPath: StoryRunner.otherPathLeft(c, p)`.

- [ ] **Step 1: Write the failing tests** in `case_file_test.dart`:
  - `every case has a cover room it owns`: for each `allCases`, `c.rooms.any((r) => r.id == c.coverRoom)`.
  - `cover values`: each case's `coverRoom` and `coverColor` match the Global Constraints table.
  - `cover colours all differ`: `allCases.map((b) => b().coverColor).toSet().length == allCases.length`.
  - `defaults`: `testCase().coverRoom == testCase().rooms.first.id`, and `coverColor == Color.lerp(accent, const Color(0xFFF2E8D8), 0.6)`.
  - `new case`: `caseFileStatus(c, null)` has state `fresh`, line `'New case'` and stamp `'NEW'`.
  - `in progress`: with `CaseProgress()..chapter = 1` on `testCase()`: `inProgress`, line `'Chapter 2 of 2'`, stamp `'CH 2/2'`, `chapter == 2`, `chapters == 2`.
  - `branching case counts shown chapters`: on `buildUnit901Case()` with `chapter = 6` (the index of `u6`, after both 5A and 5B), `chapter == 6` and `chapters == 7`, and stamp `'CH 6/7'`.
  - `solved`: with `finished = true` and `bestRating = 'Sharp-eyed Detective'`: `solved`, stamp `'SOLVED'`, line `'Solved'`, rating set, `otherPath` false.
  - `solved without rating`: `finished = true` and no rating gives `rating == null`, and still line `'Solved'`.
  - `another path`: `testBranchCase()` with `finished` and `pathsSolved = {'trusted'}` gives `otherPath` true and line `'Solved · another path'`.
- [ ] **Step 2:** Run `flutter test test/stories/case_file_test.dart`. Expected: FAIL (no `coverRoom`, no `caseFileStatus`).
- [ ] **Step 3:** Implement the fields (resolve the defaults in the constructor initialiser list, and carry them through `copyWith`), the five case values, and `case_file_status.dart`.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS, including the unchanged Case 1–5 tests.
- [ ] **Step 5:** Commit (only if asked) with the message `feat(stories): case cover settings and file status`.

---

### Task 2: The case files, the envelope and the desk

**Files:**
- Create: `lib/stories/ui/case_file.dart`
- Modify:
  - `lib/stories/ui/stories_home.dart`: replace `_CaseCard` and the locked card; use `caseFileStatus`.
  - `lib/ui/home_screen.dart`: the background while `_stories` is on.
- Test: `test/stories/case_file_test.dart`, `test/stories/story_layout_test.dart` (the existing `stories home fits` must still pass), `test/stories/stories_home_test.dart` (unchanged)

**Interfaces:**
- Consumes: `StoryCase.coverRoom`, `StoryCase.coverColor`, `CaseFileStatus` and `caseFileStatus` (Task 1); `roomArt(String)` from `lib/stories/scene/room_art.dart`.
- Produces:
  - **`class CaseFolder extends StatefulWidget`**, built with `CaseFolder({required StoryCase story, required int number, required CaseFileStatus status, required VoidCallback onOpen})`.
    - Key `Key('case_file_${story.id}')`.
    - The tab text is `'CASE ${number.toString().padLeft(2, '0')}'`.
    - It shows:
      - the title;
      - the tagline in a monospace font family (`'Courier'`, with the fallback `'monospace'`);
      - the status line;
      - a stamp `Text` with key `Key('stamp_${story.id}')`;
      - chapter dots `Key('dots_${story.id}')`, only while in progress (`chapters` dots, the first `chapter` of them filled);
      - a rating `Text` under SOLVED when `rating != null`;
      - a sticky note `Key('sticky_${story.id}')` with `'another path…'` when `otherPath`;
      - a coffee ring when `number.isOdd`;
      - a paper clip.
    - **On tap:** it plays a lift (scale to 1.03, tilt −0.01 rad, 150 ms), calls `onOpen` once, and ignores taps while the lift runs.
  - **`class PolaroidPainter extends CustomPainter`**, built with `PolaroidPainter(Room room)`.
    - It draws `roomArt(room.art)` at time 0 into the photo, scaled to cover the photo's width and centred on the room's upper half. Only the art is drawn: no darkness, torch, hotspots or exits.
    - It falls back to a flat dark fill when `roomArt` has nothing for that id (use whatever `roomArt` returns for unknown ids, and guard against it).
    - `shouldRepaint` is true only when the room changes.
  - **`class SealedEnvelope extends StatelessWidget`**, built with `SealedEnvelope({required int number})`. It shows a wax seal, `'CLASSIFIED · CASE ${number padded}'`, two redaction bars, and `'More cases coming…'`.
  - **`class DeskBackground extends StatelessWidget`**, built with `DeskBackground({required Widget child})`. It paints dark wood planks (`Color(0xFF34221A)`, with alternating `0xFF3A2618` / `0xFF3E2A1C` boards and fine grain lines from a fixed hash) and a warm radial lamp glow at the top centre (`Color(0x38FFD696)` fading to transparent by 55%). The texture is recorded once with `cachedDrawing`, key `'home_desk'`.
- **`StoriesHome`:**
  - Keep the italic `'Solve the mystery. Trust no one.'`.
  - Then `CaseFolder` for each case, numbered by position starting at 1, with 22 px gaps so the tabs show.
  - Then `SealedEnvelope(number: cases.length + 1)`.
  - Keep the bounded/unbounded `LayoutBuilder` behaviour.
- **`home_screen.dart`:** when `_stories`, wrap the body in `DeskBackground` instead of the blue `LinearGradient` `BoxDecoration`. The games tab is unchanged.

- [ ] **Step 1: Write the failing tests** in `case_file_test.dart` (widget tests with `loadRealFonts`):
  - `each case is its own folder`: pump `StoriesHome()`. For every case, `find.byKey(Key('case_file_$id'))` finds one widget, and its tab text is `'CASE 0n'` in list order.
  - `stamps follow progress`: save `testCase` progress as new, in progress (`chapter 1`), and solved with rating. Each time, pump `StoriesHome(cases: [testCase])` and expect the `stamp_test` text `'NEW'`, `'CH 2/2'` and `'SOLVED'`. The dots appear only while in progress. The rating text `'Sharp-eyed Detective'` appears only when solved.
  - `sticky note for another path`: `testBranchCase` solved on one path shows `sticky_test` with `'another path…'`.
  - `sealed envelope ends the list`: `'CLASSIFIED · CASE 06'` and `'More cases coming…'` are found with the real `allCases` (5 cases).
  - `polaroid draws art without darkness`: paint `PolaroidPainter(buildDeadAirCase().room('roof'))` into a 120×100 recorder image. The mean luminance is above 30, which is lit even though the roof is a torch room.
  - `missing art draws a blank photo`: `PolaroidPainter(const Room(id: 'x', name: 'x', art: 'no_such_art'))` paints with no exception.
  - `double tap opens one intro`: tap `case_file_test` twice within 50 ms, then `pumpAndSettle`. `find.byType(CaseIntro)` finds one widget.
  - `folders fit every phone size`: for each `phoneSizes`, pump `MaterialApp(home: Scaffold(body: StoriesHome()))`, settle, and expect `tester.takeException()` to be null, so no `RenderFlex` overflow, including on the Dead Air tagline.
  - `desk only on the stories tab`: pump `MiniGamesApp` with `home_tab_stories` true, and `find.byType(DeskBackground)` finds one widget. With it false, it finds nothing.
- [ ] **Step 2:** Run `flutter test test/stories/case_file_test.dart`. Expected: FAIL (the widgets don't exist).
- [ ] **Step 3:** Implement `case_file.dart`, rewire `StoriesHome`, and switch the background in `home_screen.dart`. Stamps are rotated `Text` widgets with a thick border in a darkened version of the folder colour (SOLVED in `Color(0xFF8A1A10)`). The Polaroid is a white frame tilted −0.08 rad, with a soft shadow, holding a `CustomPaint(painter: PolaroidPainter(story.room(story.coverRoom)))`.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS, including the unchanged `stories_home_test.dart` and the `story_layout_test.dart` `stories home fits`.
- [ ] **Step 5:** Render the tab at phone size: write a throwaway test that pumps `MiniGamesApp` with `home_tab_stories` true at `phoneSizes[1]` and saves a PNG to the scratchpad, then delete the test. Look at it. Every folder must read as a distinct case file, with its Polaroid recognisable as that case's room, and nothing clipped. Iterate until it does.
- [ ] **Step 6:** Run `flutter test` (the whole suite) and `flutter analyze`. Expected: all PASS, with no new issues. Commit (only if asked) with the message `feat(stories): case files on a desk for the mystery home`.
