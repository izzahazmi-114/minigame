# Cooking Stories: design

Date: 2026-11-27
Status: draft, waiting for approval

## Intent

Add a **third section** to the app, **Cooking Stories**, separate from the Mini Games and the Mystery Stories. The first (and for now only) story is **Nenek's Recipe Book**: a cosy story about a family recipe book being handed down. You learn one dish per chapter in Nenek's kampung kitchen, and you cook each dish **with your own hands**: slicing, pounding, stirring, pouring, kneading, flipping and wrapping, all by touch.

The mystery cases are scary on purpose. This is the opposite: warm, gentle and homely. The feeling to aim for is *a holiday at your grandmother's house*. The cooking is the way the story is told: each dish comes with a memory, and the last chapter brings the whole family to the table.

## Goals

- A new **Cooking Stories** tab on the home screen, alongside Mini Games and Mystery Stories.
- One complete story, **Nenek's Recipe Book**, with **5 chapters (5 dishes)** of about 5–8 minutes each.
- **Hands-on cooking**: every step is a short touch-based action you perform, not a button you press.
- **Mistakes matter a bit**: small slips cost stars, and a real failure (like burning something) means redoing that step. You never redo the whole dish, and you can never get stuck.
- A **recipe book** that fills up as you cook: each finished dish gets a page with a drawing, its stars and a note from Nenek.
- An engine where a new dish or a new story is mostly **new data**. The cooking moves are reusable building blocks.

## Non-goals (for now)

- A second cooking story. The engine just has to make one possible.
- Free-form cooking, a sandbox kitchen or recipe choices. The story is linear.
- Timers racing you through a whole chapter, or a "restaurant rush" mode.
- Image or audio files. Everything is drawn in code and sounds are synthesised, the same as the rest of the app.
- A Malay translation. The text is English with natural Malay words (Nenek, cu, santan, lesung, rempah).
- Changes to the Mystery Stories engine or cases.

## Anti-goals (would be a failure even if it works)

- **Stress.** Nothing should feel like a test you can lose. Failing a step is a small, friendly redo, never a game over.
- **Getting stuck.** A player who can't manage a move must still be able to finish the chapter.
- **Generic tapping.** If a step is just "tap the button when it's ready", it's not hands-on enough. Every move must feel like doing the thing.
- **Moves that feel the same.** Each chapter should add one or two new moves, so the five chapters don't blur together.
- **A copy of the mystery style.** No dark rooms, torches or eerie sounds. The look and sound must feel warm.

## Constraints

- **Code:** Flutter + Flame, the same as the rest of the app. Portrait, in the same 420×760 world size the games use.
- **Art:** drawn on the canvas, in a warm, bright, slightly cartoony kitchen style. Foods should be recognisable (a red chilli, a white egg with a yellow yolk, a green banana leaf).
- **Sound:** synthesised by `tool/make_sounds.py`, like the existing sounds. New ones are needed (see Sound).
- **Saving:** on the device with `shared_preferences`, the same as high scores and mystery progress.
- **Tests:** the same as the rest of the repo. Move logic is pure Dart with unit tests (how each move is graded), plus a test for each chapter that it can be played to the end, and layout tests for the new screens.
- **Leave the mystery code alone.** The mystery `DialogueBox` and `drawPortrait` are tied to `StoryCase` and drawn dark and vague on purpose, so Cooking Stories gets its **own** warm versions that follow the same pattern. It may borrow small, theme-free helpers if they really have no mystery assumptions.

## Approaches considered

- **A. Plug into the Mystery Stories engine** (each dish a "case", each step a "puzzle"). That would reuse saving, the chapter list and dialogue, but the engine is built around rooms, a clue notebook, accusations and jump scares, and the cosy story would fight it. It also puts the five existing cases at risk.
- **B. A new, light Cooking Stories engine. Chosen by the user.** A chapter is a list of beats (Nenek talks → a cooking step → a memory → the next step). Each hand move is a small reusable Flame scene. It borrows only the *patterns* that fit from the mystery code (auto-save, dialogue box, portraits) and adds a third home tab.
- **C. Each dish as a separate mini game** with story text before and after. The quickest, but it loses the running story, the recipe book and the Hari Raya ending. It would feel like five games, not one story.

## The player's experience

### Getting there
The home switch becomes three-way: **Games | Mystery | Cooking**. *(My call: shorter labels so three fit on a small phone. The app remembers the last tab, as it does today.)*

Cooking opens the **recipe book** as the story's home screen. It's a warm, open book with one page per chapter:
- Finished dishes show their drawing, their stars (1–3) and Nenek's note.
- The next dish shows "Cook this next" with a **Start** button (or **Continue** if a chapter is half done).
- Later dishes show as soft, blank pages with a "?" and are locked until the one before is done.
- Any finished chapter can be **replayed** for more stars. The best stars are kept.

