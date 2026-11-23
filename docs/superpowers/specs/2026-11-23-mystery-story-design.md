# Mystery Stories: design

Date: 2026-11-23
Status: draft, waiting for approval

## Intent

Add a **story mode** to the app, in its own section apart from the mini games. The player is an investigator in a **scary murder mystery** and moves the story forward by solving **mind puzzles that are the investigation itself**: decoding notes, catching lies, matching evidence, rebuilding a timeline. At the end, the player names the killer and proves it.

It's for **teens and adults**. It should feel properly frightening: dark rooms, a haunted-house legend and jump scares. A murder is fine. The fear comes from atmosphere and shocks, not gore.

The first case ships now. The section is built so that more cases (new places, new ghosts) can be added later, mostly by writing new case data and puzzles.

## Goals

- A new **Mystery Stories** section that's reached separately from the mini-game list.
- One complete case, **The Frangipani House**: about 30–45 minutes, 7 chapters, 12 puzzles and one ending you have to earn.
- Puzzles that matter to the case. Every solved puzzle reveals a clue, and the clues are what you use to accuse the killer.
- Real scares: a torch-lit mansion, a pontianak legend, sound and jump scares at planned moments.
- Progress saves automatically, so a player can stop and continue later.
- A case engine where a second case is mostly new data and new puzzles, not new machinery.

## Non-goals (for now)

- A second case. Only the engine needs to be ready for one.
- Voice acting, music tracks, or image or artwork files. Everything is drawn in code, the same as the rest of the app.
- Branching storylines. The story is linear, and only the accusation has a good or bad outcome.
- Translations. The story is written in English with natural Malay words (Tan Sri, Mak Som, kemenyan, pontianak).
- Timers or reflex challenges. These are thinking puzzles.

## Anti-goals (would be a failure even if it works)

- **Puzzles that have nothing to do with the mystery**, like a sliding puzzle dropped in between chapters.
- **Unfair puzzles**: anything that needs information the game never gave the player.
- **Getting permanently stuck**: every puzzle must have hints that lead to the answer in the end.
- **Gore**: no blood or wounds shown on screen. The body is described, and seen only as a shape under a sheet.
- **Scares that are annoying**, for example jump scares repeating every time you re-enter a room.

## Constraints

- **Code:** Flutter + Flame, the same as the existing app. Portrait screen, using the same 420×760 world size that the games use.
- **Art:** no image files. Scenes, characters and props are drawn on the canvas. The torch-in-the-dark look is deliberate, because darkness hides the lack of detail and makes the scenes scarier.
- **Sound:** made with the existing `tool/make_sounds.py`. New scary sounds are added there.
- **Saving:** on the device, with `shared_preferences`, the same as high scores.
- **Tests:** the same as the rest of the repo. Puzzle logic is pure Dart with unit tests, plus game-level tests and a drawing test for each screen.

## Approaches considered

- **A. Explore rooms by torchlight, with puzzles made for the story.** This is the one chosen. You explore dark rooms, inspect things, collect evidence, solve case-specific puzzles and question suspects. It's the most work, but it's the scariest, and the puzzles are the detective work. Picked by the user.
- **B. Story chapters with existing mini games as "locks".** Much cheaper, but solving Pipe Flow doesn't help you work out who did it, which goes against the main idea. Kept only as a small borrowing: one lock in the case is a story version of Code Breaker.
- **C. Text-first story cards, with no rooms.** The cheapest, but you lose the fear of walking a dark mansion.

## The player's experience

### Getting there
The home screen gets a two-way switch at the top: **Mini Games | Mystery Stories**. *(My call. A switch makes it a real separate section, not just another group in the list.)* Mystery Stories opens a list of cases:
- **Case 1: The Frangipani House.** It shows progress (chapter x of 7), and offers Continue or Start again.
- A locked **"More cases coming…"** card.

Starting a case for the first time shows a short warning: *"Contains murder, horror themes and jump scares."* It also has a **Jump scares: on / off** switch, which is on by default and can be changed later in the case menu. *(My call, so nervous players can still enjoy the mystery.)*

