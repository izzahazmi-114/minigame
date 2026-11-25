# Story UI Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Mystery Stories screens readable on every phone (no overlapping or cut-off text), make objects visible in dark rooms, and redraw every Case 1 and Case 2 room as shaded, textured, lit art. Everything is still drawn in code.

**Architecture:**
- Door labels move from the Flame canvas to Flutter chips laid out by a pure, tested function.
- The darkness and beam in `paintRoomScene` are retuned, and a "glow" layer is added that draws after the darkness.
- A new `paint_kit.dart` gives cached textures and shading helpers that both cases' art files are rewritten with.
- `drawTextIn` learns to shrink text to fit its box.
- Layout and text-fit tests run with real Roboto fonts.

**Tech Stack:** Flutter, Flame, flame_test, flutter_test, `dart:ui` canvas.

**Spec:** `docs/superpowers/specs/2026-11-24-story-ui-polish-design.md`

## Global Constraints

- **No image files** in the app. All art is drawn in code. Font files are allowed **only** under `test/fonts/`.
- **Don't change** hotspot `Rect`s, exit `Rect`s, story steps, puzzle logic or `CaseProgress` fields. Case 1 and Case 2 saves must still load.
- **Room world:** 420×760, centred at the origin. Puzzles are 420×600.
- **The three test screen sizes:** 360×640, 390×844 and 820×1180 logical px, with padding top 47 / bottom 34.
- **Darkness:** the default goes 0.9 → **0.82**. Case 1's `fuse_room`, `garden` and `guest_wing` go 0.97 → **0.9**. The darkness colour is **`#05070D`**. The flicker threshold goes `> 0.8` → **`> 0.88`**.
- **The beam:** radius 110 → **130**, with the outer soft edge at **1.5×** the radius.
- **Glints:**
  - they show when the beam centre is within **1.3×** the radius (`glintReach`), except in the sound search, which uses **1.0** and darkness **0.9**;
  - glint size is 8–10 px;
  - the inspected dot is 5 px with a dark outline.
- **Backdrop rooms** (non-interactive) draw with darkness lowered by **0.1**, and show **no** exit labels or chips.
- **Text shrink floor:** **11 px**, in 1 px steps, then ellipsis.
- **The top-bar objective:** max **2 lines**. The room name is 1 line. Both use ellipsis.
- **The inspect card:** max height **40%** of the screen. **The dialogue panel:** max height **45%**. The portrait is **48 px** on screens narrower than 380 px.
- **Chips:** at least 44 px tall, background `#CC120A0C`, a 1 px accent border (Case 1 ember `#E05A47`, Case 2 `#5C8DD6`), 14 px bold bone text, an 8 px safe-area margin.
- **Commits:** this repo's owner commits on request. Before each commit step, the executor asks once, at the start, whether to commit per task or leave the work uncommitted.

## Review Focus

1. **Chip layout with many exits on a small screen.** Foyer, 4 exits, at 360×640 with the inspect card showing. Every chip must stay visible, not overlap, and stay out of the bands. → *Task 3, test `foyer at 360x640 keeps all chips visible and apart`.*
2. **Chips after a screen resize or rotation.** The chips must follow the room. → *Task 3, test `chips move with the room when the screen size changes`.*
3. **A locked exit tapped through its chip** must give the same "not now" message as a world tap, not enter the room. → *Task 3, test `tapping a locked chip shows not now`.*
4. **A long case-intro or chapter title on 360 px** must not overflow. → *Task 4 layout sweep covers chapter cards. The test `long chapter title fits at 360` uses a 40-character title.*
5. **The dark-room glint at exactly the reach edge** must be deterministic: visible at ≤ 1.3r, hidden beyond. → *Task 5, test `glint reach boundary`.*

---

### Task 1: Real fonts in tests and a phone screenshot test

**Files:**
- Create: `test/fonts/Roboto-Regular.ttf`, `Roboto-Bold.ttf`, `Roboto-Black.ttf`, `Roboto-Italic.ttf`, `MaterialIcons-Regular.otf` (copied from `$FLUTTER_ROOT/bin/cache/artifacts/material_fonts/`), plus `test/fonts/LICENSE-Roboto.txt` (Apache 2.0 text)
- Create: `test/stories/real_fonts.dart`
- Create: `test/stories/screenshots_test.dart` (this replaces `test/stories/zz_shots_test.dart`, which is deleted)

