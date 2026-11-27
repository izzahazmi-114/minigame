# Cooking Stories Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a third home tab, **Cooking Stories**, with one 5-chapter cosy story, *Nenek's Recipe Book*, where every cooking step is a hands-on touch move.

**Architecture:** A new `lib/cooking/` tree, independent of `lib/stories/`. Pure-Dart engine (story data, grading, progress, runner) → reusable Flame "moves", each with a pure-Dart logic class → warm Flutter UI (chapter screen, dialogue, memory card, plate-up, recipe book) → story content in `lib/cooking/nenek/`. The home screen switch goes from two-way to three-way.

**Tech Stack:** Flutter, Flame (`FlameGame`, `GameWidget`, `DragCallbacks`/`TapCallbacks`), `shared_preferences`, flutter_test / flame_test, Python `tool/make_sounds.py` for sounds.

**Spec:** `docs/superpowers/specs/2026-11-27-cooking-stories-design.md`. Read it before starting any task.

## Global Constraints

- Flame world size is **420×760**, portrait, camera anchored at the centre (the same as `lib/games/*`: `camera.viewfinder..anchor = Anchor.center..visibleGameSize = Vector2(420, 760)`).
- No image or audio files are added by hand. Art is drawn on the canvas; sounds come from `tool/make_sounds.py` into `assets/audio/<name>.wav`, one `Sfx` value per file.
- **Do not modify anything under `lib/stories/` or `test/stories/`**, except `test/stories/sound_test.dart` if it must list the new sounds.
- The text is English with Malay words: Nenek, Atuk, cu, santan, lesung, rempah, gula melaka, ikan bilis, pandan. The player is never named or gendered; Nenek calls them "cu".
- Grades are the integers **1, 2, 3**; a move outcome is either a grade or a failure. Dish stars = the mean of the step grades, **rounded half up** (2.5 → 3).
- After the **2nd failure** on the same step, the next attempt is **guided** and **cannot fail** (minimum grade 1).
- Moves with no failure state turn guided after **3 unsuccessful tries or 45 s** on the step, then finish with grade ≥ 1.
- Progress saves after every finished step. Each chapter has its **own** resume index; a replay never resets another chapter's resume point.
- Warm palette only. No dark backgrounds, torch, flicker or scare sounds. Failures play the soft `aww` sound, never `error`.
- Run `flutter analyze` (no new issues) and `flutter test` (all pass) before every commit.

## Review Focus

1. **The app is closed partway through a step.** Expected: reopening resumes at the start of that step, earlier steps' grades are kept, and the fail count restarts at 0. Test: Task 2, `resumes at the start of an unfinished step`.
2. **Replaying a finished chapter while a later one is half done.** Expected: the later chapter's resume point and grades are untouched, and a worse replay never lowers the best stars. Test: Task 2, `replay keeps other chapters and best stars`.
3. **Saved progress is missing, corrupt or from an unknown version.** Expected: a fresh start with no crash. Test: Task 1, `bad saved data loads as fresh progress`.
4. **A second finger lands on a one-finger move, or the finger slides off the board mid-drag.** Expected: the extra finger is ignored; leaving the board ends that stroke cleanly, with no stuck state. Test: Task 3, `second pointer is ignored and drag-off ends the stroke`.
5. **Back button or Exit in the middle of a cook step.** Expected: nothing is graded or saved for that step, and the chapter resumes at it next time. Test: Task 9, `leaving mid-step saves nothing for that step`.

---

## File Structure

