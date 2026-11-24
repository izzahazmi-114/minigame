# Mystery Stories: game flow and walkthrough

How the Mystery Stories section works, and how to solve **Case 1: The Frangipani House** and **Case 2: The Penthouse Fall** from start to finish.

> **Spoilers.** This document gives away the killer and every puzzle answer.

---

## 1. Screen flow

```mermaid
flowchart TD
    A[Home screen] -->|switch: Mystery Stories| B[Case list]
    B -->|tap a case| C[Case intro<br/>content warning · jump-scare switch]
    C -->|Start case / Continue / Start again| D[Case screen]
    D --> E{Current step}
    E -->|Dialogue| F[Text boxes, tap to continue]
    E -->|Explore| G[Dark room, torch, clues, doors]
    E -->|Puzzle| H[Puzzle screen<br/>3 hints · Exit]
    E -->|Scare| I[Jump scare<br/>or quiet text]
    E -->|Accuse| J[Accusation screen]
    G -->|tap a clue with a puzzle| H
    G -->|tap a clue with a scare| I
    H -->|solved| E
    I --> E
    F --> E
    J -->|wrong| J
    J -->|right| K[Confession · Epilogue · Rating]
    K --> B
```

- **Case list:** shows each case as *New case*, *Chapter x of 7* or *Solved*, plus a locked "More cases coming…" card.
- **Case intro:** shows the warning *"Contains murder, horror themes and jump scares."* and the **Jump scares on/off** switch, which is on by default.
- **Case screen top bar:** back button, room name, current objective, 📓 notebook, and a ⋮ menu (Jump scares on/off, Restart case, Back to cases).
- **Saving:** progress saves automatically after every clue, puzzle and chapter. *Continue* picks up where you left off.

### Controls

| Action | How |
|---|---|
| Move the torch | Drag anywhere |
| Inspect something | Get it inside the torch beam, then tap it. A tap outside the beam just moves the torch there. |
| Change room | Tap a door label (› Kitchen, › Garden…). Doors that aren't open yet say "not now". |
| Open the notebook | 📓 at the top right |
| Get a hint | 💡 Hint on a puzzle screen. There are 3 per puzzle, and the last one is the answer. |
| Leave a puzzle | ✕ at the top left. Hints used are kept. |

---

## 2. Chapter flow

Each chapter is a fixed list of steps. An **Explore** step ends as soon as all of its goals are done.

| # | Chapter | Steps | Explore rooms | Goals to finish | Scare |
|---|---|---|---|---|---|
| 1 | The Storm | Dialogue → Explore → Scare → Dialogue | Foyer, Dining room, Kitchen, Fuse cupboard | P1 | Face at the window |
| 2 | The Body | Dialogue → Explore → Dialogue | Bedroom, Foyer, Kitchen | P2, P3 | — |
| 3 | The Study | Dialogue → Explore → Scare → Dialogue | Study, Foyer | P4, P5 | Figure in the mirror |
| 4 | The Questions | Dialogue → Explore → Puzzle → Dialogue | Drawing room, Foyer | P6 + key log clue, then P7 | — |
| 5 | The Banyan Tree | Dialogue → Explore → Scare → Dialogue → Explore | Garden, Foyer | P8, P9, then the wig & pulley clue | Pontianak drops from the tree |
| 6 | The Ashes | Dialogue → Explore → Dialogue | Drawing room, Foyer, Guest wing | P10, P11, P12 | Whisper (guest-wing light switch, optional) |
| 7 | The Accusation | Dialogue → Accuse | — | Name the killer with proof | — |

### Map of Villa Kemboja

```mermaid
flowchart LR
    Foyer --- Dining[Dining room]
    Foyer --- Kitchen --- Fuse[Fuse cupboard]
    Foyer --- Bedroom[Master bedroom]
    Foyer --- Study
    Foyer --- Drawing[Drawing room]
    Foyer --- Guest[Guest wing]
    Foyer --- Garden
```

