# Mystery Stories: game flow and walkthrough

How the Mystery Stories section works, and how to solve **Case 1: The Frangipani House**, **Case 2: The Penthouse Fall** and **Case 3: The Night Train** from start to finish.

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

---

# Case 3: The Night Train

> **Spoilers** for Case 3 below.

The *Bintang Timur*, the overnight sleeper from KL Sentral to Padang Besar on the Thai border. At 11:40 pm the attendant finds retired judge **Datuk Rahim Othman** dead in Cabin 7. The door is still chained from the inside. You are **Inspector Tan Mei Ling**, on holiday in Cabin 3, and the killer is still on the train.

## What's different from Case 2

| | Case 2 | Case 3 |
|---|---|---|
| Feel | Grounded thriller | Locked-room thriller with **a killer who hunts you** |
| Searching rooms | Magnifying glass, lit rooms | **Torch** in dark carriages; magnifying glass in the lit dining car, pantry and platform |
| Shocks | Phone buzz, backup deleting, hooded figure | **Lights out**, a **note under your door**, **footsteps stopping at your door** |
| New puzzles | — | **The Timetable** (break a fake alibi) and **Lights Out** (sneak past the killer in the dark) |
| Phone | Seized phones | The same, plus **Nurul's chat closes** after she dies (no penalty) |
| Pressure | Ryan's 6 am flight | The train's stops: chapter cards count down to **Ipoh** and then **the border** |

## The train

Front to back: **C** (dining car, pantry) → **A** (first-class corridor: Cabin 3 is yours, 5 is Victor's, 6 is empty, 7 is the judge's) → **B** (open berths behind curtains) → **D** (staff compartment, then the luggage van).

## Your phone

- **Chats:** Dr. Wong (friendly), and the five suspects from Chapter 2. Chats are colour only: **no clue you need comes from a chat**.
- **Patience:** 3 dots per suspect, as in Case 2. Each suspect has **3 bad questions**, so asking all of them silences them, and every silence lowers your rating.
- **Nurul's chat** goes read-only once she is found dead in Chapter 4. That never counts against you.
- **Seized phone:** Nurul's (Chapter 4, after you unlock it in P8).

### Chat tips

| Contact | Good questions | Traps (cost patience) |
|---|---|---|
| Roslan | "When were we in the tunnel?", "Did you know the judge?", "Who carries staff keys?" | "What are you hiding?", "Your log could say anything.", "You could get into any cabin…" |
| Wei Jie | "What was your uncle like?", "Did you hear anything?", "How much do you owe?" (after his lie) | "Convenient.", "Did you kill him for the money?", "He said no, so you made sure." |
| Salmah | "Tell me about your son.", "Who saw you in the dining car?", "Did you know he'd be on this train?" | "That's a motive.", "A mother would do anything.", "You've waited years…" |
| Victor | "What were you doing in the tunnel?", "Why the Rosli Hassan case?", "Why this train?" (after his lie) | "Journalists will do anything…", "A dead judge sells papers.", "…for the scoop?" |
| Nurul | "Tell me about his tea.", "Where is your master key?", "Did you borrow Roslan's card?" (Ch 3) | "You were right outside his cabin.", "You found him. Very convenient." |

## Chapter flow

| # | Chapter (time) | Steps | Rooms | Goals | Shock |
|---|---|---|---|---|---|
| 1 | The Chain (11:50 pm) | Dialogue → Explore → Shock → Dialogue | Cabin 7, A corridor | P1, P2 | Lights out |
| 2 | The Passengers (12:30 am) | Dialogue → Explore → Puzzle → Dialogue | Dining car, A corridor, Carriage B | 7 clues, P3 → P4 | — |
| 3 | The Empty Cabin (1:10 am) | Dialogue → Explore ×3 → Shock → Dialogue | Cabin 6, A corridor, Cabin 3 | P5, prints, Roslan's line, P6, your notebook | Note under the door |
| 4 | Ipoh (1:35 am) | Dialogue → Explore ×3 → Shock → Dialogue | Pantry, Luggage van | Pantry note, P7, P8 + 3 phone items | Footsteps at your door |
| 5 | The Torn Notebook (2:55 am) | Dialogue → Explore ×2 → Dialogue | Pantry, Staff compartment | P9, jacket, badge, master key, P10, P11 | — |
| 6 | Lights Out (3:20 am) | Dialogue → Puzzle → Explore → Dialogue | Carriage B, Luggage van | P12, the guard's radio | — |
| 7 | The Border (6:00 am) | Dialogue → Accuse | Padang Besar platform | Name the killer | — |