```
lib/cooking/
  engine/
    cook_data.dart        # CookStory, CookChapter, Beat types, MoveSpec, MoveKind, Speaker
    grading.dart          # MoveOutcome, dishStars(), AttemptTracker
    cook_progress.dart    # CookProgress (+ JSON), CookProgressStore
    cook_runner.dart      # CookRunner: walks beats, records outcomes, saves
  moves/
    cook_move.dart        # CookMove base game, MoveHost contract, buildMove()
    pour.dart, scoop.dart, plate.dart, stir.dart, knead.dart, roll_balls.dart,
    float_scoop.dart, spread.dart, fold.dart, fry_flip.dart, slice.dart,
    pound.dart, tie.dart  # one file per move: <Move>Logic (pure) + <Move>Game (Flame)
  art/
    cook_paint.dart       # shared warm drawing helpers (board, pot, hands, steam)
    foods.dart            # drawFood(canvas, FoodId, rect, {cooked})
    portraits.dart        # drawCookPortrait(canvas, rect, Speaker)
  ui/
    cook_theme.dart       # CookColors
    cook_dialogue.dart    # CookDialogueBox
    memory_card.dart      # MemoryCard
    cook_step_screen.dart # hosts one move: instruction, gesture hint, redo flow
    plate_up.dart         # PlateUpView
    chapter_screen.dart   # ChapterScreen: drives CookRunner beats
    recipe_book.dart      # RecipeBook: the Cooking tab's home
  nenek/
    nenek_story.dart      # buildNenekStory(): CookStory
    ch1_milo.dart … ch5_rendang.dart   # chapter data + script
    memory_art.dart       # sepia memory scenes
test/cooking/
  grading_test.dart, progress_test.dart, runner_test.dart, moves_*_test.dart,
  ui_test.dart, story_test.dart, home_tab_test.dart
```

Modify: `lib/ui/home_screen.dart` (tab switch), `lib/services/sound.dart` (new `Sfx` values), `tool/make_sounds.py` (new sounds), `assets/audio/*.wav` (generated).

---

### Task 1: Story data, grading and progress

**Files:**
- Create: `lib/cooking/engine/cook_data.dart`, `lib/cooking/engine/grading.dart`, `lib/cooking/engine/cook_progress.dart`
- Test: `test/cooking/grading_test.dart`, `test/cooking/progress_test.dart`

**Interfaces:**
- Produces:
  - `enum MoveKind { slice, pound, stir, pour, scoop, knead, rollBalls, spread, fryFlip, floatScoop, fold, tie, plate }`
  - `enum Speaker { nenek, atuk, mama, cousin, narrator }`
  - `class Line { const Line(this.speaker, this.text); final Speaker speaker; final String text; }`
  - `class MoveSpec { const MoveSpec({required this.kind, required this.instruction, required this.food, this.count = 1, this.target = 0.8, this.heat = false, this.seconds = 20, this.items = const [], this.failLine = 'Aiyo, never mind, cu. Again!'}); final MoveKind kind; final String instruction; final FoodId food; final int count; final double target; final bool heat; final double seconds; final List<FoodId> items; final String failLine; bool get canFail; }`. `canFail` is true for `pound, stir (when heat), pour, spread, fryFlip, floatScoop`. `count` means, per move: slices for slice, balls for rollBalls, pieces for floatScoop, folds for knead, sides for fryFlip, and items for plate (it otherwise defaults to 1).
  - `enum FoodId` holding every ingredient and dish named in the spec's chapter list (e.g. `milo, hotWater, condensedMilk, ice, glass, pandanDough, gulaMelaka, coconut, ondeOnde, rotiDough, dhal, roti, rice, pandanLeaf, santan, shallot, chilli, sambal, ikanBilis, cucumber, egg, bananaLeaf, nasiLemak, lemongrass, ginger, rempah, rendang, miloAis`).
  - `sealed class Beat`, with subclasses `TalkBeat(List<Line> lines)`, `MemoryBeat(String title, List<Line> lines, String sceneId)`, `CookBeat(String id, MoveSpec spec)`, `PlateUpBeat(FoodId dish, String note)`.
  - `class CookChapter { const CookChapter({required this.id, required this.title, required this.dish, required this.beats}); final String id, title; final FoodId dish; final List<Beat> beats; List<CookBeat> get steps; }`
  - `typedef MemoryPainter = void Function(Canvas canvas, Size size, String sceneId);`
  - `class CookStory { const CookStory({required this.id, required this.title, required this.chapters, required this.closingNote, required this.paintMemory}); final String id, title, closingNote; final List<CookChapter> chapters; final MemoryPainter paintMemory; }`. The UI draws memories through `story.paintMemory`, so it never imports story code.
  - `sealed class MoveOutcome` with subclasses `Graded(int grade)` (asserting 1–3) and `Failed()`.
  - `int dishStars(List<int> grades)` → mean rounded half up, clamped to 1–3. An empty list gives 1.
  - `class AttemptTracker { int failures; int tries; double seconds; bool get guided; void fail(); void tryAgain(); void tick(double dt); }`. `guided` is true when `failures >= 2`, or for non-failing moves when `tries >= 3 || seconds >= 45`. The tracker takes `canFail` in its constructor.
  - `class ChapterProgress { int resume = 0; Map<String, int> grades = {}; int? bestStars; bool get finished; }` (`finished` is `bestStars != null`).
  - `class CookProgress { final Map<String, ChapterProgress> chapters; ChapterProgress of(String chapterId); Map<String, dynamic> toJson(); static CookProgress fromJson(Object? json); }` with `'v': 1`. `fromJson` returns fresh progress for null, a wrong type, or `v != 1`.
  - `class CookProgressStore { static Future<CookProgress> load(String storyId); static Future<void> save(String storyId, CookProgress p); }` under the key `'cook_progress_$storyId'`. Copy the try/catch style of `lib/stories/engine/case_progress.dart`.