The foyer is the hub. Every other room connects back to it, except the fuse cupboard, which is reached through the kitchen.

---

## 3. Walkthrough

### Chapter 1: The Storm

**P1 Fuse Board.** Go Foyer → Kitchen → Fuse cupboard, then tap the fuse box.

| Circuit | Needs |
|---|---|
| Dapur (kitchen) | 1 up, 2 down |
| Dewan (hall) | 2 down, 3 up |
| Bilik bacaan (study) | 3 up, 4 up |
| Tingkat atas (upstairs) | 4 up, 5 down |

**Answer:** 1 UP · 2 DOWN · 3 UP · 4 UP · 5 DOWN

### Chapter 2: The Body

**P2 Crime Scene.** In the bedroom, tap the bed, then find the 6 things that don't fit:

1. Petals on the floor by the window (bottom right)
2. Hair on the pillow (top left of the bed)
3. Scratches on his neck (middle of the bed)
4. The cup on the bedside table
5. The clock on the bedside table, next to the cup
6. The window sill (the bottom edge of the open window)

**P3 Herbal Drink.** Go Foyer → Kitchen and tap the tray at the bottom right. It's locked until you've found the cup in P2.

**Answer:** *A crushed tablet*. It's the only thing that's bitter and didn't dissolve.

### Chapter 3: The Study

**P4 Harun's Safe.** Tap the safe at the bottom right of the study.

The clues are on the walls: his father's portrait reads *1902 – 19**61***, and the wedding photo reads *19**84***.

**Answer:** 6 1 8 4

**P5 Diary Code.** Tap the red book on the desk. It opens only after the safe.

The motto over the door says *TIGA*, which means three.

**Answer:** turn the wheel to **3**, then tap *That reads right*.

### Chapter 4: The Questions

**P6 Who Was Where at 11:45?** In the drawing room, tap the chairs. Tap a box once for ✗ and twice for ✓.

| Person | Place |
|---|---|
| Rohana | East bedroom |
| Adam | Garden gate |
| Mak Som | Kitchen |
| Farid | Estate office |
| Dr. Lim | Guest wing |

Also tap the **key log** on the mantelpiece, above the fireplace. It's a goal for this chapter.

**P7 Catch the Lies.** This opens by itself. Tap a statement, then the evidence that proves it false.

| Statement | Evidence |
|---|---|
| Farid: "I know nothing about any land sale." | Estate key log |
| Mak Som: "Nobody touched Tan Sri's drink but me." | Sedative in the drink |

### Chapter 5: The Banyan Tree

**P8 Footprints.** In the garden, tap the muddy path in the middle.