### Inside a case
- **Rooms.** A room is a dark scene. You drag a torch beam to look around. Tapping something under the beam inspects it and shows a short description. Some things give **evidence**, which goes into the notebook. Exits lead to other rooms that are open in that chapter.
- **Dialogue.** Story scenes and questioning appear as text boxes over a dimmed scene, with the speaker's name and a simple drawn portrait. Tap to continue.
- **Notebook.** It's always one tap away and has three tabs: **Evidence** (each item with its description and where it was found), **Suspects** (a profile, their story, and lies you've exposed), and **Case so far** (a short recap of each chapter).
- **Puzzles.** They open full screen from a room or a story moment. Each has a **Hint** button with up to 3 hints, from a nudge to almost the answer, and an **Exit** button, so you can leave and return.
- **Chapters.** A chapter ends when its key puzzles are solved, and then the next chapter begins. Progress saves at every evidence item, every solved puzzle and every chapter.
- **Ending rating.** After the case you get a detective rating, based on hints used and wrong accusations. For example: *Sharp-eyed Detective*, *Steady Investigator*, *Lucky Guess*.

### How the scares work
- Torch flicker, a slow heartbeat sound in tense moments, rain and wind, a woman's laugh far away, the "smell" of frangipani in the text (*"A sweet smell of frangipani… there are no flowers in this room."*).
- **Jump scares only happen at set moments in the story, once each**: a sudden face, a loud sting sound, a screen shake and a vibration. There are 4–5 in the whole case, and none happen again on replay unless the player restarts the case.
- With jump scares switched off, those moments become quiet, creepy reveals with no sudden shock.

## The case: The Frangipani House

### Setup
**Bukit Damar, 1987**, a rubber estate in the misty hills. *(My call. In 1987 there are no mobile phones, the storm cuts off the road and phone line, and a cassette tape is part of the solution.)* **Tan Sri Harun Malik** (68), the estate owner, has invited family and an old friend to his colonial mansion, **Villa Kemboja**. At dinner he says he'll make "an important announcement at breakfast". During the night the power fails, a woman's laugh echoes from the garden, and in the morning Harun is found dead in his bedroom. The window is open, frangipani petals are on the floor, long black hairs are on the pillow and there are scratches on his neck. The servants say it was the **pontianak** of the old banyan tree.

You are **Inspector Aziz Rahman**, a guest who arrived that evening. *(My call: an outsider among the suspects, so the player has a reason to be in the house.)*

### The suspects
| Suspect | Who | Why they look guilty | The truth |
|---|---|---|---|
| **Puan Sri Rohana** (45) | Harun's second wife | She inherits the most | She was in her room. Her alibi is proved by the timeline puzzle |
| **Adam Harun** (28) | The son, with gambling debts | He argued with Harun that night | He was in the garden paying a loan shark. The footprint puzzle shows his prints lead to the gate, not the window |
| **Mak Som** (70) | The housekeeper for 40 years | She burns kemenyan and tells the pontianak stories | She's terrified and innocent. Her stories gave the killer the idea |
| **Dr. Lim Wei Ming** (60) | The family doctor and Harun's oldest friend | He seems calm, kind and helpful | **The killer** |
| **Farid** (35) | The estate manager | He had keys to everything | He's innocent, but he hid that he knew about the land sales. That's a lie you catch |

### What really happened
Dr. Lim has been secretly selling parts of the estate to a developer, using **forged signatures** on Harun's land papers. Harun found out and wrote to his lawyer. The breakfast announcement would have exposed Lim.

During the night, Lim:
1. Put a strong **sedative from his doctor's bag** in Harun's nightly herbal drink.
2. Pulled the **fuse** at 11:40 to plunge the house into darkness.
3. Used his **cassette recorder**, hidden in the banyan tree on a long cord, to play a woman's laugh.
4. Smothered the sleeping Harun, then **staged the pontianak**: frangipani petals, hair from a **wig**, scratches made with a **garden hand-rake**, and the window left open.
5. Burned Harun's letter to the lawyer in the fireplace. A torn piece survived.
6. Walked back through the wet garden. His **muddy shoes** were cleaned badly.