- [ ] **Step 1: Write the failing tests**
  - `grading_test.dart`:
    - `dishStars rounds half up`: `dishStars([3,2]) == 3`, `[2,2,1] == 2`, `[1,2] == 2`, `[1,1,2] == 1`, `[] == 1`.
    - `two failures turn the next try guided`: a tracker with `canFail: true`, after `fail()` ×1 has `guided == false`, and after ×2 has `guided == true`.
    - `non-failing moves turn guided after 3 tries or 45 s`: `canFail: false`, `tryAgain()` ×3 → guided. Separately, `tick(45)` → guided.
    - `Graded asserts its range`: `expect(() => Graded(0), throwsA(isA<AssertionError>()))`.
  - `progress_test.dart`:
    - `round trip`: set grades and a resume point on two chapters, then `fromJson(jsonDecode(jsonEncode(p.toJson())))` gives equal fields.
    - `bad saved data loads as fresh progress`: `fromJson(null)`, `fromJson('x')`, `fromJson({'v': 99})` and `fromJson({'v': 1, 'chapters': 5})` each give empty `chapters` with no throw.
    - `store saves and loads`: using `SharedPreferences.setMockInitialValues({})`, save then load gives the same `toJson()`.
- [ ] **Step 2: Run** `flutter test test/cooking/grading_test.dart test/cooking/progress_test.dart`. Expected: FAIL (files missing).
- [ ] **Step 3: Implement** the three files to the interfaces above.
- [ ] **Step 4: Run** the same command. Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/cooking/engine test/cooking && git commit -m "Add cooking story data, grading and progress"`

### Task 2: Chapter runner

**Files:**
- Create: `lib/cooking/engine/cook_runner.dart`
- Test: `test/cooking/runner_test.dart`

**Interfaces:**
- Consumes: everything from Task 1.
- Produces: `class CookRunner extends ChangeNotifier`:
  - `CookRunner(CookStory story, CookProgress progress, {Future<void> Function(CookProgress)? save})`. `save` defaults to `CookProgressStore.save(story.id, …)`.
  - `bool unlocked(int chapterIndex)`: chapter 0 is always unlocked; chapter n is unlocked when chapter n−1 is `finished`.
  - `void open(int chapterIndex)`: if the chapter is finished (a replay), resets **only that chapter's** `resume` to 0 and its `grades` to empty, while keeping `bestStars`.
  - `Beat get beat`, `int get beatIndex`, `CookChapter get chapter`.
  - `AttemptTracker get attempt`: a fresh one each time a `CookBeat` becomes current, built with `spec.canFail`.
  - `void next()`: advances past a `TalkBeat`, `MemoryBeat` or `PlateUpBeat`. At the end of the beats it sets `bestStars = max(old, dishStars(grades))` and saves.
  - `void report(MoveOutcome o)`: applies to the current `CookBeat`. `Graded` stores `grades[beat.id] = grade`, advances `resume` past this beat and saves. `Failed` calls `attempt.fail()` and does **not** advance.
  - `int get stars`: `dishStars` of the current chapter's grades.
- `resume` is the index of a beat in `chapter.beats`. Saving happens only on `report(Graded)` and at chapter end. Opening an unfinished chapter starts at its `resume`, and resume always points at a beat (never mid-move).

- [ ] **Step 1: Write the failing tests** using a two-chapter fixture story built in the test file (chapter A: Talk, Cook `a1` (canFail), Cook `a2`, PlateUp; chapter B: Cook `b1`, PlateUp), with an in-memory `save` callback that counts calls.
  - `walks talk, cook, plate and finishes`: open(0); next(); report(Graded(3)); report(Graded(2)); next() → `progress.of('A').bestStars == 3`, `unlocked(1) == true`.
  - `failure does not advance and turns guided after two`: report(Failed()) ×2 → still on `a1`, `attempt.guided == true`, and the save count is unchanged.
  - `resumes at the start of an unfinished step`: after grading `a1`, build a **new** runner from `CookProgress.fromJson(old.toJson())`, then open(0) → `beat` is the `a2` CookBeat, `grades['a1'] == 3`, `attempt.failures == 0`.
  - `replay keeps other chapters and best stars`: finish A with 3 stars, half-play B (resume > 0), open(0), finish A with grade 1s → A `bestStars == 3`, and B's `resume` and grades are unchanged.
  - `locked chapters`: on fresh progress, `unlocked(1) == false`.
- [ ] **Step 2: Run** `flutter test test/cooking/runner_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** `cook_runner.dart`.
- [ ] **Step 4: Run** it again. Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add cooking chapter runner"`