| Trail | Shoes |
|---|---|
| Trail A (to the gate, zig-zag treads) | Adam's rubber boots |
| Trail B (to Harun's window, nail dent) | Dr. Lim's leather shoes |
| Trail C (flat, no heel) | Mak Som's selipar |

**P9 The Laugh.** In the garden, tap the banyan trunk. Move the torch into the branches, just above the top of the trunk and a little to the right. The red ring and bar get stronger as you get close. Tap where it's loudest.

After the scare, tap the **branches** at the top of the tree to find the wig and pulley. This finishes the chapter.

### Chapter 6: The Ashes

**P10 Burned Letter.** In the drawing room, tap the fireplace. Drag each scrap onto the page; it snaps in when it's close to its own spot. Start with the corners.

Next, go Foyer → **Guest wing** and tap the **prescription pad** on the desk first. P11 and P12 stay locked until you have it.

**P11 The Signature.** Tap the folder on the desk. On the bottom signature, tap the 4 places where a smooth curve has become a sharp **V**: the first loop, the second loop, the middle of the name, and the end of the tail.

**P12 The Doctor's Bag.** Tap the black bag at the bottom left. His registration number on the pad is 40**726**.

**Answer:** 7 2 6

### Chapter 7: The Accusation

Choose **Dr. Lim Wei Ming**, then fill each slot with any one of the accepted pieces of evidence:

| Slot | Accepted evidence |
|---|---|
| Motive | The forged signature · The burned letter · The diary entry |
| Means | Sedative bottle · Sedative in the drink |
| Opportunity | Leather-sole prints · Dr. Lim's "sound sleep" |
| The Ghost Explained | Cassette recorder · Wig and pulley · Cassette case |

- **Wrong suspect:** that suspect protests, then you try again.
- **Right suspect, wrong evidence:** Dr. Lim scoffs, then you try again.

Both count as a wrong accusation.

---

## 4. The truth (full spoiler)

Dr. Lim forged Harun's signature to sell estate land. Harun found out and planned to expose him at breakfast. That night Lim:

1. Drugged Harun's herbal drink with a sedative from his bag.
2. Pulled the main fuse at 11:40.
3. Played a slowed-down tape of laughter from the banyan tree.
4. Killed the sleeping Harun, then staged the "pontianak": petals, wig hair, scratches made after death, and the open window.
5. Burned Harun's letter to his lawyer.

The four innocent suspects are each cleared by a puzzle:

| Suspect | Cleared by |
|---|---|
| Rohana | The timeline (P6) |
| Adam | The footprints (P8) |
| Mak Som | The footprints (P8) |
| Farid | The lie he admits to in Chapter 4 (P7) |

---

## 5. Detective rating

| Rating | How to earn it |
|---|---|
| **Sharp-eyed Detective** | 0 hints and 0 wrong accusations |
| **Steady Investigator** | Up to 8 hints and at most 1 wrong accusation |
| **Lucky Guess** | Anything more |

---

## 6. Where things live in the code

| What | File |
|---|---|
| Case data (suspects, evidence, chapters, accusation) | `lib/stories/cases/frangipani/frangipani_case.dart` |
| Rooms and clues | `lib/stories/cases/frangipani/frangipani_rooms.dart` |
| Room drawings | `lib/stories/cases/frangipani/frangipani_art.dart` |
| Puzzles and hints | `lib/stories/cases/frangipani/frangipani_puzzles.dart` |
| Dialogue | `lib/stories/cases/frangipani/frangipani_script.dart` |
| Story engine (steps, saving, rating) | `lib/stories/engine/` |
| Screens (intro, case, notebook, scares, accusation) | `lib/stories/ui/` |
| Puzzle types (reusable by future cases) | `lib/stories/puzzles/` |

To add a new case, write a new folder under `lib/stories/cases/` and add it to `lib/stories/story_registry.dart`.

---

# Case 2: The Penthouse Fall

> **Spoilers** for Case 2 below.

Kuala Lumpur, tonight. PayLah founder **Danial Hakim** falls from his 30th-floor balcony during a 10-second blackout at 11:58 pm. The police call it suicide, because the balcony door was locked from the inside. You are **Inspector Tan Mei Ling**.

## What's different from Case 1

| | Case 1 | Case 2 |
|---|---|---|
| Feel | Horror (pontianak) | Grounded thriller: no ghosts |
| Searching rooms | Torch in the dark | **Magnifying glass** in lit rooms |
| Shocks | "Jump scares" | "**Sudden shocks**" (phone buzz, backup deleting, hooded figure on CCTV) |
| Phone | — | **Your phone** (📱 button next to the notebook) and **seized phones** |
| Pressure | — | Ryan's **6:00 am flight**: chapter cards count down |
| Rating also counts | hints, wrong accusations | hints, wrong accusations, **times a suspect stopped talking** |

## Your phone

- **Chats:** Aisyah and Dr. Wong (friendly), the five suspects (after Chapter 2), and an Unknown number (Chapter 4). Pick a question to ask; new questions appear when you find evidence that gives you a reason to ask.
- **Patience:** each suspect has **3 dots**. A bad question (accusing without proof, needling them) costs a dot. At **0** they say *"Talk to my lawyer, Inspector."* and stop replying. Finding **new evidence about them** reopens the chat at 1 dot. Every silence lowers your rating.
- **Seized phones:** Danial's (after Puzzle 5) and Priya's (PIN **2207**, which she gives you in Chapter 5). Search Messages, Calls, Gallery, Recently deleted, Location and Smart-home. Clues hide among normal items.
- **Photos** shows your evidence; **Notes** shows the case so far. A 🔴 badge means unread messages.

### Chat tips

| Contact | Good questions (they give clues) | Traps (cost patience) |
|---|---|---|
| Sofia | *"Did you take photos tonight?"* (after the lipstick glass) → **the 11:57 photo** of Priya's phone on the charger | "Did you push him?", "Jealous ex…", "Where were you REALLY…" |
| Priya | *"Who manages Danial's smart-home?"*; *"I need to look inside your phone."* (Ch 5) → **PIN 2207** | "Convenient, no?", "Assistants know…", "In love with him?" |
| Faiz | *"Why was camera 30-C off?"*; *"RM 2,000 from Lion Gate. Explain."* | "Who paid you?", "You saw it.", "You'll lose your job" |
| Kamal | *"Show me where your money went."* (after the bank statement) → **his transfer slip** | "You threatened him…", "Revenge…", "Rich men…" |
| Ryan | *"You called Danial at 11:56. Why?"*, *"Where is your other cufflink?"*, *"Who owns Lion Gate Ventures?"* → he slips: *"…nothing to do with London"* | "Did you kill your partner?", "Must hurt.", "Your story has holes." |

## Chapter flow

| # | Chapter (time) | Steps | Rooms | Goals | Shock |
|---|---|---|---|---|---|
| 1 | The Balcony (12:20 am) | Dialogue → Explore | Living room, Balcony | P1, P2 | — |
| 2 | The Party (1:00 am) | Dialogue → Explore → Puzzle → Dialogue | Living room | tablet, Sofia's photo, Ryan's cuff, P3 → P4 | — |
| 3 | The Phone (1:50 am) | Dialogue → Explore → Shock → Dialogue | Study, Living room | P5, lawyer message, Ryan's call, P6 | Backup deleting |
| 4 | The Building (2:40 am) | Dialogue → Explore → Shock → Shock → Dialogue | Security office, Lift lobby | P7, P8 | "Stop digging" + hooded figure |
| 5 | The Money (3:30 am) | Dialogue → Explore → Dialogue | Basement | P9, P10, Kamal's slip, Priya's smart-home | — |
| 6 | The Board (4:30 am) | Dialogue → Explore → Shock → Dialogue | Incident room | P11, P12 | "Ryan's car just left" |
| 7 | The Gate (5:20 am, KLIA) | Dialogue → Accuse | — | Name the killer | — |

## Walkthrough

**Chapter 1: The Balcony**
- **P1 The Balcony** (Balcony → the taped-off scene). Find 6 things: the **lipstick glass** (side table), **Danial's broken phone** (floor), **scuffs** on the rail's top bar, the **print** on the glass rail, the **smart-lock panel** by the door ("LOCKED by app 23:58:20"), and the **cufflink** under the planter.
- **P2 The Print on the Rail** (tap the rail). Compare with Danial's four prints → none has the **scar** → press **"Someone else's print"**.

**Chapter 2: The Party** (Living room)
- Tap **Faiz's tablet** by the door (camera 30-C off 23:45–00:10) and **Ryan's sleeve** at the bar (missing cufflink).
- In your phone, ask **Sofia "Did you take photos tonight?"** → the 11:57 photo.
- **P3 Who Was Where at 11:58?** (tap the guests on the sofa):

  | Person | Place |
  |---|---|
  | Sofia | Lift lobby |
  | Kamal | Bar |
  | Priya | Kitchen |
  | Faiz | Security office |
  | Ryan | Study (no witness) |

- **P4 Catch the Lies:** Faiz's "All the cameras were on" ← **Camera 30-C off**; Priya's "My phone never left my hand" ← **Sofia's 11:57 photo**.

**Chapter 3: The Phone** (Study)
- **P5 Danial's Phone** (the phone on the desk): **top left → top middle → top right → centre → bottom left**.
- Open *Seized phones → Danial's phone*: **Messages → Encik Hafiz (lawyer)** and **Calls → Ryan Lee 23:56** (both needed). Recently deleted has the Lion Gate invoice.
- **P6 The Shredder** (the shredder bin): drag the strips into place, starting with the corners.

**Chapter 4: The Building** (Security office)
- **P7 The Logs** (the monitor wall): flag **23:45:10 camera OFF**, **23:58:02 "Blackout" from Priya's iPhone**, **23:58:20 balcony LOCKED from Priya's iPhone**.
- **P8 The Edited Log** (the printout): tap the 4 changed lines: the camera (ON/OFF), the door time (23:50 vs 23:58:20), the "power dip", and "Edited by: admin R.LEE".

**Chapter 5: The Money** (Basement)
- **P9 Faiz's Locker:** his staff number on the badge (security office): **3 0 7 1**.
- **P10 The Print on Priya's Phone** (Dr. Wong's kit): **Ryan** (a whorl, a scar, 12 ridges, the same as the rail).
- In your phone: **Kamal "Show me where your money went."** → his transfer slip. **Priya "I need to look inside your phone."** → PIN 2207 → *Seized phones → Priya's phone → Smart-home* (needed).