### Chapters and puzzles
Each puzzle reveals evidence (**E**) or catches a lie (**L**).

**Ch 1: The Storm** (night, the foyer and hall. This is the tutorial for the torch, inspecting things and dialogue.)
- Meet the suspects at dinner, then the power cuts out.
- **P1 Fuse Box**: restore the power by setting a bank of switches using the wiring labels. This is logic, not reflexes. → **E: the fuse was pulled out, not blown.**
- *Jump scare 1:* when the lights come back, a pale face is at the window for a moment, then gone.

**Ch 2: The Body** (morning, Harun's bedroom)
- **P2 Crime Scene**: find the 6 details in the room that don't fit, by inspecting under the torch: petals with no frangipani tree nearby, hair that's too even (from a wig), scratches with no bleeding (done after death), a half-drunk cup of herbal drink with a bitter smell, no muddy prints *inside* even though the window is open, and the bedside clock stopped at 11:52. → **E: several items.**
- **P3 The Herbal Drink**: compare the cup's residue with the kitchen jars using colour, smell and texture cards, and pick the ingredient that doesn't belong. → **E: a sedative was in the drink.**

**Ch 3: The Study**
- **P4 Desk Safe**: a Code Breaker–style lock. The clues to the code are on the study wall (family dates on the portraits). → it opens the safe and gives you the diary.
- **P5 Diary Cipher**: the last pages are in a letter-shift code, and the key is the family motto carved over the door. Decode it. → **E: "Someone I trust is selling my land behind my back. At breakfast, everyone will know."**
- *Jump scare 2:* a long-haired figure is reflected in the study mirror behind you.

**Ch 4: The Questions** (the drawing room, questioning)
- Each suspect tells you where they were between 11:30 and 12:00.
- **P6 Timeline Grid**: a logic grid (suspect × place × time) built from statements and clues. Only one arrangement fits. → it clears Rohana. **L: Dr. Lim said he was asleep in the guest wing, but the grid shows nobody can vouch for him, and he "heard nothing" even though the guest wing is next to the fuse room.**
- **P7 Spot the Lie**: show evidence against a statement. For example, Farid says "I know nothing about the land", and you show the diary page plus his estate key log. → **L: Farid knew about the land sales.**

**Ch 5: The Banyan Tree** (night, the garden)
- **P8 Footprints**: match the sole patterns in the mud to each suspect's shoes. One trail leads to the gate (Adam), and one leads from the tree to the bedroom window and back to the guest wing (an expensive leather sole). → **E: the killer's shoe print**, and Adam is cleared.
- **P9 The Laugh**: you hear the laugh again. Move the torch around the tree, and it gets louder and clearer as you get closer, until you find the **hidden cassette recorder** and the cord running toward the house. → **E: the "ghost" was a tape.**
- *Jump scare 3 (the big one):* a pontianak drops from the branches right at you. A second later it's revealed as a white dress and a wig on a string pulley. → **E: the wig and the pulley.**

**Ch 6: The Ashes** (the drawing-room fireplace and the guest wing)
- **P10 Burned Letter**: drag scorched pieces into place to rebuild Harun's letter to his lawyer. → **E: the land papers were signed "H. Malik", but Harun says he never signed them.**
- **P11 Signatures**: compare Harun's real signature with the one on the land papers and mark the differences. One forged letter stroke matches the handwriting on Dr. Lim's prescriptions. → **E: the forgery matches Dr. Lim's hand.**
- **P12 The Doctor's Bag**: Lim's bag has a combination lock. The code is hidden in his medical registration number, which is printed on the prescription pad used in P11. Inside: the sedative bottle with a missing dose, and the cassette's matching box. → **E: the means.**
- *Jump scare 4:* the lights die in the guest wing, the heartbeat stops, and a whisper sounds right beside you, *"…kau…"*. Then Mak Som is standing in the doorway with a lamp. She's frightened too.

**Ch 7: The Accusation** (everyone in the drawing room)
- Pick the killer, then back it up with evidence in four slots: **Motive** (the burned letter, the forgery), **Means** (the sedative), **Opportunity** (the timeline gap, the shoe prints), and **The Ghost Explained** (the tape recorder, the wig and pulley).
- Wrong suspect or weak evidence: the accused proves you wrong, there's a tense "the killer is still among us" scene, and you can try again. This counts against the rating.
- Correct: a confession scene, then the epilogue. One last creepy note, with frangipani petals by Harun's grave that nobody put there, leaves a little doubt.

## Building it

### Parts
- **Mystery section UI** (Flutter): the Mini Games | Mystery Stories switch on the home screen, the case list, the content warning and jump-scare switch, and the case menu (Continue, Restart, Settings).
- **Case engine** (reused by every case):
  - **Case data**: chapters, rooms, hotspots, evidence, suspects, dialogue scripts, puzzles, jump-scare moments, and what each chapter needs before it ends. This is written as Dart data in its own folder for each case, for example `lib/stories/cases/frangipani/`.
  - **Story player**: runs a chapter's steps in order (dialogue → explore → puzzle → …) and checks what has been unlocked.
  - **Room scene** (Flame): the dark room, the torch beam, hotspots, exits, ambient effects and the room's drawing code.
  - **Dialogue overlay and notebook** (Flutter widgets on top of the game view).
  - **Save data**: for each case: the current chapter and step, evidence found, puzzles solved, hints used, jump scares already seen, wrong accusations, and the jump-scare setting.
  - **Scare system**: plays a set moment once, with sound, a flash, a shake and a vibration, or the quiet version when jump scares are off.
- **Puzzles**: each one is a pure-Dart logic class (solvable and tested) plus a Flame screen. Some are puzzle *types* that a later case can reuse with new data: the logic grid, spot the lie, find the odd details, letter cipher, torn-paper jigsaw, combination lock, and pattern matching (shoe prints, signatures).
- **Sounds**: new effects in `tool/make_sounds.py`: heartbeat, rain and wind (looping), a distant laugh, a whisper, a jump-scare sting, a fuse clunk, paper rustle, and safe and lock clicks. The current sound service plays one-shot effects only. Looping ambience will need a small addition.

### Testing
- Every puzzle's logic gets unit tests: the intended answer works, wrong answers fail, and the puzzle has exactly one solution where that matters (the timeline grid, footprints).
- **A case check test** proves that every evidence item used in an accusation can be found, every chapter can be reached, nothing refers to a missing ID, and playing all the correct answers in order reaches the good ending.
- Game-level tests for the room scene and story player, plus a drawing test for each screen, the same as the existing games.

### Order of work (suggested)
1. Engine skeleton, the home switch, the case list and save data.
2. Room scene with the torch, plus dialogue and notebook, using Chapter 1 as the first content.
3. Puzzles, chapter by chapter.
4. Sounds and scares.
5. Accusation, ending and rating. Then polish.

Each step leaves the app working and the tests passing.

## Left to the builder
- Full dialogue text, written from this outline with the tone above: tense, short lines, Malaysian flavour, no gore.
- The exact look of each room and portrait, within the drawn-in-code, torch-in-the-dark style.
- Exact puzzle numbers (the safe code, the cipher shift, grid size), as long as each puzzle follows its description and can be solved from the clues the game gives.
- How the hint text is worded for each puzzle.
- How the rating thresholds are worked out.

## Calls I made (please check)
1. A **Mini Games | Mystery Stories switch** at the top of the home screen, instead of one more group in the list.
2. **1987** setting: no phones, and a cassette tape is part of the solution.
3. The player is **Inspector Aziz Rahman**, a guest in the house.
4. **Dr. Lim** is the killer, with the motive of forged land sales. There are 4 innocent suspects, and each one is cleared by a puzzle.
5. A **jump-scare on/off switch** and a content warning. Each scare plays only once per playthrough.
6. Written in **English with Malay words**, with no full Malay translation for now.
7. A **detective rating** at the end, and no score on the home screen like the mini games have.