### Task 3: Move framework and host screen

**Files:**
- Create: `lib/cooking/moves/cook_move.dart`, `lib/cooking/ui/cook_theme.dart`, `lib/cooking/art/cook_paint.dart`, `lib/cooking/ui/cook_step_screen.dart`
- Test: `test/cooking/moves_framework_test.dart`

**Interfaces:**
- Consumes: `MoveSpec`, `MoveOutcome`, `CookRunner`.
- Produces:
  - `abstract class CookMove extends FlameGame with DragCallbacks, TapCallbacks`:
    - `CookMove(this.spec, {this.guided = false})`; `final ValueNotifier<MoveOutcome?> outcome`.
    - Sets up the 420×760 camera in `onLoad`.
    - `void finish(MoveOutcome o)`: sets `outcome` once. When `guided`, a `Failed` becomes `Graded(1)`.
    - `void tried()`: subclasses call this on an unsuccessful try of a non-failing move. It's exposed as `ValueNotifier<int> tries`.
    - `void buzz({bool heavy = false})`: a light haptic tap (`HapticFeedback.lightImpact`, errors swallowed, the same as `MiniGame.buzz`). Moves call it on each chop, pound, fold and flip.
    - **Single-pointer guard:** tracks the first active pointer id, ignores drag and tap events from any other pointer, and treats a drag that leaves the world rect as `onStrokeEnd()`. Subclasses override `onStroke(Vector2 local)`, `onStrokeStart(Vector2)` and `onStrokeEnd()`, not the raw drag callbacks.
  - `CookMove buildMove(MoveSpec spec, {bool guided = false})`: a switch over `MoveKind`. In this task every kind except `scoop` maps to a temporary `_PlaceholderMove` that finishes `Graded(3)` on tap. Tasks 4–8 replace each placeholder, and Task 8 deletes `_PlaceholderMove`.
  - `class CookStepScreen extends StatefulWidget { const CookStepScreen({super.key, required this.runner, this.buildGame = buildMove}); }`. It shows Nenek's instruction (`spec.instruction`) at the top, a looping gesture-hint animation for the first 2 s, the `GameWidget`, and an exit button `Key('cook_exit')`. On `Graded` it calls `runner.report` and pops after 800 ms. On `Failed` it plays `Sfx.aww`, shows `spec.failLine` in a speech bubble, then rebuilds the game with `guided: runner.attempt.guided`. It ticks `runner.attempt` once per second, and when `!spec.canFail` and `attempt.guided` turns true, it rebuilds guided.
  - `CookColors` in `cook_theme.dart`: cream `0xFFFFF4E2`, wood `0xFFC98B55`, darkWood `0xFF8A5A33`, leaf `0xFF4E9A4B`, chilli `0xFFD93B30`, ink `0xFF4A3426`, sepia `0xFFE9D3AE`.
- The `Scoop` move is built here as the reference implementation, following the pattern in Task 4 (spoon drag from tin to glass, a fill marker). Grade: |fill − target| ≤ 0.08 → 3, ≤ 0.18 → 2, else 1. It never fails.

