# Case 3: The Night Train — design

Date: 2026-11-24
Status: draft, waiting for approval
Builds on:
- `docs/superpowers/specs/2026-11-23-mystery-story-design.md` (the Mystery Stories engine and Case 1)
- `docs/superpowers/specs/2026-11-24-penthouse-fall-design.md` (Case 2: lens mode, the phone, per-case wording, new puzzle types)

## Intent

Add a third case to Mystery Stories: a **locked-room murder on an overnight sleeper train**. The feeling it's after is **suspense: being trapped with the killer.** There's nowhere to get off between stops, the killer knows you're hunting them, and as the night goes on they start hunting you.

Each case so far has had its own feel. Case 1 is folklore horror with jump scares. Case 2 is a grounded thriller against the clock. Case 3 is **grounded, slow-building dread**: notes under your door, the lights dying, a second death, and finally a scene where the killer searches a dark carriage for you and **can catch you**.

The case adds two reusable puzzle types: **Timetable** (break an alibi against a train timetable) and **Hide** (stay out of a moving torch beam).

## Goals

- **Case 3, *The Night Train*:** about 30–45 minutes, 7 chapters and 12 puzzles, ending in an accusation you have to earn. It's listed after Case 2.
- **Suspense that escalates chapter by chapter:**
  1. the corridor lights cut out;
  2. a warning note under your door;
  3. footsteps stopping outside your door in a tunnel;
  4. a second victim;
  5. the killer hunting you in the dark.
- **A Hide puzzle where you can be caught.** Getting caught plays a short shock and restarts the puzzle. You can always try again, so it never blocks progress.
- **A Timetable puzzle** that exposes the killer's faked alibi. It's the turning point of the case.
- **A twist:** the killer is the friendly ticket inspector who helps you all night.
- **The train as the clock:** chapter cards show the time and the next station, ending at the border at 6:00 a.m.
- **Reuse:** the torch, room search, the phone (chats with patience, plus a seized phone), fingerprint, log reader, logic grid, code lock, present, sound search and jigsaw.

## Non-goals

- A real-time timer for the whole case. The station clock is story pressure only. The Hide puzzle is the only timed part, and it restarts when you fail.
- Branching stories or several endings.
- Voice acting, music or image files. Everything is still drawn in code.
- Changing Case 1 or Case 2 content, wording or saves.
- A moving killer inside the normal explore rooms. The chase lives only in the Hide puzzle.

## Anti-goals

- **Anything supernatural.** The fear comes from a real person.
- **Gore.** Both deaths happen off-screen. The bodies are described briefly, never drawn.
- **Getting stuck.**
  - The Hide puzzle must be beatable by an ordinary player, with 3 hints whose last one gives the exact route.
  - Being caught never loses evidence.
  - The "torn notebook" moment is story only. **No evidence is removed.**
- **A Hide puzzle that's twitchy or random.** The killer's patrol is fixed and learnable. Watching and timing beat fast reflexes.
- **Giving the twist away early.** Roslan must look helpful until Chapter 5, and the early clues that point at him must also fit an innocent reading.
- Puzzles that don't move the case forward.

## Constraints

- Same stack and rules as Cases 1 and 2:
  - Flutter + Flame, with a 420×760 room world and 420×600 puzzles;
  - no image files, and sounds made by `tool/make_sounds.py`;
  - saving through `shared_preferences`;
  - exactly 3 hints per puzzle;
  - each shock plays once per playthrough and has a quiet version when shocks are off.
- Text is in English with natural Malaysian flavour (*Encik*, *Datuk*, *lah*, teh tarik, KTM-style announcements). The train and its company are fictional.
- Case data lives in `lib/stories/cases/night_train/`. The engine must not import the case.

## Approaches considered

**How close the killer gets** (decided in conversation):
- **Hunts you** — *chosen.* There's a second victim, threats that escalate, and a hide scene where you can be caught. This fits "trapped with the killer" best.
- **Threatens only.** Notes and lights, no second death and no chase. Less suspense.
- **Stays hidden.** A classic whodunit with atmosphere. The least suspense.

