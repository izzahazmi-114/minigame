# Mystery Stories: readability and art polish — design

Date: 2026-11-24
Status: draft, waiting for approval
Applies to: Case 1 (*The Frangipani House*) and Case 2 (*The Penthouse Fall*), and the shared story screens. Case 3 (*The Night Train*) will be drawn to the same standard.

## Intent

The user said: *"Sometimes I can't see the objects clearly, and the text sometimes overlaps. It needs a better design. Make it look real."*

Phone-sized screenshots (390×844, with system bars) of every explore room and the opening scene of every chapter show three problems.

1. **Text overlaps or is cut off.**
   - Door labels are bare text painted on the scene. They sit on top of each other (the Foyer's three bottom exits share one line), get cut off at the screen edges, and blend into the art behind them.
   - The top bar has no backing. A long objective wraps under the 📱/📓 icons (Penthouse Ch 2), and light text sits on a bright skyline.
   - Some puzzle text overflows its row (Penthouse P7 log entries spill into the next row).
2. **Objects are hard to see.**
   - Case 1's torch rooms sit at darkness 0.9–0.97, with a 110 px beam. Most of the room, clues included, is pure black until the beam is right on it. The dialogue backdrops are nearly black.
   - Clue glints are a faint 6 px dot shown only inside the beam.
3. **The art looks flat.** Every room is built from flat single-colour rectangles and circles, with no shading, shadow, texture or light falloff.

The goal is that **everything a player needs to read or find is clearly visible, nothing overlaps on any phone, and the rooms look like lit, solid places**. Case 1 keeps its horror mood and Case 2 its night-city mood.

## Goals

- **No overlapping or cut-off text** on the story screens, at 360×640, 390×844 and 820×1180. Tests enforce it.
- **Door labels as readable chips** that never overlap each other or leave the screen.
- **A readable top bar** on any background, with long objectives that never collide with the icons.
- **Visible rooms.** In a torch room you can make out the room's shape and the large furniture outside the beam, and clues are noticeable once the beam is near.
- **Richer art in every room of Cases 1 and 2:**
  - shading and gradients on every surface;
  - soft contact shadows;
  - wood, wall and floor textures;
  - light from lamps, windows and the moon falling across the room;
  - more detailed key objects (the things you inspect).
- **Shared painting helpers** so the polish is consistent, and Case 3 can use them.
- **All puzzle text fits** at all three test sizes.

## Non-goals

- Image files. Everything stays drawn in code, as both case designs require.
- Changing story, puzzle logic, hotspot positions or saves. Hotspot `Rect`s stay where they are, so the existing case checks and the search puzzles still line up. Art may move only to sit under its hotspot.
- A full visual redesign of the phone screens. They're fixed only if the readability audit finds overlap.
- Photo-realism. The target is a *rich illustrated* look: think painted-looking vector, lit and shaded.

## Anti-goals

- **Losing Case 1's dread.** Brighter must not mean cosy. The beam stays the main light, and outside it the room is dim, cold and blue-black, not lit.
- **Giving clues away.** Clue glints must not show across the whole room. A clue still needs the torch or lens to be near it.
- **Frame drops.** Rooms redraw every frame. Textures and noise must be cached as `Picture`s or drawn cheaply. They must not rebuild random detail every frame.
- Breaking any existing test, or Case 1/2 saves.

## Constraints

- Flutter + Flame, a 420×760 room world, art registered through `registerRoomArt` as a `RoomPainter(canvas, view, time)`.
- Text painted on the Flame canvas (door labels, "Found x of y") uses `dart:ui` paragraphs. Labels that must never overlap should move to Flutter widgets above the game, where layout can be measured and tested.

## Approaches considered

- **A. Readability fixes plus a lighting and detail pass on the drawn art** — *chosen by the user.* It fixes overlap and visibility, and makes every room richer while keeping the no-image-files rule.
- **B. Readability fixes only.** Quick, but the rooms stay flat. That leaves "make it look real" unanswered.
- **C. Painted picture files for rooms.** The most realistic, but it breaks the rule both case designs are built on and needs about 20+ paintings from outside.

## The design

### 1. Door labels become chips (Flutter overlay)
- **Moved out of the canvas.** `paintRoomScene` no longer paints exit labels in interactive rooms. `CaseScreen` draws them as widgets in a `Stack` above the `GameWidget`.
  - Each exit's `area.center` maps from world to screen through the game camera, so a chip sits where the old label was.
  - The `showExits` parameter stays for any caller that still wants canvas labels, such as backdrops, which show none.
- **The look:** a rounded pill.
  - Background `#CC120A0C`, with a 1 px border in the case accent (ember for Case 1, a cool blue for Case 2).
  - The label is 14 px bold bone, with a door icon or › arrow.
  - At least 44 px tall for tapping. **Tapping the chip goes through the room** (it calls the same exit handler), so you no longer have to aim the torch at a door label.
  - A locked exit shows a dimmed chip with a lock icon, and still gives its "not now" message.
- **No overlap, guaranteed:**
  - After computing positions, chips are clamped inside the safe area (8 px margin), and **outside two forbidden bands**: the top bar, and the bottom card area (the tallest the inspect card or dialogue can get).
  - A chip whose spot falls in a band moves to the nearest edge of that band.
  - A collision pass then sorts chips by y. Any chip that overlaps an earlier one is moved **sideways first** (towards whichever side has room), then **upwards**, until it's clear. It never moves into a band. For example, the Foyer's three bottom exits (world y 285–340) land in the card band on a 360×640 screen, so they spread out in a row just above it.
- **Only on explore steps.** Dialogue backdrops show no chips. `_RoomView` passes `showExits: false` when `interactive` is false, so no exit labels are painted on the canvas there either. Today they are.
- **Exit areas stay in the room data** for hit-testing in tests. The world tap on an exit still works too.

### 2. Top bar
- **A dark backing:** the top bar sits on a gradient from `#E6000000` at the top to transparent at its bottom. Its height covers the status bar plus the bar, so text reads on any art.
- **Long objectives:**
  - The room name is one line, with ellipsis.
  - The objective can wrap to **two lines max**, with ellipsis, in the space left of the icons. It never runs under them.
  - Tapping the title area opens the notebook. The notebook gains a **"Current objective"** line at its top, showing the full text. The notebook has no objective section today, so this adds one.
- **The same backing on the bottom card area** (the dialogue, inspect card and buttons): a gradient from transparent to `#B3000000`, so the cards stand out.

### 3. Visibility in torch rooms
- **An ambient layer.** The darkness stops being one flat black. It becomes a cold ambient light that keeps silhouettes visible.
  - The default room darkness moves from 0.9 to **0.82**, and Case 1's 0.97 rooms move to **0.9**.
  - The darkness colour shifts from pure black to a deep blue-black, `#05070D`.
  - Large shapes (walls, doors, windows, furniture) read faintly outside the beam.
- **Flicker:** the threshold moves from `darkness > 0.8` to **`> 0.88`**, so only the darkest rooms (now 0.9) flicker, as before.
- **A bigger, softer beam.** The radius goes from 110 to **130**, with a wider soft edge: the outer falloff goes to 1.5× the radius. There's a slight warm tint at the centre.
- **Search puzzles that use `paintRoomScene`:**
  - **Room search** (Case 1 bedroom scene) gets the same visibility improvements. Finding objects is exactly where the "can't see" complaint bites.
  - **Sound search** (Case 1 garden) is about listening, not looking. It sets its darkness explicitly to today's 0.9 and keeps the current glint rule, using a `glintReach` parameter on `paintRoomScene` (default 1.3, sound search 1.0). Its difficulty stays the same.
- **Light sources stay visible in the dark.** A painter can mark areas as *emissive* (a window with moonlight, a lit lamp, a phone screen, a fuse-box LED). They draw **after** the darkness layer, so they glow through. This is a new optional hook: `registerRoomGlow(id, painter)`, drawn after the darkness. Rooms without one look as now, apart from the ambient change.
- **Clue glints:**
  - The glint grows to an 8–10 px soft star with a gentle pulse.
  - It shows once the beam centre is within **1.3× the radius** of the clue, so it's noticeable as the beam approaches, but it still needs the beam close.
  - Inspected items keep a small red dot, raised from 4 to 5 px with a dark outline so it shows on light surfaces.
- **Dialogue backdrops:** the darkness in backdrop mode is lowered by a further 0.1, and the drifting beam is larger, so the room behind the dialogue is recognisable.
- **Lens rooms (Case 2):** unchanged in function. The glass gets a subtle lit rim, and a soft shadow ring so the lens reads over bright areas.
- **Case 2 has no darkness layer.** All its rooms are lens rooms at darkness 0. The ambient layer, the glow hook and the visibility test apply **only to torch rooms**. Case 2's night lighting (lamp pools, glowing screens, the city glow) is done **purely in the art**, so the lens, which redraws the art zoomed, shows it automatically.

### 4. Art pass: shared helpers
A new file, `lib/stories/scene/paint_kit.dart`, holds reusable painting helpers. All of them are pure functions on `Canvas`, and textures are cached.

| Helper | What it draws |
|---|---|
| `shadedRect(c, rect, base, {light = topLeft})` | A surface with a light-to-dark gradient and a 1 px highlight and shade edge. Used for furniture, frames and panels. |
| `contactShadow(c, rect)` | A soft elliptical shadow under an object on the floor (blurred with `MaskFilter.blur`). |
| `woodFloor(c, rect, base)` | Perspective floor boards with grain lines and varied plank tone, cached per room as a `Picture`. |
| `wallpaper(c, rect, base, pattern)` | A subtle repeating pattern (damask, stripes, plain plaster noise), cached. |
| `windowLight(c, from, polygon, color)` | A light shaft from a window across the floor (gradient polygon, additive blend). |
| `lampGlow(c, center, radius, color)` | A warm radial glow, for the emissive layer. |
| `vignette(c, view, strength)` | Darkens the edges of the frame for depth. |
| `noise(c, rect, opacity)` | Fine grain over the whole scene to break up flat colour, from a cached small tile drawn with an image shader. |

Each room's painter is rewritten to use these, with these changes:
- **The back wall:** a texture, a skirting board, and a soft gradient lit from the main light source.
- **The floor:** textured, with perspective.
- **Every hotspot object:** redrawn as a shaded object with a contact shadow and 2–3 details. For example, a wine glass gets a stem, a highlight and a lipstick mark; a door gets panels, a handle and a gap of light underneath.
- **Each room's light source:** at least one, with a glow in the emissive layer (a Case 1 lightning flash through the window, the Case 2 city glow).
- **A vignette** over the whole frame.

### 5. Room-by-room art notes (the minimum)
- **Case 1 (1987 Malaysian colonial house, storm):**
  - teak floors and dark wainscot;
  - rain streaks on window glass, and lightning flashes, already timed by `time`, that briefly lift the ambient light;
  - frangipani in the garden;
  - brass fixtures;
  - furniture with carved-edge detail.
- **Case 2 (modern KL penthouse, night):**
  - glass reflections of the city on the windows;
  - polished floor reflections (a faint mirrored, faded copy of the furniture);
  - cool ambient light with warm lamp pools;
  - screens that glow;
  - fluorescent, colder light in the security office and basement;
  - harsh airport light at KLIA.

### 6. Text fit across the story UI
- **The inspect card:**
  - It has a max height of 40% of the screen and scrolls inside if needed.
  - The "Added to notebook" line wraps.
  - The card sits above the safe-area bottom.
- **The dialogue box:**
  - It has a max height of 45% of the screen, and the text scrolls if a line is very long.
  - The portrait shrinks to 48 px on screens narrower than 380 px.
  - The "tap ▸" hint is an icon, not a glyph that may be missing.
- **The chapter card:** the title is wrapped and centred with horizontal padding (long titles at 34 px overflowed narrow screens). It scales down to fit with `FittedBox`.
- **Puzzles:** extend the existing helper `drawTextIn` in `puzzles/puzzle_paint.dart`; don't add a second one. Every puzzle's canvas text goes through it, and it **measures, then wraps or shrinks** text to its box: a paragraph wider or taller than its box shrinks the font in 1 px steps down to a floor of 11 px, then ellipsizes. Puzzles that lay out text without it today are moved onto it. The P7 log reader's rows grow to fit their text, and the list scrolls.
- **Notebook, accusation and phone screens:** they get the audit test below, and are fixed only where it finds overflow.

### 7. Testing
- **Real fonts in tests.** The default test font (Ahem) makes every letter a full square, about twice as wide as real text, so overflow tests on it would fail on ordinary strings.
  - Copy **Roboto Regular, Bold, Black and Italic** (Apache 2.0, the same files Flutter ships) into `test/fonts/`.
  - Add a shared helper, `test/stories/real_fonts.dart`, that loads them as both `Roboto` and the default test family, plus the Material Icons font.
  - The layout, text-fit and screenshot tests call it. There's no dependence on `FLUTTER_ROOT`, so CI works.
  - These are test-only files. No image files ship in the app.
- **A layout test** (it extends `dialogue_layout_test.dart`). For every chapter step of Cases 1 and 2, at 360×640, 390×844 and 820×1180 with system padding:
  - there are no Flutter overflow errors;
  - door chips don't overlap each other or the top bar, and stay inside the safe area;
  - the top-bar texts' rects don't intersect the icon buttons;
  - the dialogue and inspect card text stays inside its panel.
- **A puzzle text-fit test:** every puzzle is drawn at 420×600, and the text helper reports no clipped or overflowing paragraph. The helper exposes a debug counter in tests.
- **The drawing test** keeps drawing every room, both normal and lit. A new **phone-size screenshot test**, `test/stories/screenshots_test.dart`, writes PNGs with real fonts when `SHOTS_DIR` is set. It renders the CaseScreen at 390×844 for each explore room and the opening of each chapter, for human review before and after. (It replaces the temporary `zz_shots_test.dart` used during this review.)
- **A visibility check** (automated, approximate). For each torch room, render with the beam in a far corner, and measure the average luminance of each hotspot's area against the background.
  - Large furniture outlines must be above a minimum contrast. The exact number is set by the builder from the "after" renders, and the test locks it in.
  - Hotspot glints must **not** appear when the beam is farther than 1.3× its radius.
- **A caching guard** (in place of a timing test, because test painting only records `Picture`s and timings vary by machine):
  - `paint_kit.dart` counts how many times each cached texture (floor, wallpaper, noise tile) is **built**.
  - The test renders each room for 120 frames and checks that every texture was built **exactly once**.
  - No blur, `saveLayer` or random generation happens per frame outside the documented beam and darkness layer.
- **All existing story tests pass.**

### Order of work (suggested)
1. Text fit and layout: the top bar, door chips, inspect card, dialogue box, chapter card, plus the layout test.
2. Visibility: ambient darkness, beam, glints, the emissive hook, backdrop brightness.
3. `paint_kit.dart`, with the cached textures and the performance guard.
4. Case 1 rooms redrawn, then a screenshot review.
5. Case 2 rooms redrawn, then a screenshot review.
6. The puzzle text helper, the puzzle fixes, and the puzzle text-fit test.
7. The notebook, accusation and phone audit fixes.

## Left to the builder
- The exact colours, textures and detail of each room, within the notes above. The art must stay recognisable as the same rooms, and each hotspot object must stay under its hotspot rect.
- Exact numbers for chip styling, gradients and glint size, within the ranges given.
- The visibility test's contrast threshold, set from the improved renders.

## Calls I made (please check)
1. **Door labels become tappable chips** above the game, and tapping a chip changes room directly. This is a small gameplay convenience as well as a readability fix.
2. **Darkness goes down:** 0.9 → 0.82 by default, Case 1's darkest rooms 0.97 → 0.9. The torch beam goes from 110 to 130, with blue-black ambient light. **Case 1 stays dim and moody**, just not pitch black.
3. **Clue glints show from 1.3× the beam radius**, not only inside it, and are bigger.
4. **A new emissive "glow" layer** lets windows, lamps and screens shine through the darkness.
5. **The objective is capped at 2 lines,** and tapping the title opens the notebook for the full text.
6. **Hotspot positions don't change.** Art moves to fit them, so puzzles and saves are untouched.
7. **The phone screens get fixes only where the audit finds overflow,** with no redesign.
8. **The look is "rich illustrated"** (shaded, textured, lit vector art), not photo-real, and still with no image files.
9. **The crime-scene room search gets easier to see. The sound search keeps its old darkness,** because it's about listening.
10. **Case 2's night lighting is done in the art,** not with a darkness layer.
11. **The flicker threshold moves to 0.88,** so only the darkest Case 1 rooms flicker, as now.
12. **Tests use Roboto font files copied into `test/fonts/`,** so text measurements match real phones.
13. **The performance check counts texture rebuilds**, not milliseconds.
14. **The notebook gains a "Current objective" line.**