- [ ] **Step 1: Write the failing tests**
  - `guided failure becomes grade 1`: `buildMove(spec(kind: pour), guided: true)..finish(Failed())` → `outcome.value` is `Graded(1)`.
  - `outcome is set once`: finish(Graded(3)) then finish(Graded(1)) → still 3.
  - `second pointer is ignored and drag-off ends the stroke`: with a test subclass recording strokes, drag with pointer 1 and pointer 2 at the same time → only pointer 1's points are recorded. A drag to (0, 500) (off-world) → `onStrokeEnd` is called once and later points are ignored until a new start.
  - `scoop grades by fill`: `ScoopLogic(target: 0.6)`, add 0.62 → `grade == 3`. Add up to 0.75 → `grade == 2`. Add up to 0.95 → `grade == 1`.
  - Widget test `failure shows Nenek's line and retries guided`: pump `CookStepScreen` with a `buildGame` that returns a move which finishes `Failed()` → after a pump, `find.text(spec.failLine)` is found. After two failures, the third game is built with `guided == true`.
- [ ] **Step 2: Run** `flutter test test/cooking/moves_framework_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** the files above.
- [ ] **Step 4: Run** it again. Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add cooking move framework and step screen"`

### Tasks 4–8: The moves

Every move file has a **pure `<Move>Logic` class** (no Flame imports) holding the state and grading, and a `<Move>Game extends CookMove` that draws and feeds input into the logic, then calls `finish`. Each guided mode draws the guide named in the spec: a dotted path, a target zone, or a slowed timing marker. Tests are unit tests of the logic, plus one `testWithGame` per move that drives the logic's public methods to a `Graded` and (if `canFail`) to a `Failed`, and checks guided never fails. Thresholds below are **starting values**; tune by playing, and keep the tests aligned.

Each task follows the same 5 steps: write the failing tests listed → run `flutter test test/cooking/moves_<group>_test.dart` (FAIL) → implement → run (PASS) → commit `"Add cooking moves: <names>"`. Each task also swaps its moves into `buildMove`.

### Task 4: Pour and Plate (`moves_pour_plate_test.dart`)

- `PourLogic({required double target, double rate = 0.35})`: `void tilt(double amount01, double dt)` raises `level` by `rate * amount01 * dt`; `void release()` ends the pour. On release, |level − target| ≤ 0.05 → 3, ≤ 0.12 → 2, otherwise 1. `level > 1.0` → failed immediately (overflow).
  - Tests: `stopping on the line scores 3` (target 0.7, pour to 0.72, release → 3); `overflow fails` (pour past 1.0 → failed); `guided game never fails`.
- `PlateLogic({required List<Offset> targets, double snap = 40})`: `bool drop(int item, Offset at)` snaps if within `snap` of `targets[item]`. It's done when all items are placed. The grade is based on the mean distance: ≤ 10 → 3, ≤ 22 → 2, else 1. A wrong drop springs back and counts as a try (`tried()`).
  - Tests: `exact placement scores 3`; `far drop springs back and counts a try`.

### Task 5: Stir and Knead (`moves_stir_knead_test.dart`)