### Inside a chapter
A chapter runs as a list of beats:
- **Talk:** dialogue boxes with a warm portrait (Nenek, and later Mama, Atuk and cousins). Tap to continue.
- **Memory:** a short "remember when…" moment told by Nenek, shown as a soft, sepia-tinted card with a simple drawn scene. This is where the family story lives.
- **Cook:** a full-screen cooking step (one of the moves below). Each step opens with a one-line instruction from Nenek and a small animated hint showing the gesture.
- **Plate up:** the finished dish appears on the plate with a little sparkle, and you get the chapter's stars. The dish is then drawn onto its page in the recipe book.

Progress saves after every finished step. Leaving and coming back resumes at the start of the step you were on. *(My call.)* **Each chapter keeps its own resume point**, so replaying an earlier chapter never wipes a half-done later one. *(My call.)*

### How mistakes work
- Each step **grades** what you did as **1, 2 or 3**, using something you can see: how even the slices are, how fine the paste is, how golden the onions are.
- A **slip** lowers that step's grade, and Nenek reacts kindly ("Slowly, cu, slowly…").
- A **real failure**, defined per move below (for example burnt ikan bilis or torn roti dough), means **redoing that step only**. Nenek laughs, tells a quick line about when she did the same, and hands you fresh ingredients.
- **You can never get stuck.** After the **second** failure on the same step, the third try shows a **guide** (a dotted path, a target zone or a slowed-down timing marker), and that try **can't fail**. The worst it can earn is a grade of 1.
- **Moves that can't fail can't trap you either.** For example, a wrong wrap order springs back open. If you keep struggling on one of these moves (a few wrong tries, or a long time), the same guide appears, and the step then ends with a grade of at least 1. *(My call.)*
- **The dish's stars** are the average of its step grades, rounded to the nearest whole star (2.5 rounds up to 3). A redone step counts only its final grade. Where the chapter list joins two moves in one line (such as "wash and pour out", or "plate then wrap"), **each move is its own graded step**. *(My call. A redo is its own small consequence, so the stars aren't punished twice.)*

### The cooking moves (reusable)
Each move is a reusable building block that the chapter data sets up (which food, how many, how strict).

| Move | What you do | What's graded | A real failure |
|---|---|---|---|
| **Slice** | Swipe down across the food along dotted guide lines; the knife follows your finger | How even the slices are (spacing and straightness) | None. Uneven slices only cost grade |
| **Pound** | Tap the pestle into the lesung, steadily; the paste gets finer | Fineness reached within a few beats; tapping in a steady rhythm helps | Pounding too hard and fast splashes it out (three splashes means redo) |
| **Stir** | Draw circles in the pot or wok | Keeping up a steady circular motion; the heat meter stays out of the red | The bottom burns (the heat meter is red for too long) |
| **Pour** | Tilt by dragging the jug; liquid flows until you let go | Stopping on the target line | Overflowing the glass or pot |
| **Scoop / sprinkle** | Drag a spoon from the tin to the cup, or shake to sprinkle | Getting the right amount (a fill marker) | None. Too much or too little only costs grade |
| **Knead** | Press and fold by dragging the dough back and forth | Number of good folds; the dough gets smoother | None |
| **Roll balls** | Pinch off dough and circle your finger to roll it round | How even the sizes are, and how round | None |
| **Spread thin** | Drag outward with two fingers (or one, in an outward direction) to stretch the dough | It gets thinner with no holes | Tearing (stretching one spot too fast) |
| **Fry & flip** | Watch the food colour change; flick up to flip when it's golden | Flip timing: golden, not pale, not dark | Burnt (black) |
| **Float & scoop** | Scoop each piece out as it floats | Scooping soon after it floats | Leaving one to burst (too long) |
| **Wrap / fold** | Drag the corners of a banana leaf over in the right order | Right order and neat folds | None. Wrong order springs back open |
| **Tie** | Trace a knot path with your finger (pandan knot) | Staying on the path | None |
| **Plate** | Drag each item onto the plate | Placement matching Nenek's arrangement | None |

*(The exact thresholds for each grade are left to the builder. They need tuning by playing.)*

## The story: Nenek's Recipe Book

### Setup
It's the school holidays and you are staying at **Nenek's kampung house**, a wooden house on stilts with a big kitchen out the back, a coconut tree and chickens in the yard. Nenek is getting older and has decided it's time to pass on her **handwritten recipe book** before the family gathers for **Hari Raya**. She calls you **"cu"** (short for *cucu*, grandchild). You are never shown on screen. Only your hands appear while cooking. *(My call: works for any player, any gender.)*

**Characters**
- **Nenek:** warm, teasing, endlessly patient. Grey hair in a bun, batik kebaya and an apron.
- **Atuk:** quiet and funny, usually napping on the verandah. He pops in to taste and make a joke. *(My call: Atuk is alive and well, which keeps it cosy rather than sad.)*
- **Mama:** your mother, seen in memories and arriving in the last chapter.
- **The cousins and aunties:** arrive at the feast in Chapter 5.

### Chapters
Each chapter adds new moves, so difficulty rises gently.