**Chapter 6: The Board** (Incident room)
- **P11 Who Owns Lion Gate?** (the email printout): the launch poster says **7 March** → turn the wheel to **7**.
- Optional: ask **Ryan "Who owns Lion Gate Ventures?"** → his London slip.
- **P12 The Evidence Board:**

  | Clue | Pin to |
  |---|---|
  | Broken cufflink, Open shirt cuff, Company registration, Print on Priya's phone | Ryan Lee |
  | Lipstick glass | Sofia Rahman |
  | Camera 30-C off | Faiz Ismail |
  | RM 2,000 envelope, RM 4m bank transfers | Lion Gate Ventures |

**Chapter 7: The Gate**

Choose **Ryan Lee**, then any one from each slot:

| Slot | Accepted evidence |
|---|---|
| Motive | Message to his lawyer · Shredded bank statement · Lion Gate belongs to Ryan |
| Means | Blackout command · Priya's smart-home app · Ryan's print |
| Opportunity | Ryan's "study call" · Ryan's print · Ryan's open cuff |
| The Locked Door Explained | Lock command · Edited security log |

## The truth (full spoiler)

Ryan Lee, PayLah's co-founder, moved RM 4 million of investors' money (Kamal's included) into his own shell company, **Lion Gate Ventures**. Danial found out and planned to go to the police after the party. Ryan:
1. Paid Faiz RM 2,000 to switch off camera 30-C at 11:45.
2. Took Priya's phone off the study charger and signed into the smart-home as admin.
3. Followed Danial onto the balcony from the study, ran "Blackout" at 11:58:02, and pushed him in the dark.
4. Locked the balcony door from the app at 11:58:20, so it looked like Danial was alone.
5. Edited the security log, wiped Danial's cloud backup remotely, texted "Stop digging", and headed for a 6 am flight to London.

## Case 2 rating

| Rating | How to earn it |
|---|---|
| **Sharp-eyed Detective** | 0 hints, 0 wrong accusations, and no suspect ever stopped talking |
| **Steady Investigator** | Up to 8 hints, and wrong accusations + silences ≤ 1 |
| **Lucky Guess** | Anything more |

Case 2 content lives in `lib/stories/cases/penthouse/`; the phone screens are in `lib/stories/ui/phone/`.