**How the hide scene is built:**
- **A. A new puzzle type, Hide** — *chosen.* Puzzles already handle hints, quitting and restarting, so being caught is a puzzle reset, and saving needs no change.
- **B. A new kind of story step with a moving killer in the room engine.** Rejected: a moving actor, collision and fail states inside `RoomGame`, plus save changes. It's much more work and could break Cases 1 and 2.
- **C. Dialogue choices** ("hide under the bunk / run"). Rejected: it reads like a menu and isn't frightening.

## The story

### Setup
- **The train:** the *Bintang Timur Express*, a fictional overnight sleeper from **KL Sentral to Padang Besar** on the Thai border. It leaves at 10:00 p.m. and arrives at 6:00 a.m.
- **The player:** **Inspector Tan Mei Ling** (from Case 2), off duty and going north for a few days' rest. She's in Cabin 3, Carriage A.
- **The murder:** at **11:40 p.m.**, attendant Nurul brings late tea to **Cabin 7**. The door is **chained from the inside**. When it's forced, retired judge **Datuk Rahim Othman** (64) is dead in his bunk. He was drugged with his own sleeping pills in his tea, then smothered. That's off-screen and described in one line.
- **Why Tan takes the case:** the next stop with police is hours away, and the conductor asks her to help. The killer is still on the train.

### The train

The carriages, from the front of the train to the back: **C → A → B → D**.