**Interfaces:**
- Produces:
  - `Future<void> loadRealFonts()`. It loads the Roboto files as the families `Roboto` **and** `FlutterTest`, and the icons as `MaterialIcons`. It's safe to call more than once (it guards with a static flag).
  - `Future<void> setPhone(WidgetTester t, Size size)`. It sets `physicalSize`, `devicePixelRatio` 2 and the padding (top 47, bottom 34), and registers `addTearDown(t.view.reset)`.
  - `const phoneSizes = [Size(360, 640), Size(390, 844), Size(820, 1180)]`.

- [ ] **Step 1:** Copy the font files into `test/fonts/`, and write `real_fonts.dart` with the three items above. Read the files relative to the package root with `File('test/fonts/...')`.
- [ ] **Step 2:** Write `screenshots_test.dart`. Port `zz_shots_test.dart`, but use `loadRealFonts` and `setPhone`. It writes PNGs only when `SHOTS_DIR` is set, and otherwise just pumps each screen and expects no exceptions (`tester.takeException()` is null). Delete `zz_shots_test.dart`.
- [ ] **Step 3:** Run `SHOTS_DIR=/tmp/before flutter test test/stories/screenshots_test.dart`. Expected: PASS, and the PNGs show **readable letters** (not blocks) in both the top bar and the canvas door labels. Keep these as the "before" set.
- [ ] **Step 4:** Commit with the message `test: real fonts and phone screenshots for story screens`.

---

### Task 2: Top bar backing, objective clamp, notebook objective

**Files:**
- Modify: `lib/stories/ui/case_screen.dart` (`_topBar`, `build`)
- Modify: `lib/stories/ui/notebook_sheet.dart`
- Test: `test/stories/story_layout_test.dart` (create)

**Interfaces:**
- Consumes: `loadRealFonts` and `setPhone` (Task 1).
- Produces:
  - Keys `Key('top_bar')`, `Key('top_title')`, `Key('top_objective')`, `Key('notebook_objective')`.
  - `NotebookSheet.show(context, runner)`, unchanged in signature.

- [ ] **Step 1: Write the failing tests** in `story_layout_test.dart`:
  - `objective never runs under the icons`: for the Penthouse Ch 2 explore step at each of `phoneSizes`, check that `getRect(Key('top_objective'))` doesn't overlap the rect of `Key('notebook')` or `Key('phone_button')`, and that the objective `Text` has `maxLines == 2`.
  - `top bar has a dark backing`: find a `DecoratedBox` or `Container` under `Key('top_bar')` whose gradient's first colour has alpha ≥ 0xE0.
  - `notebook shows the current objective`: open the notebook on the Case 1 Ch 1 explore step, and expect `Key('notebook_objective')` with the text `'Get the power back on'`.