## Walkthrough

**Chapter 1: The Chain** (Cabin 7)
- **P1 Cabin 7** (tap the middle of the cabin). Find 6 things: the **door chain** (on the frame, unbroken), the **tea cup** and the **empty pill bottle** by the bunk, the **connecting door** to Cabin 6 (left wall), the **navy wool** on its latch plate, and the **newspaper clipping** in his wallet (2009: Rosli Hassan jailed).
- **P2 The Judge's Briefcase** (under the bunk). The photo on the shelf says *"Aminah, 14·08"* → **1 4 0 8** → the anonymous letters ("You will answer for Rosli").
- Shock: the corridor lights die for three seconds.

**Chapter 2: The Passengers** (Dining car, then Carriage B)
- Dining car, tap all of: **Salmah's stub** (B14, stamped RWG), **Roslan's log** (on the counter), the **ticket punch** (learn: *a stamp shows the station where the ticket was punched*), **Nurul's order pad** (nephew in Cabin 7 at 10:50; "Cup changed. RH said…"), **Victor's stub** (A5, stamped TJM) and **Victor's notebook** (the Rosli Hassan case).
- Carriage B: **Wei Jie's ticket** in his berth curtain (B09, never punched).
- **P3 Who Was Where in the Tunnel?** (tap the passengers in the dining car):

  | Person | Place |
  |---|---|
  | Salmah | Dining car |
  | Victor | Cabin 5 |
  | Nurul | Carriage A corridor |
  | Wei Jie | Carriage B berth |
  | Roslan | Ticket rounds in B (his word only) |

- **P4 Catch the Lies:** Wei Jie's "I never went near Uncle's cabin" ← **Nurul's order pad**; Victor's "I've never met the judge" ← **Victor's notebook**.

**Chapter 3: The Empty Cabin** (Cabin 6, A corridor, Cabin 3)
- **P5 Cabin 6** (tap the middle of the cabin). Find 5: the **made bunk** (under the window), the **booking card** "R. HASSAN" (on the door), the **boot print** (floor, left), the **print on the connecting-door handle** (left wall), and the **brass dust** under its keyhole.
- A corridor: tap your **print cards** (on your case), **Roslan** by the vestibule ("I haven't set foot in it" → a lie), and the **door log** on the cupboard.
- **P6 Carriage A Door Log:** flag **"Cabin 6 check-in: none (booked: R. Hassan)"**, **23:16:04 Cabin 6 opened: STAFF-02** and **23:20:51 Cabin 6 opened: STAFF-02**.
- Roslan says STAFF-02 is his card and it went missing. In **Cabin 3**, tap **your notebook** to write it down.
- Shock: a note slides under your door: *"Get off at Ipoh, Inspector. Before it's you."*

**Chapter 4: Ipoh** (Pantry, Luggage van)
- Nurul texts: she saw who went into Cabin 6, and asks you to meet her at the pantry after Ipoh.
- Pantry: tap **Nurul's order pad** ("Gone to the van for milk — N.").
- **P7 In the Luggage Van:** move the torch until the buzzing is loudest, then tap the **floor at the bottom of the right-hand cages, near the corner** → Nurul is found. Her chat closes.
- **P8 Nurul's Phone** (on the floor, left): the charms make an **N** → **bottom left → middle left → top left → centre → bottom right → middle right → top right**.
- Open *Seized phones → Nurul's phone*: **Messages → Inspector Tan (draft)** ("It was the"), **Recently deleted → IMG_0415** (a torn navy sleeve going into Cabin 6 at 11:15) and **Recently deleted → Deleted 1:36 am**. All three are needed.
- Shock: back in Cabin 3, footsteps stop outside your door and the handle turns.