- `StirLogic({required double seconds, required bool heat})`: `void stroke(Offset from, Offset to)` adds the angle swept around the pot centre to `progress` (one full turn = 1/8 of the progress needed). `void tick(double dt)`: with `heat`, `heatLevel` rises at 0.25/s and drops by 0.6 per full turn; the time spent at `heatLevel ≥ 1` adds to `burnt`, and `burnt > 3 s` → failed. Done when `progress ≥ 1`. Grade: total seconds in the red ≤ 0.5 → 3, ≤ 2 → 2, else 1 (with no heat it's always 3).
  - Tests: `steady circles finish`; `no stirring with heat burns and fails`; `no-heat stir never fails`.
- `KneadLogic({int folds = 6})`: `void stroke(Offset from, Offset to)` counts a fold when the stroke is ≥ 120 world units and reverses direction from the last one. `smoothness = folds / needed`. Grade: average stroke time 0.25–0.9 s → 3, otherwise 2. It never fails.
  - Tests: `six reversing strokes finish`; `short strokes don't count`.

### Task 6: Roll balls and Float & scoop (`moves_roll_float_test.dart`)

- `RollBallsLogic({required int count})`: `void pinch(double size)` adds a ball with that size (0–1); `void roll(double turns)` adds roundness to the current ball, up to 1. Grade uses the standard deviation of sizes (≤ 0.06 → 3, ≤ 0.12 → 2, else 1), minus one step if any ball's roundness is < 0.7, with a minimum of 1.
  - Tests: `even round balls score 3`; `uneven sizes score lower`.
- `FloatScoopLogic({required int count, required Random rng})`: each piece floats after a random 2–5 s, and `tick(dt)` advances them. `bool scoop(int i)` succeeds only when piece i is floating. A piece left floating > 4 s bursts → failed. Grade uses the mean delay after floating: ≤ 1 s → 3, ≤ 2 s → 2, else 1.
  - Tests: `quick scoops score 3`; `a forgotten piece bursts`; `scooping a sinking piece does nothing`.

### Task 7: Spread thin, Fold and Fry & flip (`moves_spread_fold_fry_test.dart`)

- `SpreadLogic({int cells = 6})`: the dough is a 6×6 grid of thickness values, starting at 1. `void stretch(Offset at, Offset dir, double speed)` thins the cells near `at`. A cell thinned below 0.15, or a stroke faster than 1600 units/s, makes a hole → failed. Done when the mean thickness ≤ 0.35. Grade from the thickness spread: ≤ 0.08 → 3, ≤ 0.15 → 2, else 1.
  - Tests: `gentle even stretching finishes`; `one fast yank tears`.
- `FoldLogic({required List<int> order})`: `bool foldCorner(int corner)` accepts only `order[step]`; a wrong corner springs back and counts `tried()`. Grade: no wrong tries → 3, 1–2 → 2, else 1.
  - Tests: `right order scores 3`; `wrong corner springs back`.
- `FryFlipLogic({double cookTime = 6, int sides = 2})`: `tick(dt)` raises `doneness` of the current side from 0 to 1 over `cookTime`. `void flip()` locks in that side. Golden is 0.55–0.8 → 3, 0.4–0.9 → 2, under that → 1; a side reaching 1.15 → failed (burnt). Guided slows `cookTime` ×1.6 and shows the golden window.
  - Tests: `flipping in the golden window scores 3`; `waiting too long burns`; `guided can't burn`.

### Task 8: Slice, Pound and Tie (`moves_slice_pound_tie_test.dart`)

- `SliceLogic({required int cuts, required Rect food})`: `void cut(Offset a, Offset b)` records a slice when the swipe crosses the whole food vertically. Done after `cuts` slices. Grade uses the spacing between cuts (standard deviation / mean width ≤ 0.12 → 3, ≤ 0.25 → 2, else 1) and the slant (any cut over 15° costs one step). It never fails. Guided draws dotted lines.
  - Tests: `even straight slices score 3`; `a short swipe isn't a cut`; `slanted cuts lose a star`.
- `PoundLogic({int beats = 16})`: `void hit(double t)` (timestamp in seconds) adds fineness of 1/beats. Gaps between hits under 0.18 s cause a **splash**, and 3 splashes → failed. Grade: regular rhythm (gap standard deviation ≤ 0.08 s) → 3, ≤ 0.16 → 2, else 1.
  - Tests: `steady pounding finishes with 3`; `frantic tapping splashes and fails`.
- `TieLogic({required List<Offset> path, double tolerance = 26})`: `void trace(Offset p)` advances along the path when within tolerance. Grade: the share of time spent off the path ≤ 0.1 → 3, ≤ 0.3 → 2, else 1. It never fails.
  - Tests: `tracing the path scores 3`; `wandering off lowers the grade`.
- Delete `_PlaceholderMove`. Add a test `every MoveKind builds a real move`: `buildMove` for each `MoveKind.values` returns a non-placeholder type.

### Task 9: Warm UI pieces and the chapter screen

**Files:**
- Create: `lib/cooking/art/portraits.dart`, `lib/cooking/art/foods.dart`, `lib/cooking/ui/cook_dialogue.dart`, `lib/cooking/ui/memory_card.dart`, `lib/cooking/ui/plate_up.dart`, `lib/cooking/ui/chapter_screen.dart`
- Test: `test/cooking/ui_test.dart`

**Interfaces:**
- Consumes: `CookRunner`, `CookStepScreen`, `Beat` types.
- Produces:
  - `void drawCookPortrait(Canvas c, Rect r, Speaker s)`. Nenek has a grey bun and a batik kebaya, Atuk a white songkok, Mama a tudung, and a cousin short hair. All have friendly faces on a cream background.
  - `void drawFood(Canvas c, FoodId f, Rect r, {double cooked = 0})`, with every `FoodId` drawn.
  - `CookDialogueBox({required List<Line> lines, required int index, required VoidCallback onNext})`, keyed `Key('cook_dialogue')`.
  - `MemoryCard({required MemoryBeat beat, required MemoryPainter paint, required VoidCallback onDone})`: a sepia card. `ChapterScreen` passes `runner.story.paintMemory`.
  - `PlateUpView({required FoodId dish, required int stars, required String note, required VoidCallback onDone})`.
  - `ChapterScreen({required CookRunner runner, required int chapterIndex})`: calls `runner.open`, then renders the current beat. A `CookBeat` pushes `CookStepScreen`. When the chapter ends, it pops back to the book.
- [ ] **Step 1: Write the failing tests** (use `loadRealFonts` and `setPhone` from `test/stories/real_fonts.dart`, imported but not modified, plus the Task 2 fixture story, moved into `test/cooking/fixture.dart`):
  - `dialogue, cook, plate-up run in order` (the cook step finishes via an injected `buildGame` that grades 3).
  - `leaving mid-step saves nothing for that step`: open the chapter, reach the cook step, tap `Key('cook_exit')` → the save count is unchanged and `progress.of('A').resume` still points at that CookBeat.
  - For each of `phoneSizes`: `dialogue and plate-up fit without overflow` (no `FlutterError` overflow, and the dialogue rect sits within the screen).
- [ ] **Step 2: Run** `flutter test test/cooking/ui_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** the files.
- [ ] **Step 4: Run** it again. Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add cooking chapter screen and warm UI"`

### Task 10: Recipe book and the three-way home switch

**Files:**
- Create: `lib/cooking/ui/recipe_book.dart`, `lib/cooking/cooking_registry.dart` (`final List<CookStory Function()> allCookStories = [buildNenekStory];`, with a one-chapter stub returned by `buildNenekStory` until Task 11)
- Modify: `lib/ui/home_screen.dart:1736-1790` (the `_stories` bool → `enum HomeTab { games, mystery, cooking }`) and its uses at around line 1849, 1857 and 1914
- Test: `test/cooking/home_tab_test.dart`

**Interfaces:**
- `RecipeBook({super.key, CookStory Function()? story})`: loads `CookProgressStore`, then shows a page per chapter (finished: dish drawing, stars and note; next: `Key('cook_start')` labelled **Start**, or **Continue** when `resume > 0`; later: a locked "?" page), then a closing page (with `story.closingNote`, shown only once all are finished) and the total stars `"★ n / 15"` on the cover.
- Home: the segments are **Games | Mystery | Cooking** with icons `sports_esports`, `search` and `restaurant`. The tab is saved under the string key `'home_tab'` (`games|mystery|cooking`). **Migration:** if `'home_tab'` is absent, read the old bool `'home_tab_stories'` (true → mystery). The Cooking selected colour is `0xFFE8833A`, the header title is `'Cooking Stories'`, and the subtitle is `'Cosy recipes from Nenek’s kitchen'`.
- [ ] **Step 1: Write the failing tests**
  - `old mystery tab setting still opens Mystery`: mock prefs `{'home_tab_stories': true}`, pump `HomeScreen` → `StoriesHome` is found.
  - `cooking tab is remembered`: tap 'Cooking', re-pump → `RecipeBook` is found and prefs `'home_tab' == 'cooking'`.
  - `book shows Start, then Continue, and locks later chapters`: on fresh progress, `cook_start` reads Start and chapter 2's page shows the lock. With `resume = 2` on chapter 1, it reads Continue.
  - `total stars on the cover`: progress with bestStars 3 and 2 → `'★ 5 / 15'`.
- [ ] **Step 2: Run** `flutter test test/cooking/home_tab_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it, then `flutter test` (the full suite, since the home screen changed). Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add recipe book and Cooking tab"`

### Task 11: The story, Nenek's Recipe Book

**Files:**
- Create: `lib/cooking/nenek/nenek_story.dart`, `ch1_milo.dart`, `ch2_onde.dart`, `ch3_roti.dart`, `ch4_nasi_lemak.dart`, `ch5_rendang.dart`, `memory_art.dart`
- Test: `test/cooking/story_test.dart`

**Interfaces:**
- `CookStory buildNenekStory()`, with `paintMemory` from `memory_art.dart`, id `'nenek'`, title `"Nenek's Recipe Book"` and 5 chapters in the spec's order. Each chapter's cook steps follow the spec's chapter list **exactly**, one `CookBeat` per move: a line naming two moves (for example "wash … and pour out") becomes two beats. Each chapter has an opening `TalkBeat`, one `MemoryBeat` (the spec's memory), a short Atuk line in chapters 1, 3 and 5, and a closing `PlateUpBeat` with Nenek's note. Chapter 5 adds a `TalkBeat` for the family's arrival before the feast `plate` step, and the ending dialogue. `closingNote` is Nenek's letter to "cu".
- Choices left open in the spec, now settled: the coconut roll is `plate` (dragging balls into the coconut); ikan bilis is `fryFlip` with `count: 1` (one side, stir-and-watch); the scrunch is `knead` with `count: 3`; spread-thin is one finger.
- [ ] **Step 1: Write the failing tests**
  - `five chapters in order`: the titles contain Milo Ais, Onde-Onde, Roti Canai, Nasi Lemak and Rendang.
  - `chapter moves match the spec`: `steps.map((s) => s.spec.kind)` per chapter equals, for ch1: `[scoop, pour, stir, pour, plate]`; ch2: `[knead, rollBalls, plate, floatScoop, plate]`; ch3: `[knead, spread, fold, fryFlip, knead, pour]`; ch4: `[stir, pour, tie, pour, stir, slice, pound, fryFlip, slice, slice, plate, fold]`; ch5: `[slice, pound, stir, plate]`.
  - `tutorial has no failing step except pouring`: in ch1, every step with `canFail` is a `pour`.
  - `every chapter can be played to the end`: for each chapter, a runner reports `Graded(2)` for each step and `next()` otherwise → the chapter finishes with `bestStars == 2`, and the next chapter unlocks.
  - `every cook step builds`: `buildMove(step.spec)` doesn't throw for every step in the story.
  - `every memory scene paints`: `paintMemory` on a `PictureRecorder` canvas doesn't throw for each `sceneId`.
  - `text stays cosy`: no line contains 'blood', 'dead', 'die' or 'kill' (a case-insensitive whole-word check).
