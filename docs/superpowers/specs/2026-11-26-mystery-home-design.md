# Mystery Stories home: case files on a desk — design

Date: 2026-11-26
Status: draft, waiting for approval
Size: small change (short design)

## Intent

The Mystery Stories tab lists every case as an identical dark-red card with the same magnifier icon. The user doesn't like that the cards all look the same. The tab should make each case feel like its own story and make the player want to open one.

## Goals

- **Each case is a different case file on a wooden desk under a lamp** (mockup option C, then direction 1 "rich case files in a list", picked in the browser).
- **Every file looks different:**
  - its own paper colour;
  - a Polaroid showing a real room from that case;
  - its case number on the folder tab.
- **Progress reads at a glance:**
  - **New:** a red NEW stamp.
  - **In progress:** chapter dots plus a "CH x/y" stamp.
  - **Solved:** a big tilted SOLVED stamp, with the best rating underneath.
  - **Solved, with another path open:** also a yellow "another path…" sticky note.
- **"More cases coming…"** becomes a sealed CLASSIFIED envelope with a wax seal and redacted lines.

## Non-goals

- No change to the case intro screen, the cases themselves, or the games tab.
- No image files. Everything is drawn in code, like the rooms.
- No new sounds.

## Anti-goals

- Cluttered or unreadable on a small phone. Text must fit at 320 px wide, as the existing layout tests check.
- Losing any information the cards show today: the title, tagline, status, and "another path".
- Slowing the home screen. The room art caches its textures, and nothing is rebuilt every frame.

## Approaches

- **A. Real room art in each Polaroid.** *Chosen.* Each card draws one room from its case with the existing room painters, scaled into the photo.
- B. Simple coloured gradients. Rejected: that's the stand-in from the mockup, and the cards lose their "real file" feel.
- C. Real art pre-rendered to images. Rejected: it adds loading states for no visible gain over A.

## Design

- **Per-case cover settings** (my call): `StoryCase` gains two optional fields.
  - `coverRoom` (a room id): defaults to the first room.
  - `coverColor` (the folder's paper colour): defaults to the accent colour blended towards paper.
  - Values for each case:

    | Case | coverRoom | coverColor |
    |---|---|---|
    | Frangipani | `garden` | rose |
    | Penthouse | `living_room` | blue |
    | Night Train | `a_corridor` | sand |
    | Unit 9-01 | `corridor_9` | teal |
    | Dead Air | `studio_on_air` | lilac |

    Lilac stops Dead Air's gold clashing with the Night Train's. Adding these two values doesn't change any case's content, wording or saves.
- **The folder card** replaces `_CaseCard` in `lib/stories/ui/stories_home.dart`. It has:
  - a "CASE 0n" tab, numbered by list order;
  - a paper clip;
  - the tilted Polaroid, drawn by a `CustomPaint` that runs the room's painter with a fixed time, so it doesn't animate;
  - the title, and the tagline in a typewriter-style monospace font;
  - the status: stamp, chapter dots, and sticky note as described above;
  - a faint coffee ring on some folders, chosen by case number, so it never changes between visits.
- **The sealed envelope** replaces the locked card. It reads "CLASSIFIED", with "More cases coming…" under the redacted bars.
- **The desk:** while the Mystery Stories tab is on, the home screen's background becomes a dark wood desk with a warm lamp glow at the top. That's a small change in `lib/ui/home_screen.dart`, and the games tab keeps its blue gradient. The header and tab switch stay as they are.
- **Tapping a folder:** it lifts and slides a little for about 150 ms, then opens the case intro as today, with the existing creak sound.

## Testing

- The existing `stories_home_test.dart` tests still pass ("More cases coming…" is still on screen, and the statuses still show).
- New tests:
  - each status shows the right stamp, dots and note;
  - every case has a different cover colour;
  - every `coverRoom` exists in its case.
- The layout sweep checks the home tab at the small phone sizes with no overflow.
- A screenshot of the tab at phone size, checked by eye.

## Left to the builder

- The exact sizes, tilts and shadows, the paper texture, the stamp font, and the wood grain.