**Ch 1: Milo Ais.** The first afternoon. A tutorial dish with no failures possible except pouring.
- Scoop the Milo powder into the glass (**scoop**).
- Pour in hot water up to the line (**pour**).
- Stir until there are no lumps left (**stir**, with no heat meter here).
- Squeeze in condensed milk (**pour**, a short one).
- Drop in the ice cubes (**plate**: drag the ice into the glass).
- *Memory:* every evening after the paddy field, Atuk made one for Nenek and pretended it was for himself.

**Ch 2: Onde-Onde**
- Knead the pandan dough (**knead**).
- Pinch and roll even balls (**roll balls**).
- Tuck a piece of gula melaka inside each one (**plate**: drop it into each ball, which then closes).
- Boil them and scoop each out when it floats (**float & scoop**).
- Roll them in grated coconut (**stir**, gently, or **plate**).
- *Memory:* Mama's first batch, when the gula melaka burst out of every single one.

**Ch 3: Roti Canai**
- Knead the oiled dough (**knead**).
- Spread it paper-thin without tearing it (**spread thin**).
- Fold it into a square (**wrap / fold**).
- Fry and flip it on the hot griddle (**fry & flip**).
- Scrunch it to make it fluffy (**knead**, quick, with both hands clapping in).
- Pour the dhal into the side bowl (**pour**).
- *Memory:* the mamak stall in town where Nenek and Atuk met. He ordered roti canai every day for a month just to talk to her.

**Ch 4: Nasi Lemak**
- Wash the rice by swirling it (**stir**, with no heat meter) and pour out the cloudy water (**pour**).
- Tie a pandan knot (**tie**).
- Pour in the santan up to the line (**pour**) and let it cook (**stir** with a heat meter, so it doesn't stick).
- Slice the shallots and chillies (**slice**).
- Pound the sambal in the lesung (**pound**).
- Fry the ikan bilis until golden (**fry & flip**, as a stir-and-watch variant).
- Slice the cucumber and halve the boiled egg (**slice**).
- Wrap it all in banana leaf (**plate**, then **wrap / fold**).
- *Memory:* Nenek woke at 4 a.m. to sell nasi lemak at the school gate and paid Mama's school fees with it.

**Ch 5: Rendang for Hari Raya.** The finale.
- Slice the lemongrass, shallots and ginger (**slice**).
- Pound the rempah (**pound**).
- Stir the rendang slowly and patiently as it darkens. This is the longest stir step, and the heat meter matters most here (**stir**).
- The family arrives, Mama hugs Nenek, and the cousins crowd the kitchen.
- Set out the feast. Every dish you learned goes on the table (**plate**: arrange the dishes on the long table).
- *Ending:* everyone eats together. Nenek gives you the recipe book. Its cover now reads *"Resepi Nenek, untuk cucu"* ("Nenek's recipes, for my grandchild"), and the last page is a new note in her handwriting, addressed to you.

### After finishing
The recipe book stays as the home of the story, with all 5 pages filled in, plus a **closing page** after them that holds Nenek's note to you. *(My call.)* Each chapter can be replayed. A small line on the cover shows your total stars (out of 15).

## Look and sound

- **Look:** warm daylight colours: wooden kitchen walls, a checked tablecloth, steam, soft shadows. Cooking steps show a close-up, top-down view of the board, pot or griddle, with your hands drawn simply. Memories are tinted sepia, like old photos.
- **Sound:** soft and homely: chopping, sizzling, bubbling, the thud of the pestle, pouring, chickens and birds in the background. These are new synthesised sounds added to `tool/make_sounds.py` (the builder decides the exact list). Success is a gentle chime, not a fanfare. Failure is a soft "aww" sound, never a buzzer.
- **Vibration:** light taps on each chop and pound, the same as the games.

## Structure (for the builder)

- `lib/cooking/`: its own folder, beside `lib/stories/`.
  - **Engine:** the story and chapter data (beats: talk, memory, cook, plate-up), a runner that steps through beats, and progress saving (current chapter and step, best stars per chapter).
  - **Moves:** one reusable Flame scene per move, each configured by data (the food, counts and strictness) and reporting a grade of 1–3 or "failed". Each move's grading logic sits in a pure-Dart class so it can be unit tested.
  - **UI:** the recipe book home, a chapter screen, a warm dialogue box and warm portraits, the memory cards and the plate-up screen.
  - **The story:** `nenek/`, with the script, the chapter data and the food drawings.
- **Home screen:** the tab switch goes from two-way to three-way. The saved tab setting is upgraded so existing players who were on the Mystery tab stay on it.

## Left to the builder

- Exact grade thresholds and difficulty tuning for each move.
- The open variants in the chapter list: the coconut roll (stir or plate), ikan bilis as a stir-and-watch fry, the scrunch done as a quick knead, and spread-thin with one finger or two.
- The exact dialogue and memory wording, keeping to the tone and story beats above.
- The list of new sounds and how they're made.
- How each food and hand is drawn, within the warm, bright style.
- Small layout details of the recipe book, chapter and cooking screens.