- [ ] **Step 2: Run** `flutter test test/cooking/story_test.dart`. Expected: FAIL.
- [ ] **Step 3: Write the story data and script.** Use the spec's tone and beats. Each chapter has 6–12 dialogue lines plus its memory (4–6 lines).
- [ ] **Step 4: Run** it, then `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add Nenek's Recipe Book story"`

### Task 12: Kitchen sounds

**Files:**
- Modify: `tool/make_sounds.py` (add a `kitchen_sounds()` function, merged via `sounds.update(...)` like `scary_sounds()`), `lib/services/sound.dart` (a `// Cooking Stories.` group in `Sfx`)
- Generate: `assets/audio/chop.wav, sizzle.wav, bubble.wav, pestle.wav, aww.wav, kampung.wav`
- Test: the existing `test/stories/sound_test.dart` (check that it covers every `Sfx` value having a file; if it lists names, add the new ones there)

**Interfaces:**
- `Sfx.chop, Sfx.sizzle, Sfx.bubble, Sfx.pestle, Sfx.aww, Sfx.kampung`. `kampung` is a loop of birds and a distant chicken, played via `Sound.loop` on `ChapterScreen` and stopped with `Sound.stopLoops` on dispose. `aww` is a soft falling two-note sigh.
- Wire them up: slice → `chop`; fryFlip and ikan bilis → `sizzle` (repeating while cooking); stir with heat and floatScoop → `bubble`; pound → `pestle`; any `Failed` → `aww` (from Task 3's step screen); a finished step → the existing `ding`; plate-up → the existing `star`.
- [ ] **Step 1:** Add the sounds to `make_sounds.py`, then run `python3 tool/make_sounds.py`. Expected: the 6 new wav files exist and no existing wav file changes (check with `git status assets/audio`).
- [ ] **Step 2:** Add the `Sfx` values and wire them up. Run `flutter test test/stories/sound_test.dart`. Expected: PASS.
- [ ] **Step 3:** Run `flutter analyze` and `flutter test`. Expected: no new issues, all PASS.
- [ ] **Step 4: Commit** `git commit -m "Add kitchen sounds for Cooking Stories"`

### Task 13: Play-through check on a device

- [ ] Run the app (`flutter run`) on a phone-sized simulator. Play chapter 1 to the end, then fail a fry step in chapter 3 twice to see the guided try. Fix any thresholds that feel wrong, keeping the tests in step.
- [ ] Commit any tuning: `git commit -m "Tune cooking move thresholds"`