**Chapter 5: The Torn Notebook** (Pantry, Staff compartment)
- **P9 The Judge's Diary** (the pantry bin): a 3×3 jigsaw. Start with the corners. It reads *"…This year, the inspector. I know that face. Rosli's eyes."*
- Staff compartment, tap: the **spare jacket** (torn left cuff, same navy wool), the **badge** in the drawer (**ROSLAN BIN HASSAN**), and **Nurul's master key** beside it.
- **P10 The Timetable** (his logbook on the desk): pair each false entry with its proof.

  | False log entry | Disproved by |
  |---|---|
  | 11:12 pm · seat B14 | Salmah's stub (stamped RWG) **or** the Rawang row (10:40–10:45 pm) |
  | 11:18 pm · cabin A5 | Victor's stub (stamped TJM) **or** the Tanjung Malim row (11:30–11:33 pm) |
  | 11:25 pm · seat B09 | Wei Jie's ticket (never punched) |

  The 10:05 A3, 10:42 B20 and 11:36 B02 entries are true; leave them.
- **P11 The Door Print** (your kit, unlocked after P10): an **arch**, with a **ridge break**, **11 ridges** → **Roslan**.

**Chapter 6: Lights Out**
- **P12 Lights Out** (the hide puzzle). Tap a berth next to you to creep to it. Roslan's torch beam is the danger; he can't see behind him. Two routes work:
  - **Top row:** wait in the A-end corner until he has walked past the first berth. Follow behind him along the top row, one berth at a time, to the **toilet** at the far end (about 35 s in). Stay hidden while he faces the D door. **The moment he turns back down the aisle**, go to the open floor by the door, then through (about 61 s).
  - **Bottom row:** creep along the bottom row to **B06** and stay there while he goes to the D door, listens at the toilet and walks back past you. Once he's gone by, go to the **rack**, the open floor and out (about 74 s).
  - Never move while he listens for three beats at the toilet door. If you're caught, the puzzle restarts. Your hints stay used, but a catch doesn't count against your rating.
- Luggage van: tap the **guard's radio** to call the police to Padang Besar.

**Chapter 7: The Border**

Choose **Encik Roslan**, then any one from each slot:

| Slot | Accepted evidence |
|---|---|
| Motive | Newspaper clipping · Roslan's badge · The judge's diary · Anonymous letters |
| Means | STAFF-02 door log · The way in · The tea cup · Nurul's order pad |
| Opportunity | Roslan's faked log · Roslan's print on the door · Nurul's 11:15 photo |
| The Chain Explained | The way in · Navy wool · Roslan's spare jacket · STAFF-02 door log |

Nurul's master key is real evidence, but it proves who killed **her**, not the judge, so no slot accepts it.

## The truth (full spoiler)

In 2009 Judge Rahim jailed **Rosli Hassan** for a robbery he swore he didn't commit. Rosli died in prison. His older brother **Roslan Hassan** became the ticket inspector on this line, because the judge rides it north every year on the same date to visit his wife's grave. Roslan:
1. Booked **Cabin 6** under "R. Hassan" and ticked it "boarded". Nobody ever used it. He put the judge next door in Cabin 7.
2. Swapped the judge's tea cup ("RH said Datuk asked for his own mug") for one laced with the judge's own sleeping pills.
3. At **11:16 pm, in the Berkelah Tunnel**, opened Cabin 6 with his card **STAFF-02**, unlocked the connecting door with his staff key, and smothered the sleeping judge. His cuff snagged on the latch. He left at 11:20 and locked the connecting door behind him, so the chain on the main door was never touched.
4. Wrote **three fake ticket checks** into his log so he'd seem to be in Carriage B, and gave you the log himself.
5. Nurul had seen a torn navy sleeve go into Cabin 6 and photographed it. When she texted you, Roslan read it over her shoulder. He killed her in the luggage van at Ipoh, took her master key, and deleted the photo at 1:36 am.
6. Slid the warning note under your door, tried your handle in the tunnel, tore up the judge's diary, and hunted you through Carriage B when the lights went out at the signal stop.

## Case 3 rating

The same as Case 2. Getting caught in Lights Out never counts.

| Rating | How to earn it |
|---|---|
| **Sharp-eyed Detective** | 0 hints, 0 wrong accusations, and no suspect ever stopped talking |
| **Steady Investigator** | Up to 8 hints, and wrong accusations + silences ≤ 1 |
| **Lucky Guess** | Anything more |

Case 3 content lives in `lib/stories/cases/night_train/`; the two new puzzles are in `lib/stories/puzzles/timetable/` and `lib/stories/puzzles/hide/`.