- [ ] **Step 2:** Run `flutter test test/stories/story_layout_test.dart`. Expected: FAIL (missing keys).
- [ ] **Step 3: Implement.**
  - **The top bar:**
    - It sits in a container whose gradient goes from `#E6000000` to transparent, top to bottom. The container extends behind the status bar (it's placed outside the `SafeArea` and padded by `MediaQuery.padding.top`).
    - The title is `maxLines: 1` with ellipsis. The objective is `maxLines: 2` with ellipsis. Both sit inside the `Expanded`.
    - Tapping the title column calls `NotebookSheet.show`.
  - **The bottom scrim:** behind the bottom cards area, add a gradient from transparent to `#B3000000`, about 220 px tall, with `IgnorePointer`.
  - **The notebook:** add a "Current objective" header row above the `TabBar` when `runner.step is ExploreStep` with a non-null `objective`.
- [ ] **Step 4:** Run the test. Expected: PASS. Then run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 5:** Commit with the message `fix(stories): readable top bar and objective`.

---

### Task 3: Door labels become chips

**Files:**
- Create: `lib/stories/ui/exit_chips.dart`
- Modify: `lib/stories/scene/room_game.dart` (`_RoomView.render` passes `showExits: false`; `paintRoomScene` keeps the parameter)
- Modify: `lib/stories/ui/case_screen.dart` (the chip overlay in `build`)
- Modify: `lib/stories/engine/case_data.dart` (`StoryCase` gains `final Color accent`, default `Color(0xFFE05A47)`)
- Modify: `lib/stories/cases/penthouse/penthouse_case.dart` (`accent: Color(0xFF5C8DD6)`)
- Test: `test/stories/exit_chips_test.dart` (create), plus additions to `story_layout_test.dart`

**Interfaces:**
- Produces, in `exit_chips.dart`:
  - `Offset roomToScreen(Offset world, Size screen)`. This is the same fit as the Flame camera with `visibleGameSize = 420×760`:
    - `scale = min(w/420, h/760)`;
    - `screen = Offset(w/2, h/2) + world * scale`.
  - `List<Rect> layoutChips(List<Rect> wanted, Size screen, {required EdgeInsets safe, required double topBand, required double bottomBand})`. It returns one non-overlapping rect per input, in the same order.
  - `class ExitChips extends StatelessWidget`, with:
    - `ExitChips({required Room room, required Set<String> openRooms, required Color accent, required void Function(RoomExit) onTap, required double topBand, required double bottomBand})`;
    - each chip keyed `Key('exit_${exit.toRoom}')`.
- Constants: `const double kTopBand = 110` (status bar + bar) and `const double kBottomBand = 0.40` (as a fraction of the screen height, matching the inspect card's max).

- [ ] **Step 1: Write the failing unit tests** in `exit_chips_test.dart`:
  - `roomToScreen matches the camera`: pump a `GameWidget` with a `RoomGame` at 390×844. For world point `(-60, 285)`, compare `roomToScreen` with `game.camera.localToGlobal(Vector2(-60, 285))`, within 0.5 px.
  - `layoutChips keeps chips apart and inside`: give 4 rects that overlap at the same y. The result has no pairwise overlaps, all inside the safe area with the 8 px margin, and none intersecting `[0, topBand]` or `[h - bottomBand*h, h]`.
  - `layoutChips moves sideways before up`: 2 rects at the same spot. The second result has the same `top` as the first, and a different `left`.
- [ ] **Step 2:** Run `flutter test test/stories/exit_chips_test.dart`. Expected: FAIL (file missing).
- [ ] **Step 3: Implement `layoutChips`.**
  1. Clamp each rect into the safe area, minus the margin.
  2. Move any rect inside a band to the nearest band edge.
  3. Sort the indices by `top`. For each rect, while it overlaps any already-placed rect, try shifting it left or right by the overlap amount plus 8 px (pick the side with room). If neither side fits, shift it up by its height plus 8 px.
  4. Return the rects in the input order.
- [ ] **Step 4: Implement `ExitChips` and wire it in.**
  - `ExitChips` uses a `LayoutBuilder`. Each chip is a pill, sized from its label: a `TextPainter` measure plus 32 px padding, and 44 px tall.
  - A locked chip (`!openRooms.contains(toRoom)`) is drawn at 50% opacity with `Icons.lock`.
  - In `CaseScreen.build`, show `ExitChips` only when `explore != null`, layered above the `GameWidget` and below the top bar. `onTap: handleExit`.
- [ ] **Step 5: Add the Review Focus tests to `story_layout_test.dart`.**
  - `foyer at 360x640 keeps all chips visible and apart`: on the Case 1 Ch 1 explore step in the foyer, set `CaseScreenState._message` by tapping a hotspot through `handleInspect`. Then:
    - all 4 `exit_*` keys are found;
    - their rects are pairwise disjoint;
    - each is inside the screen.
  - `chips move with the room when the screen size changes`: record the rect of `exit_kitchen` at 390×844, re-set to 820×1180 and pump, and expect the rect centre to equal `roomToScreen` of the exit's `area.center` within 1 px. (This holds unless the chip was moved for a collision. Pick an exit that doesn't collide at either size: `exit_dining`.)
  - `tapping a locked chip shows not now`: with `garden` not yet open, tap `exit_garden`, then expect `find.textContaining('not now')` and an unchanged `runner.currentRoom`.
  - `backdrops show no chips`: on a `DialogueStep` with a `backdropRoom`, `find.byType(ExitChips)` finds nothing.
- [ ] **Step 6:** Run `flutter test test/stories`. Expected: all PASS. If `room_and_case_screen_test.dart` taps exits through world coordinates, it should still pass, because world taps on exits still work.
- [ ] **Step 7:** Commit with the message `feat(stories): door chips that never overlap`.

---

### Task 4: Cards fit on every screen

**Files:**
- Modify: `lib/stories/ui/case_screen.dart` (`_inspectCard`, the chapter card)
- Modify: `lib/stories/ui/dialogue_box.dart`
- Test: `story_layout_test.dart`, plus `dialogue_layout_test.dart` (keep, and switch to `loadRealFonts`)

**Interfaces:**
- Consumes: `phoneSizes`, `setPhone` and `loadRealFonts`.
- Produces: keys `Key('inspect_card')` and `Key('chapter_card')`. `Key('dialogue_panel')` already exists.

- [ ] **Step 1: Write the failing tests.**
  - `every step lays out cleanly`: for every case, every chapter, every step index and each of `phoneSizes`, pump `CaseScreen` with `CaseProgress()..chapter=c..step=s` (and, for explore steps, each room in `rooms`). Pump for 4 s and assert:
    - `tester.takeException()` is null, so there are no `RenderFlex` overflows;
    - if `dialogue_panel` is present, its height ≤ 0.45 × the screen height, and its bottom ≤ the screen height − 34;
    - the chips rule from Task 3 holds.
  - `long inspect text stays inside the card`: call `handleInspect` with a hotspot whose text is 600 characters. Then:
    - the height of `inspect_card` ≤ 0.40 × the screen height;
    - a `Scrollable` is found inside it.
  - `long chapter title fits at 360`: build a fixture case (from `fixtures.dart`) whose chapter title is `'The Night Everything In The House Went Wrong'`. At 360×640 there's no exception, and the title's rect fits the screen width minus 32.
- [ ] **Step 2:** Run them. Expected: FAIL on the 600-character card (no max height) and the long title.
- [ ] **Step 3: Implement.**
  - **The inspect card:** a `ConstrainedBox(maxHeight: 0.40 * h)` wrapping a `SingleChildScrollView`.
  - **The dialogue panel:** a `ConstrainedBox(maxHeight: 0.45 * h)`, with its text in a `Flexible` + `SingleChildScrollView`. The portrait is 48 px when the width is < 380. Replace the `'tap ▸'` glyph with `Icon(Icons.play_arrow, size: 14)` or `Icons.stop`.
  - **The chapter card:** add horizontal padding of 16, and wrap the title in a `FittedBox(fit: BoxFit.scaleDown)` with `textAlign: center` and `maxLines: 2`.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 5:** Commit with the message `fix(stories): dialogue, clue and chapter cards fit small screens`.

---

### Task 5: Visibility in torch rooms

**Files:**
- Modify: `lib/stories/engine/case_data.dart` (the `Room` default `darkness: 0.82`)
- Modify: `lib/stories/cases/frangipani/frangipani_rooms.dart` (0.97 → 0.9, ×3)
- Modify: `lib/stories/scene/room_art.dart` (the glow registry)
- Modify: `lib/stories/scene/room_game.dart` (`paintRoomScene`, `beamRadius`, `_RoomView`)
- Modify: `lib/stories/puzzles/sound_search/sound_search_game.dart`
- Test: `test/stories/visibility_test.dart` (create)

**Interfaces:**
- Produces:
  - In `room_art.dart`:
    - `void registerRoomGlow(String id, RoomPainter painter)`;
    - `RoomPainter? roomGlow(String id)`.
  - In `room_game.dart`:
    - `RoomGame.beamRadius = 130`;
    - `bool glintVisible(Offset spot, Offset torch, double radius, double reach)`, which returns `(spot - torch).distance <= radius * reach`;
    - `paintRoomScene(..., {double glintReach = 1.3, double? darknessOverride, ...})`. All existing params are kept.
  - `const Color kDarkness = Color(0xFF05070D)`.

- [ ] **Step 1: Write the failing tests** in `visibility_test.dart`:
  - `glint reach boundary`:
    - `glintVisible(Offset(169,0), Offset.zero, 130, 1.3)` is true (169 = 1.3 × 130);
    - `glintVisible(Offset(169.5,0), ...)` is false;
    - with reach 1.0, `Offset(131,0)` is false.
  - `darkness defaults`:
    - `const Room(id:'x', name:'x', art:'x').darkness == 0.82`;
    - the Frangipani `fuseRoom`, `garden` and `guestWing` each have darkness `0.9`.
  - `glow draws after darkness`: register a glow for a test art id that fills a 10×10 rect with pure white. Render a `RoomGame` (darkness 0.9) with the torch far away. The pixel at that rect's centre is ≥ 250 in all channels. (Use `snap`-style rendering through `PictureRecorder` + `toImage` under `runAsync`.)
  - `sound search keeps old difficulty`: the `SoundSearchGame` room has darkness 0.9, and it calls `paintRoomScene` with `glintReach: 1.0`. Assert through a public getter `SoundSearchGame.sceneRoom`, which needs exposing.
  - `ambient keeps the room visible`: render the Case 1 foyer at 390×844 with the torch at world `(-190, -360)`. The mean luminance of the region `Rect.fromLTWH(-60, -40, 120, 160)` is **> the same measure with today's settings** (darkness 0.9, black, beam 110). Compute both in the test by calling `paintRoomScene` with `darknessOverride`.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3: Implement in `paintRoomScene`.**
  - The darkness rect uses `kDarkness` at `darknessOverride ?? room.darkness`.
  - The beam cut-out radius gradient runs to `r * 1.5`, with stops `[0, 0.55, 1]`.
  - Flicker only applies when `> 0.88`.
  - After the darkness layer and before the glints, call `roomGlow(room.art)?.call(canvas, view, time)`.
  - Glints use `glintVisible(c, torch, r, glintReach)`. Draw each as a 4-point soft star of radius 8–10, with alpha pulsing from 0.45 to 0.9.
  - Inspected dots: radius 5, `#E05A47`, with a 1.5 px `#AA000000` stroke.
  - `_RoomView` passes `darknessOverride: max(0, room.darkness - 0.1)` and `showExits: false` when `!interactive`.
  - `SoundSearchGame` builds its room with `darkness: 0.9` and passes `glintReach: 1.0`.
  - **The lens:** add a soft dark shadow ring (`r + 10`, blurred 6, `#66000000`) and a thin lit inner rim (1.5 px, `#55FFFFFF`) inside the brass ring. Its behaviour is unchanged.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS. The `lens_test` and `lens_search_test` results are unchanged.
- [ ] **Step 5:** Commit with the message `feat(stories): see the room in the dark, bigger torch and clearer clues`.

---

### Task 6: Paint kit with cached textures

**Files:**
- Create: `lib/stories/scene/paint_kit.dart`
- Test: `test/stories/paint_kit_test.dart` (create)

**Interfaces:**
- Produces, all top-level in `paint_kit.dart`:
  - `void shadedRect(Canvas c, Rect r, Color base, {Alignment light = Alignment.topLeft, double radius = 0})`
  - `void contactShadow(Canvas c, Rect objectRect, {double opacity = 0.45})`. It draws a blurred ellipse under `objectRect.bottomCenter`, sized `width × 0.9` by 14.
  - `void woodFloor(Canvas c, Rect r, Color base, {String cacheKey})`
  - `void wallpaper(Canvas c, Rect r, Color base, WallPattern pattern, {String cacheKey})`, with `enum WallPattern { plaster, stripes, damask, panels }`
  - `void windowLight(Canvas c, Path shaft, Color color)`
  - `void lampGlow(Canvas c, Offset center, double radius, Color color)`
  - `void vignette(Canvas c, Rect view, {double strength = 0.55})`
  - `void grain(Canvas c, Rect view, {double opacity = 0.06})`
  - `@visibleForTesting Map<String, int> paintKitBuilds`. It counts the cached builds per key.
  - `@visibleForTesting void resetPaintKitCache()`.
- **Caching:** `woodFloor`, `wallpaper` and `grain` record their detail once per `cacheKey` + rect size into a `Picture`, stored in a private map, and replay it with `drawPicture` afterwards.
  - The `grain` tile is a 64×64 `Picture` of random 1 px dots (fixed seed), turned into an `Image` once with `toImageSync` and used as an `ImageShader` with `TileMode.repeated`.
  - All randomness uses a fixed `Random(seed)`, so the art is stable between frames.

- [ ] **Step 1: Write the failing tests:**
  - `textures build once`: call `woodFloor(c, rect, color, cacheKey: 'a')` 120 times on fresh recorders, and expect `paintKitBuilds['a'] == 1`. Do the same for `wallpaper` and `grain` (key `'grain'`).
  - `textures are stable`: render `woodFloor` twice into images, and check the bytes are identical.
  - `helpers draw something`: each helper, drawn on a 100×100 transparent image, changes at least one pixel.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement the helpers as specified. `shadedRect` = a linear gradient from `base` lightened 12% at `light` to darkened 18% at the opposite corner, plus a 1 px lighter top/left stroke and a 1 px darker bottom/right stroke.
- [ ] **Step 4:** Run it. Expected: PASS.
- [ ] **Step 5:** Commit with the message `feat(stories): paint kit with cached textures`.

---

### Task 7: Redraw Case 1 rooms

**Files:**
- Modify: `lib/stories/cases/frangipani/frangipani_art.dart` (all painters, plus glow registrations)
- Test: `test/stories/drawing_test.dart` (gains the caching guard), `test/stories/visibility_test.dart`

**Interfaces:**
- Consumes: all of `paint_kit.dart` (Task 6), and `registerRoomGlow` (Task 5).
- Produces: nothing new. The art ids are unchanged.

- [ ] **Step 1: Add the caching guard and a hotspot-coverage test to `drawing_test.dart`:**
  - `case art builds textures once`: for each room in each case, `resetPaintKitCache()`, render 120 frames (`game.update(1/60)` + render to a recorder), and expect every value in `paintKitBuilds` to be `1`.
  - `every hotspot sits on drawn art`: render each room lit (darkness 0), and expect the pixel variance inside each hotspot rect to be > the variance of a flat fill. This catches redrawn objects that drifted away from their hotspot.
- [ ] **Step 2:** Run it. Expected: the caching test passes trivially (no kit use yet). The coverage test should pass on today's art. If any room fails it today, note it and fix it in this task.
- [ ] **Step 3: Rewrite each Frangipani painter** with the kit, following the spec's §4–5:
  - a textured wall and skirting, a perspective `woodFloor`, `shadedRect` furniture with a `contactShadow`;
  - each hotspot object redrawn with 2–3 details, staying inside its hotspot rect;
  - rain streaks on windows, and the existing lightning timing lifting a pale wash;
  - a `vignette` and `grain` last.
  - Register a glow for every room with a window (moonlight), a lamp or an LED. The fuse room's LED, the garden's lightning and the guest wing's window must glow.
- [ ] **Step 4:** Run `SHOTS_DIR=/tmp/after flutter test test/stories/screenshots_test.dart` and `STORY_DUMP=/tmp/after flutter test test/stories/drawing_test.dart`. Compare against `/tmp/before`, room by room. Each room must be recognisable as the same room, with every clue object under its hotspot.
- [ ] **Step 5: Lock the visibility threshold.**
  - Add `case 1 torch rooms show furniture outside the beam` to `visibility_test.dart`. For each Case 1 torch room, with the torch at world `(-190, -360)`, the whole-frame mean luminance must be ≥ `T`.
  - Set `T` to 80% of the lowest value measured on the new art. Write the measured numbers in a comment.
- [ ] **Step 6:** Run `flutter test test/stories`. Expected: all PASS.
- [ ] **Step 7:** Commit with the message `art(stories): redraw Frangipani House rooms`.

---

### Task 8: Redraw Case 2 rooms

**Files:**
- Modify: `lib/stories/cases/penthouse/penthouse_art.dart`
- Test: the existing `drawing_test.dart` guards (Task 7)

**Interfaces:**
- Consumes: `paint_kit.dart`. **No glow layer:** Case 2 rooms have darkness 0, and lighting lives in the art.

- [ ] **Step 1: Rewrite each Penthouse painter** following the spec's §5 Case 2 notes:
  - city reflections on the glass;
  - a faint mirrored floor reflection, at about 15% opacity with a fade;
  - warm `lampGlow` pools over cool ambient light;
  - glowing screens;
  - cold fluorescent light in the security office and basement;
  - harsh light at the KLIA gate;
  - hotspot objects detailed inside their rects;
  - `vignette` and `grain` last.
  - Cache the skyline's random towers through the kit's caching. Today it re-seeds `Random(7)` every frame, which is stable but rebuilds every frame. Use `cacheKey: 'pf_skyline'`.
- [ ] **Step 2:** Run `flutter test test/stories/drawing_test.dart`. Expected: PASS, including `case art builds textures once` and `every hotspot sits on drawn art`.
- [ ] **Step 3:** Run the screenshots again into `/tmp/after`, and compare with `/tmp/before`. Check that the lens view (the zoomed art) shows the new detail.
- [ ] **Step 4:** Commit with the message `art(stories): redraw Penthouse rooms`.

---

### Task 9: Puzzle text fits its box

**Files:**
- Modify: `lib/stories/puzzles/puzzle_paint.dart` (`drawTextIn`)
- Modify: `lib/stories/puzzles/log_reader/log_reader_game.dart` (variable row heights)
- Modify: any puzzle painter that uses `TextPainter` directly instead of `drawTextIn`. Find them with `grep -rn "TextPainter(" lib/stories/puzzles`, and move them onto `drawTextIn`.
- Test: `test/stories/puzzle_text_fit_test.dart` (create)

**Interfaces:**
- Produces:
  - `double drawTextIn(Canvas, String, Rect box, {..., int? maxLines, bool fit = true, double minSize = 11})`. All existing params are kept. It returns the drawn height.
  - When `fit` is on and the laid-out height is > `box.height`, or a single word is wider than `box.width`, it shrinks in 1 px steps to `minSize`, then lays out with `maxLines` = as many lines as fit and an `ellipsis: '…'`.
  - A `box.height` of `double.infinity` means "wrap only", which is today's behaviour for callers that pass tall boxes.
  - `@visibleForTesting int drawTextOverflows`. It's incremented when text still doesn't fit at `minSize`.
  - `double measureTextHeight(String, double width, {double size = 15, FontWeight weight = FontWeight.w600})`, used by the log reader.

- [ ] **Step 1: Write the failing tests:**
  - `drawTextIn shrinks to fit`: draw a 200-character string into `Rect.fromLTWH(0,0,200,40)` at size 15. The returned height ≤ 40, and `drawTextOverflows == 0` for a string that fits at 11 px.
  - `drawTextIn ellipsizes at the floor`: draw a 2,000-character string into 200×40. The height ≤ 40, and `drawTextOverflows == 1`.
  - `every puzzle's text fits`: with `loadRealFonts()`, for each puzzle in both cases, reset `drawTextOverflows = 0`, render the puzzle at 420×600 (using `GameTester`, as in `drawing_test`), and expect `drawTextOverflows == 0`.
  - `log rows grow to fit`: the P7 log reader row for its longest entry has a height ≥ `measureTextHeight(entry, rowTextWidth) + 8`.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement `drawTextIn` fitting, and `measureTextHeight`. In the log reader, replace the fixed `rowH` with a precomputed `List<double> rowHeights`, built in `onLoad` from `measureTextHeight` (min 46). `rowRect(i)` uses the cumulative offsets, and `_maxScroll` uses the sum.
- [ ] **Step 4:** Run `flutter test test/stories`. Expected: all PASS, including `puzzles_d_test` and `puzzles_e_test` (log reader tap targets still hit).
- [ ] **Step 5:** Commit with the message `fix(stories): puzzle text always fits its box`.

---

### Task 10: Notebook, accusation and phone audit

**Files:**
- Modify only where the test fails: `lib/stories/ui/notebook_sheet.dart`, `accusation_screen.dart`, `case_intro.dart`, `stories_home.dart`, `phone/*.dart`
- Test: `story_layout_test.dart`

**Interfaces:**
- Consumes: `phoneSizes`, `setPhone`, `loadRealFonts`.

- [ ] **Step 1: Write the audit tests**, each at all of `phoneSizes`, expecting `tester.takeException()` to be null:
  - `stories home fits`;
  - `case intro fits`, for both cases;
  - `notebook fits with all evidence`: build `CaseProgress` with every evidence id and `chapter = last`, and open each of the 3 tabs;
  - `accusation fits`, for both cases, with every slot filled with its longest evidence name;
  - `phone screens fit`: the Penthouse phone home, every chat with its full history (all questions asked), and every seized-phone app.
- [ ] **Step 2:** Run them. Fix each overflow found with `maxLines` + ellipsis, `Flexible` or `Expanded`, or a scroll. Don't redesign anything.
- [ ] **Step 3:** Run `flutter test`, the whole suite. Expected: all PASS.
- [ ] **Step 4:** Run the screenshots one last time into `/tmp/after`. Show the user before/after pairs for the Foyer, the Bedroom, the Penthouse living room and one dialogue scene.
- [ ] **Step 5:** Commit with the message `fix(stories): no overflow on notebook, accusation and phone screens`.