| Carriage | Rooms used |
|---|---|
| **C — dining car** (front) | tables, counter and a pantry behind it |
| **A — first-class sleeper** | corridor, Cabin 3 (yours), Cabin 5 (Victor), Cabin 6 (empty), Cabin 7 (the judge) |
| **B — second-class berths** | open berths with curtains. Wei Jie and Salmah sleep here. The hide scene happens here. |
| **D — staff compartment + luggage van** (back) | At the front of D is the **staff compartment** (Roslan's desk, jacket hooks, a key cabinet). Behind it are the parcels, the cages and the guard's radio. **The door from B leads straight into D.** |

To get from the staff compartment to Cabin 6, Roslan only has to walk through B and the B–A vestibule. He never passes the dining car.

Cabins 6 and 7 share a **connecting door**. It has **no bolt**, only a **staff-key lock** with a keyhole on each side. From the Cabin 7 side it's simply locked, and the handle won't move. Passengers assume it's sealed. Any staff key opens it from either side.

### The timetable

This is the fixed timetable for the whole case. The Timetable puzzle and the chapter cards use it.

| Stop / event | Time |
|---|---|
| KL Sentral, departs | 10:00 pm |
| Rawang, stopped | 10:40–10:45 pm |
| **Berkelah Tunnel** (fictional; the lights dim, it's loud) | **11:15–11:21 pm** |
| Tanjung Malim, stopped | 11:30–11:33 pm |
| Body found in Cabin 7 | 11:40 pm |
| Ipoh, stopped | 1:30–1:40 am |
| Taiping, stopped | 2:45–2:48 am |
| Signal stop near Gunung Semanggol (the lights are cut) | 3:20–3:50 am |
| Butterworth, stopped | 4:30–4:45 am |
| Alor Setar, stopped | 5:15–5:18 am |
| Padang Besar, arrives | 6:00 am |

### Suspects

| Suspect | Who | Why they look guilty | The truth |
|---|---|---|---|
| **Encik Roslan Hassan** (50) | The train's ticket inspector. Calm, helpful, he gives you his logs and a staff radio. | Nobody suspects him, and he's the one helping you. | **The killer.** |
| **Lim Wei Jie** (30) | The judge's nephew, in Carriage B. | He inherits everything, and was heard arguing with the judge at 10:50 pm. | He went to beg for money and left by 11:00. He was asleep in his berth during the tunnel. |
| **Puan Salmah** (58) | A retired teacher in Carriage B. | The judge sent her son to prison in 2015. She doesn't hide that she hated him. | She was in the dining car with Nurul during the tunnel. |
| **Victor Chan** (45) | A journalist in Carriage A, Cabin 5. | He's writing an exposé on the judge's old cases, and lied about knowing him. | He was chasing a story and was in the dining car during the tunnel. |
| **Nurul Izzati** (24) | The cabin attendant. She has a master key. | She found the body, and Roslan says his staff card went to her. | **The second victim.** She saw a staff jacket go into Cabin 6 and is killed before she can tell you. |

### What really happened
- **The motive.** In 2009 Datuk Rahim jailed **Rosli Hassan** for a robbery Rosli swore he didn't commit. Rosli died in prison in 2012. Roslan is his older brother. He took the inspector job on this line because the judge rides the *Bintang Timur* north every year on the same date, to visit his late wife's grave.
- **The setup.** Roslan booked **Cabin 6** under a made-up name, "R. Hassan", and the passenger never boarded. He put the judge in Cabin 7 next to it.
- **The murder.** At 10:50 pm he swapped the judge's tea for one with crushed sleeping pills, then let Nurul deliver it.
- **11:15 pm, in the Berkelah Tunnel.** The noise covers him. He goes into Cabin 6 with his staff card (STAFF-02), unlocks the connecting door with his staff key, and smothers the sleeping judge. At 11:20 he leaves the same way and locks the connecting door again. The main door's chain was never touched.
- **What he leaves behind.** Navy wool from his torn jacket cuff catches on the **latch plate** on the Cabin 7 side of the connecting door. His bare fingerprint is left on the **Cabin 6 handle** of the same door.
- **The fake alibi.** He wrote **three fake ticket-check entries** for 11:12–11:28 pm into his log, so he appears to be in Carriage B during the tunnel. Carriage B is asleep at that hour, so nobody can confirm it or deny it. The log lists **seat numbers, not names**, so in Ch 2 nobody sees that the seats belong to people who were somewhere else.
- **The cover story.** He tells Tan his staff card "went missing tonight" and suggests Nurul took it.
- **Nurul.** At 11:15 she was at the linen cupboard in the Carriage A corridor. She saw a navy staff sleeve go into Cabin 6 and snapped a photo without thinking. That's normal staff business, so she said nothing in Ch 2. After Roslan's "lost card" claim in Ch 3, she understands. She texts Tan to meet her after Ipoh, and Roslan reads the text over her shoulder. He kills her in the luggage van during the Ipoh stop, takes her phone, deletes the photo and drops the phone behind a cage.
- **Coming for Tan.** He searches her cabin and tears her notebook. Finally, once he realises she knows, he cuts the lights at the signal stop and hunts her.

### The clock
Chapter cards show the time and what's next on the line:

| Chapter | Card |
|---|---|
| 1 | 11:50 pm · *Next stop: Ipoh, 1:30* |
| 2 | 12:30 am · *Next stop: Ipoh, 1:30* |
| 3 | 1:10 am · *Ipoh in 20 minutes* |
| 4 | 1:35 am · *Stopped at Ipoh* |
| 5 | 2:55 am · *Leaving Taiping* |
| 6 | 3:20 am · *Signal stop, lights out* |
| 7 | 6:00 am · *Padang Besar, the border* |

### Chapters and puzzles
Each puzzle reveals evidence (**E**) or catches a lie (**L**).

**Ch 1 — The Chain** (11:50 pm, Carriage A corridor and Cabin 7)
- Dialogue: the forced door, the chain hanging intact, Roslan arriving calmly and asking Tan to help.
- **P1 Cabin 7 Search** (room search, torch; the cabin light is broken). Find 6 details:
  - the door chain, still fixed to the frame, unbroken;
  - the tea cup, with a bitter smell;
  - an empty sleeping-pill bottle;
  - the connecting door to Cabin 6, locked, with a staff-key keyhole. Tan: *"Passengers can't open this. Staff can."*
  - **a thread of navy wool caught on the door's latch plate;**
  - a **newspaper clipping** from 2009: *"Judge Rahim jails Rosli Hassan, 31, for armed robbery."*

  → **E** for each.
- **P2 The Judge's Briefcase** (code lock). The code is the date on his late wife's photo, which is in the cabin. Inside are three **anonymous letters**, each saying *"You will answer for Rosli."* → **E: someone on this line has been threatening him.**
- *Shock 1* (`lightsOut`, after P2): the corridor lights die for three seconds. When they come back, the door at the far end of the corridor is swinging.

**Ch 2 — The Passengers** (12:30 am, the dining car and Carriage B)
- Statements from all five about where they were during the tunnel (11:15–11:21). Roslan hands over **his ticket-check log** (times and seat numbers only): *"I was doing ticket rounds in Carriage B the whole time."*
- **Roslan teaches the stamp, helpfully, in his own words:** *"My punch stamps the code of the station we're at, so nobody can say they were checked when they weren't."* That line is what makes the P10 proofs fair. Tan's notebook records it as a fact: **"Ticket stamps show the station where the ticket was punched."**
- **Explore the dining car and Carriage B.** These clues are goals. Each stub shows a **seat number** and a **station stamp**.
  - **Salmah's ticket stub:** seat **B14**, stamped **RWG** (Rawang) → **E**;
  - **Victor's ticket stub:** cabin **A5**, stamped **TJM** (Tanjung Malim) → **E**;
  - **Wei Jie's ticket:** seat **B09**, not punched at all → **E**;
  - **Nurul's tea order pad** → **E**. It has two lines:
    - *"10:50 Cabin 7: nephew in there, voices raised. Left tea at door."*
    - *"Cup changed. RH said Datuk asked for his own mug."* That's innocent on its face: RH could be read as the passenger "R. Hassan".
  - **Victor's notebook:** "Rahim — Rosli Hassan case 2009 — was the witness paid?" → **E**.
- **P3 Who Was Where in the Tunnel?** (logic grid: 5 people × 5 places, one person per place, as the existing grid requires). The places are:
  - the dining car;
  - Cabin 5;
  - the Carriage A corridor;
  - a Carriage B berth;
  - "ticket rounds in Carriage B".

  The clues come from the statements.
  - The answer:
    - Salmah: the dining car, with the counter staff;
    - Victor: Cabin 5, typing, with headphones on;
    - Nurul: the Carriage A corridor, at the linen cupboard;
    - Wei Jie: asleep in his Carriage B berth (snoring, per his berth neighbour's statement);
    - Roslan: "ticket rounds in Carriage B".
  - Roslan's place rests only on his own word and log. Everyone else in B was asleep. The grid's closing note says so plainly, but in a neutral voice.
  - → **E: Salmah, Victor and Wei Jie cleared for the tunnel.** Nurul's place, right outside Cabin 6 and 7, makes her look worse. That's on purpose.
- **P4 Catch the Lies** (present evidence). Two false statements:
  - Wei Jie: *"I never went near Uncle's cabin tonight"* ← Nurul's order pad shows him at Cabin 7 at 10:50.
  - Victor: *"I've never met the judge"* ← his own notebook.
  - → **L: Wei Jie argued with the judge over money.** **L: Victor was investigating the Rosli case.** These are red herrings. Both come clean, and Victor's story of the Rosli case is what makes the clipping matter.
- **Chats open this chapter:** all five are contacts on Tan's phone, with patience as in Case 2. Roslan's chat is friendly in tone, and he's a suspect contact like the others.

**Ch 3 — The Empty Cabin** (1:10 am, Cabin 6 and Carriage A corridor)
- **P5 Cabin 6 Search** (room search, torch). Find 5 details:
  - the bunk, made and never slept in;
  - a booking card for **"R. Hassan"**, marked *"boarded"* in the inspector's tick;
  - a boot print on the floor by the connecting door;
  - **a clear fingerprint on the Cabin 6 handle of the connecting door.** Tan lifts it with her kit → **E: the print on the connecting door**;
  - fresh brass dust under the keyhole, where a key was recently turned.

  → **E** for each, and **E: someone went from Cabin 6 into Cabin 7 through the connecting door.**
- Dialogue after P5: Tan takes everyone's prints with her kit "to rule people out". Everyone agrees, Roslan first. Roslan: *"Nobody's been in Cabin 6 tonight. The passenger never showed. I haven't set foot in it."* → **L: Roslan says he never went into Cabin 6.** It's flat, believable, and recorded.
- **P6 Carriage A Door Log** (log reader). The new Carriage A cabins have keycard locks, and the conductor prints their log. Flag the 3 entries that don't fit:
  - Cabin 6 opened at **11:16 pm** with **STAFF-02**, although Cabin 6 had no passenger;
  - Cabin 6 opened again at **11:20 pm** with STAFF-02;
  - Cabin 6 check-in: **none**, although the booking card says "R. Hassan, boarded".

  → **E: card STAFF-02 opened the empty cabin during the tunnel.**
- Roslan's reaction, in dialogue: *"STAFF-02 is my card. It went missing tonight. I thought Nurul borrowed it."* → **L: Roslan says his card was lost.** It's a lie, but at this point it shifts suspicion to Nurul.
- *Shock 2* (`note`, when Tan returns to Cabin 3): a folded note slides under the door. *"Get off at Ipoh, Inspector. Before it's you."*

**Ch 4 — Ipoh** (1:35 am, stopped at Ipoh; the pantry and the luggage van)
- Incoming message from Nurul at the chapter start: *"Inspector, I saw who went into Cabin 6. Not a passenger. Meet me at the pantry after Ipoh. Don't tell anyone."*
- **Explore the pantry** (front of the train). Nurul isn't there. There's a half-poured teh tarik, and a note on the order pad: *"Gone to the van for milk — N."* Tan walks the whole train back to the luggage van.
- **P7 In the Luggage Van** (sound search, dark). A phone is buzzing somewhere among the parcels. Follow the sound to **Nurul's phone**, dropped behind a cage.
- Dialogue: Tan finds Nurul behind the parcels. She's dead. One line only, no detail. Victor arrives behind her, and says he saw **Wei Jie** heading towards the van a few minutes earlier. (That's true. Wei Jie went to smoke on the platform.)
- **P8 Nurul's Phone** (phone unlock, 3×3 pattern). The clue is her lock-screen photo, which shows a pattern in the pattern of her bracelet charms. Unlocking adds it to **Seized phones**. Searching it finds:
  - in Messages, an **unsent draft**: *"It was the"* → **E**;
  - a blurry **photo from 11:15 pm**, taken from the linen cupboard, of a navy staff-jacket sleeve going into Cabin 6, with a **torn cuff** → **E**. Both attendants and the inspector wear navy, so it doesn't name anyone yet.
  - the photo is found in **Recently deleted**, deleted at 1:36 am, after she went to the van. → **E: her killer had her phone and tried to delete the photo.**

  These clues are the chapter's goals.
- *Shock 3* (`footsteps`, after P8): back in Cabin 3 as the train enters a tunnel, slow footsteps come down the corridor and stop outside Tan's door. Her door handle turns slowly, once. Then the footsteps walk away.

**Ch 5 — The Torn Notebook** (2:55 am, Cabin 3, the pantry and the staff compartment)
- Dialogue: Tan's cabin has been searched and her notebook's pages are torn. **This is story only. The in-game notebook keeps every clue.** Tan: *"Whoever did this thinks I've written down something that scares them."*
- **P9 The Judge's Diary** (jigsaw). Torn diary pages are found in the pantry bin. Rebuilt, the last entry reads: *"Same train, same date, every year. This year, the inspector. I know that face. Rosli's eyes."* → **E: the judge recognised someone.**
- **Explore the staff compartment** (Roslan is "doing rounds"). These clues are goals:
  - Roslan's **spare jacket** on the hook: navy, with a **torn left cuff** that matches the wool → **E**;
  - his **staff badge** in the drawer: *"ROSLAN BIN HASSAN"* → **E**. This ties to the clipping: *Rosli Hassan*.
  - Nurul's **master key** in Roslan's drawer → **E**. It points to Nurul's death. It is **not** accepted evidence for the judge's murder, because Roslan only took it later.
- **P10 The Timetable** (timetable, the new puzzle). Check Roslan's ticket-check log against the train timetable, the ticket stubs and the stamp fact from Ch 2. Pair each false log entry with the fact that disproves it:
  - *"11:12 pm, seat B14, punched"* ← B14 is Salmah's stub, stamped RWG. The train was at Rawang 10:40–10:45, not at 11:12.
  - *"11:18 pm, cabin A5, punched"* ← A5 is Victor's stub, stamped TJM. Tanjung Malim was 11:30–11:33. (A5 is also in Carriage A, not "rounds in B".)
  - *"11:25 pm, seat B09, punched"* ← B09 is Wei Jie's ticket, which was never punched.

  The log also has a few **true** entries outside the tunnel, which fit the timetable and can't be paired.

  → **L: Roslan's log is faked. He has no alibi for the tunnel.**
- **P11 The Door Print** (fingerprint match). Compare the print Tan lifted from the Cabin 6 handle (P5) with the five prints she took in Ch 3. Dr. Wong talks her through the features by phone. The match is **Roslan**: an arch with a ridge break. Roslan said he had never set foot in Cabin 6. → **E: Roslan's print on the connecting door.**
- Dialogue: Tan radios the guard to stop the train. There's no answer. Then the train jerks to a halt.

**Ch 6 — Lights Out** (3:20 am, a signal stop in the dark; Carriage B and the luggage van)
- Dialogue: every light on the train dies. Over the staff radio, Roslan's calm voice: *"You should have got off at Ipoh, Inspector."*
- **P12 Hide** (the new puzzle). Get from your hiding place at the A end of the dark Carriage B to the door into Carriage D at the other end, where the guard's radio is. Roslan walks the aisle with a torch. If the beam catches you, there's a caught shock and the puzzle restarts. → **E: you reach the guard's radio.**
- **Explore the luggage van** (torch, short). The goal is the guard's radio. Tan calls the police: *"Padang Besar. Have officers on the platform."* → **E**.
- Dialogue: the lights come back on. Roslan is back at his post, punching tickets as if nothing happened. He doesn't know whether you got through. The train moves on.

**Ch 7 — The Border** (6:00 am, Padang Besar platform at dawn, police waiting)
- Confront everyone on the platform. Pick the killer and fill **Motive, Means, Opportunity and The Chain Explained**.
- A wrong accusation: the accused protests, the departure whistle blows, and you try again. It counts against the rating.
- The right accusation: Roslan stops pretending, and speaks quietly about his brother. It's not a rant. His confession covers Nurul too.
- The epilogue:
  - Victor's story reopens the Rosli case. It's left open whether Rosli was innocent.
  - Salmah sits with Tan on the platform.
  - A final quiet line about Nurul.

### The accusation (Case 3)

| Slot | Accepted evidence |
|---|---|
| Motive | the newspaper clipping, Roslan's badge ("bin Hassan"), the judge's diary, the anonymous letters |
| Means | the STAFF-02 door log, the connecting door entry (P5), the Cabin 7 tea cup + Nurul's order pad ("RH" changed the cup) |
| Opportunity | Roslan's faked log (P10), Roslan's print on the connecting door (P11), Nurul's 11:15 photo |
| The Chain Explained | the connecting door entry (P5), the wool on the latch + Roslan's torn cuff, the STAFF-02 door log |

The master key is supporting evidence for Nurul's death. The confession covers it, and it isn't needed in any slot.

- `accuseQuestion`: *"Who killed Datuk Rahim Othman?"*
- `accuseSlotTitles`: the 4th slot is *"The Chain Explained"*.
- `contentWarning`: *"Contains murder, a killer who hunts you, and sudden shocks."*
- `shockLabel`: *"Sudden shocks"*.

### Rating
The same rules as Case 2: hints used, wrong accusations and times a suspect went silent. **Being caught in the Hide puzzle does not count.** The puzzle is already punishing enough, and the scene should scare you, not cost you your rating.

| Rating | How to earn it (Case 3) |
|---|---|
| Sharp-eyed Detective | 0 hints, 0 wrong accusations, 0 times silenced |
| Steady Investigator | up to 8 hints, and at most 1 wrong accusation or silence in total |
| Lucky Guess | anything more |

## The phone in this case

It reuses the Case 2 phone system, with **one small engine addition** (a contact that closes).

| Contact | Type | When they appear |
|---|---|---|
| Dr. Wong (forensics, by phone from KL) | friendly | Ch 1 |
| Roslan, Wei Jie, Salmah, Victor, Nurul | suspect | Ch 2 |

- **Incoming messages:**
  - Nurul's "meet me" text at the start of Ch 4, into her existing chat;
  - Dr. Wong's message before P11 (*"Send me the lifts. I'll talk you through the features."*).
- **Seized phones:** Nurul's phone, after P8.
- **Chat clues:** there are no needed clues in chats. Chats add colour and optional tells (for example, Roslan's suspiciously exact memory of the tunnel times). **The no-dead-ends rule from Case 2 applies.**
- **A closed contact (new and reusable):**
  - `Contact` gains an optional `closedBy` trigger (here: the Ch 4 dialogue step where Nurul is found).
  - Once closed, the chat is read-only. Its history stays, the patience dots are hidden, and questions she was never asked are **hidden**, not shown greyed out.
  - A close is **not** a silence. It doesn't count against the rating, and new evidence about her never reopens it.
  - The case check must make sure that **no needed evidence comes from a question that can only be asked after the contact closes**, and that a closed contact never has a needed clue it hasn't already given.

## Building it

### Engine changes (reusable)
- **New puzzle type: Timetable** (`PuzzleType.timetable`).
  - **What's on screen:** the timetable as a strip running down the left (stops and times), the log entries on the right as cards, and evidence chips (ticket stubs and other facts) below.
  - **Playing it:** pair a log entry with the timetable row or evidence chip that disproves it. Tap the entry, then the proof.
  - **Checking:** it's solved when every false entry is paired with an accepted proof. True entries can't be paired; trying says *"That one fits the timetable."* A wrong proof says *"That doesn't disprove it."* There's no penalty.
  - **Config:**
    - the timetable rows (label, start, end);
    - the log entries (text, true or false);
    - the evidence chips;
    - for each false entry, the set of accepted proofs.
  - **Logic:** a pure-Dart class with tests.
- **New puzzle type: Hide** (`PuzzleType.hide`).
  - **The scene:** a dark carriage seen from above (420×600). An aisle runs down the middle, with berths on both sides.
  - **Moving:** **hiding spots** are nodes on a graph (about 8–10, such as under a berth, behind a curtain, the luggage rack or the toilet), plus a start and an exit. Tap a neighbouring spot to move there. A move takes a fixed time (about 0.8 s) along the path between the spots.
  - **The killer:** Roslan follows a **fixed, looping patrol**: walk, pause, turn, and a "listen" stop at set points. He carries a torch cone of about 60° and 180 px.
  - **Being seen:**
    - You're **safe** while inside a hiding spot.
    - You're **exposed** while moving, and at a few spots marked as exposed (in the aisle).
    - You're caught if any exposed position of yours is inside the cone.
  - **Caught:** the beam swings onto you and the screen flashes white with a sting. This shock is drawn inside the puzzle, with a quiet version that just says *"He found you."* Then the puzzle resets to the start. Hints used are kept.
  - **The exit:** reaching it solves the puzzle.
  - **Fairness:**
    - The patrol is deterministic, and the train's rumble pulses on a fixed beat that the hints point to.
    - A full run takes about 60–90 seconds.
    - There must be at least two safe routes.
  - **Hints:**
    1. *"Watch his torch, not him. Move only when the beam points away."*
    2. *"He stops at the toilet door and listens for three beats. Don't move then."*
    3. The exact route and when to move, step by step.
  - **Config:**
    - the spots (position, exposed or not);
    - the edges;
    - the patrol (a list of waypoints with walk and pause times);
    - the cone;
    - the move time;
    - the start and exit.
  - **Logic:** a pure-Dart class: a `tick(dt)` function, a `moveTo(spot)` function, the patrol position and heading at any time, and a cone check. Tests replay a fixed move schedule.
  - **The shocks switch:** puzzles don't know the switch today. The Hide game needs a `shocksOn` flag passed in when the puzzle opens.
- **New shock drawings:** new `ScareKind` values, each with a drawn overlay, a sting and a `quietText`:
  - `lightsOut`: the screen goes black, a faint figure is in the doorway, and the lights come back;
  - `note`: a folded note slides under a door and unfolds;
  - `footsteps`: Tan's cabin door seen from inside, with a shadow under the gap as steps stop outside, and the handle turning slowly.
- **New sounds** in `make_sounds.py`:
  - a train rumble (a loop, the ambience for this case);
  - a tunnel roar;
  - slow footsteps on a carriage floor, and a door handle turning;
  - paper sliding;
  - the power cutting out (a clunk, then the hum dying);
  - a station chime;
  - radio static;
  - a whistle;
  - a torch click.
- **Case check:**
  - Timetable and Hide configs are validated: ids exist, and every false entry has a proof.
  - The Hide graph is connected from start to exit.
  - A suspect whose chat closes for story reasons has no needed clue in it after the close.

### Case content
The case goes in `lib/stories/cases/night_train/`, with the same file layout as Case 2: case, rooms, art, puzzles, script and phone.

| Room | Notes |
|---|---|
| `a_corridor` | Carriage A corridor, cabin doors 3–8 |
| `cabin_3` | yours (the note shock) |
| `cabin_6` | the empty cabin |
| `cabin_7` | the judge's cabin (the light is broken; torch) |
| `carriage_b` | berths with curtains |
| `dining_car` | |
| `pantry` | |
| `staff_compartment` | |
| `luggage_van` | dark; torch |
| `platform_padang_besar` | the accusation backdrop at dawn |

Every room uses the **torch** (the train at night) except `dining_car`, `pantry` and the platform, which are lit. The lit rooms use the lens, the same as Case 2.

The case is registered after Case 2 in `story_registry.dart`.

### Testing
The same standard as Cases 1 and 2:
- **Timetable logic tests:**
  - each false entry is solvable only with its accepted proofs;
  - true entries can't be flagged;
  - the solve state is correct.
- **Hide logic tests:**
  - the patrol position is deterministic at a given time;
  - the cone check is correct at its edges;
  - moving while lit is caught;
  - waiting in a safe spot is never caught;
  - **at least two scripted move schedules reach the exit**;
  - a reset returns to the start with the patrol at time 0.
- **A case check:** `validateCase` passes, and a scripted play-through with the intended answers reaches the good ending. That includes the Hide puzzle, solved by its logic.
- **A drawing test** for every new room, puzzle and shock.
- **Regression:** all Case 1 and Case 2 tests pass, and their wording and saves are unchanged.
- **Phone:** a play-through where every living suspect is silenced at least once still reaches the good ending, and Nurul's chat closing doesn't break the case check.

### Order of work (suggested)
1. The Timetable puzzle: logic, then the game.
2. The Hide puzzle: logic, then the game, including the caught shock and the `shocksOn` flag.
3. The new shock drawings and sounds.
4. Chapters 1–3.
5. Chapters 4–5.
6. Chapters 6–7: the hide scene, the accusation and the ending.
7. Rendered-image check, playtest the Hide timing, polish.

## Left to the builder
- The full dialogue, written from this outline. Short, tense lines. Roslan stays warm and helpful until Ch 5. No gore.
- The exact look of each carriage and the fingerprint drawings, as long as the features are clearly comparable.
- Exact puzzle values, as long as each is solvable from the game's own clues:
  - the briefcase code;
  - Nurul's pattern;
  - the logic-grid clues;
  - the Hide graph and patrol timings, **tuned by playtest** so a first-time player gets through in a few tries.
- The wording of the hints, and the length of the epilogue.
- The chat scripts: about 4–6 questions per suspect, with at least one tempting bad question each.

## Calls I made (please check)
1. **The killer is Encik Roslan Hassan**, the ticket inspector. He's the brother of a man the judge jailed, who died in prison.
2. **The player is Inspector Tan Mei Ling again,** off duty on the train.
3. **The locked room is solved by the connecting door from an empty Cabin 6,** with a staff card and key, during the noisy Berkelah Tunnel.
4. **The second victim is Nurul,** the attendant, killed off-screen during the Ipoh stop.
5. **The torn notebook is story only.** No evidence is ever removed.
6. **Being caught in the Hide puzzle restarts it** and **doesn't count against the rating.**
7. **The Hide shock is drawn inside the puzzle**, because puzzles can't trigger story scares mid-play. It follows the shocks switch through a new `shocksOn` flag.
8. **Roslan's "lost card" claim points the player at Nurul in Ch 3,** to keep the twist hidden until Ch 5.
9. **The timetable, stations and train are fictional or lightly fictional**, though the stops are real places on the line.
10. **The phone is reused, plus a "closed contact"** for Nurul. Closing isn't a silence, and her unasked questions are hidden.
11. **Torch in the dark carriages, lens in the lit ones.**
12. **The connecting door has no bolt, only a staff-key lock** on both sides. The wool is on the Cabin 7 latch plate, and the print is on the Cabin 6 handle.
13. **Carriage order C → A → B → D,** with the staff compartment at the front of D. Roslan reaches Cabin 6 without passing the dining car, and the Hide scene runs from B into D.
14. **Roslan himself explains what the ticket stamp means** in Ch 2, so P10 is fair. His log lists seat numbers, so nobody catches it early.
15. **Nurul was at the Carriage A linen cupboard in the tunnel.** That's how she took the photo, and it makes her look guilty for a while.
16. **Shock 3 is footsteps stopping outside Tan's door and the handle turning,** not footsteps on the roof. That keeps it grounded.
17. **The master key isn't accusation evidence for the judge's murder,** only supporting evidence for Nurul's death.
18. **I dropped the "Last warning" text.** The torn notebook already does that job.
