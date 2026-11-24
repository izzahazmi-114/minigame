# Case 2: The Penthouse Fall — design

Date: 2026-11-24
Status: draft, waiting for approval
Builds on: `docs/superpowers/specs/2026-11-23-mystery-story-design.md` (Mystery Stories engine and Case 1)

## Intent

Add a second case to Mystery Stories: a **grounded crime-scene thriller** set in modern Kuala Lumpur. There are no ghosts. A tech founder falls from his penthouse balcony, the police call it suicide, and the player proves it was murder by **working the evidence**: fingerprints, CCTV, phone records and a smart-home log.

It should feel clearly different from the haunted mansion. The pressure comes from a **ticking clock**, threats and evidence vanishing, not from jump scares. The forensic puzzles feel modern and new.

The case extends the engine with **puzzle types and features that future cases can reuse**: a magnifying-glass search, an evidence board, a phone unlock, a log reader and fingerprint matching.

It also adds a **smartphone**, which becomes a big part of how this case plays:
- **The detective's own phone:** chat with people to dig out clues. Suspects lose patience if you push them wrongly.
- **Seized phones:** unlock the phones of the victim and suspects, and search their messages, photos and logs.

## Goals

- **Case 2, *The Penthouse Fall*:** about 30–45 minutes, 7 chapters, 12 puzzles, ending in an accusation you have to earn. Listed under Case 1 in Mystery Stories.
- **Lens mode for rooms:** lit scenes searched with a draggable **magnifying glass** that zooms in on details. Case 1 keeps its torch.
- **Four new reusable puzzle types:** Evidence Board, Phone Unlock, Log Reader and Fingerprint Match.
- **Thriller "shock" moments in place of jump scares:**
  - a phone buzzing with a threat;
  - files being deleted live in front of you;
  - a figure caught on CCTV.

  They use the existing scare system, with new drawings.
- **A clock that runs through the story:** each chapter card shows the time and how long is left before the suspect's 6 a.m. flight.
- **Per-case wording** for the content warning and the shocks switch, so Case 1 is unchanged.
- **The detective's phone:** a 📱 button that's always on screen, with the apps Chats, Photos, Notes and Seized phones. Chats work by picking questions, under **pressure**: suspects have patience and can stop replying.
- **Seized phones:** after unlocking, search the apps (Messages, Gallery, Recently deleted, Location history, Smart-home) for clues.
- **The phone parts can be reused** by future cases. Case 1 doesn't use them, and its saves stay valid.

## Non-goals

- A real-time timer that can make you lose. The clock is story pressure only.
- Branching stories or several endings. As before, the only good/bad outcome is the accusation.
- Voice acting, music, or image files. Everything is still drawn in code.
- Changing Case 1's content or feel.

## Anti-goals

- Anything supernatural. This case must stay grounded.
- Gore. The body is never shown; the fall is described, and seen only as police tape and an outline far below.
- Forensics that are unfair or fake-looking. Every match must be decidable from features the game clearly shows: pattern type, a scar, a ridge count, a timestamp.
- Puzzles that don't move the case forward.
- Breaking Case 1: its saves, wording or scares.
- **Getting permanently stuck because of the chat pressure.** No clue the case needs may be lost forever because a suspect stopped talking.
- A chat that feels like a menu dump. Questions appear only when you have a reason to ask them.

## Constraints

- Same stack and rules as the Case 1 design: Flutter + Flame, a 420×760 room world (puzzles 420×600), no image files, sounds made by `tool/make_sounds.py`, saving through `shared_preferences`.
- Every puzzle has exactly 3 hints. Each shock plays once per playthrough and has a quiet version when switched off.
- Text is in English with natural Malaysian flavour (*lah*, *Encik*, mamak, Grab, Touch 'n Go).
- Case data lives in `lib/stories/cases/penthouse/`. The engine must not import the case.

## Approaches considered

- **A. Extend the engine with new puzzle types** — *chosen.* Lens mode, four new puzzle types, new shock drawings and per-case wording. The most work, but the case feels new and later cases can reuse every addition.
- **B. Reuse only existing puzzle types.** Faster, but it would play like Case 1, which defeats the point of a different case.
- **C. A separate detective engine.** Rejected: it duplicates saving, the notebook, hints and the accusation.

## The story

### Setup
- **Where and when:** Kuala Lumpur, tonight. **Danial Hakim** (29), founder of the payments app **PayLah**, throws a launch party in his penthouse on the 30th floor of **Menara Seri**.
- **The fall:** at **11:58 pm** every light in the penthouse goes out for ten seconds. When they come back, Danial has gone over the balcony.
- **The police view:** the balcony door was locked from the inside, so they write it up as suicide.
- **The player:** **Inspector Tan Mei Ling**, KL police. Danial's sister **Aisyah** calls her in because she refuses to believe he jumped.

### Suspects

| Suspect | Who | Why they look guilty | The truth |
|---|---|---|---|
| **Ryan Lee** (31) | Co-founder and CTO. He set up the penthouse's smart-home system. | Danial was about to push him out of the company. | **The killer.** |
| **Sofia Rahman** (28) | Danial's ex-girlfriend, at the party uninvited. | Her lipstick is on a glass on the balcony, and they argued at 11:30. | She left the balcony at 11:40. Cleared by the timeline and the fingerprints. |
| **Encik Kamal Yusof** (55) | The investor whose RM 4 million went missing. | He threatened Danial in a voice note. | He thought Danial stole it. Cleared by the money trail. |
| **Priya Nair** (26) | Danial's assistant. She manages his phone, diary and smart-home. | The door-lock command came from *her* phone. | Her phone was on the study charger while she was at the bar. Someone used it. |
| **Faiz Ismail** (40) | The building's night security guard. | He switched off a CCTV camera at 11:45. | Someone paid him RM 2,000 to do it. He didn't know why. |

### What really happened
Ryan has been siphoning investor money (including Kamal's RM 4 million) into a shell company, **Lion Gate Ventures**. Danial found out and messaged his lawyer: *"After the party, I'm going to the police about the money."*

During the party, Ryan:

1. Paid Faiz (by transfer from the shell company) to switch off the corridor camera outside the penthouse at 11:45.
2. Took **Priya's phone** from the study charger. He knew the pattern from watching her.
3. Followed Danial onto the balcony during his phone call. At **11:58** he used the smart-home app on Priya's phone to run the "Blackout" scene, and pushed Danial in the dark.
4. Came back inside and used the same app to **lock the balcony door** (at 11:58:20), so it looked as if Danial had been alone out there.
5. Put Priya's phone back, and later had the building's security log edited to show the door locked at 11:50, before the fall.
6. Through the night he wipes Danial's cloud backup remotely, calls the inspector from a burner phone ("Stop digging"), and has booked a **6:00 am flight to London**.

### The clock
Chapter cards show the time and how long is left before Ryan's flight:

| Chapter | Card |
|---|---|
| 1 | 12:20 am · *5h40 until the 6:00 flight* |
| 2 | 1:00 am |
| 3 | 1:50 am |
| 4 | 2:40 am |
| 5 | 3:30 am |
| 6 | 4:30 am |
| 7 | 5:20 am at KLIA, the departure gate |

### Chapters and puzzles
Each puzzle reveals evidence (**E**) or catches a lie (**L**).

**Ch 1 — The Balcony** (12:20 am, the penthouse living room and balcony)
- **P1 Balcony Search** (room search with the lens): find 6 details:
  - a wine glass with lipstick;
  - Danial's shattered phone;
  - scuff marks on the rail;
  - a smudged handprint on the glass rail;
  - the door's smart-lock panel ("Locked by app");
  - a broken **cufflink** half under the planter.

  → **E** for each.
- **P2 The Print on the Rail** (fingerprint match): compare the rail print with Danial's print taken by the forensic team. It is **not** his. → **E: someone else was at the rail.**

**Ch 2 — The Party** (1:00 am, the living room, questioning)
- Statements from all five about where they were at 11:58.
- **Explore the living room.** These clues are goals:
  - **Faiz's security tablet:** "Camera 30-C: OFF 11:45–12:10" → **E**.
  - **Sofia's party photo,** now from a chat: once Sofia has given you her number, ask *"Did you take photos tonight?"* (shown once you've found the lipstick glass). She sends a photo from 11:57 showing **Priya's phone on the study charger** → **E**.
  - **Ryan's sleeve:** his left cuff hangs open, with one cufflink missing → **E**. This ties the balcony cufflink to him.
- **P3 Who Was Where at 11:58?** (logic grid, 5 people × 5 places: Balcony, Bar, Study, Lift lobby, Security office).
  - The answer: Ryan in the study ("on a call"), with nobody to vouch for him.
  - It shows that the study is the only room whose door opens straight onto the balcony.
  - → **E: Sofia cleared, L: Ryan's "study call".**
- **P4 Catch the Lies** (present evidence, opens after the explore): two false statements.
  - Faiz: "All cameras were on all night" ← the security tablet.
  - Priya: "My phone never left my hand" ← Sofia's party photo.
  - → **L: Faiz switched the camera off**, and Priya admits she left her phone charging.

**Ch 3 — The Phone** (1:50 am, the study)
- **P5 Unlock Danial's Phone** (phone unlock, 3×3 pattern).
  - Clues: the smudge on the cracked screen shows part of the path, and his "lock screen tip" note gives the rest ("Starts where our first office was: top left").
  - Unlocking adds **Danial's phone** to *Seized phones*.
  - Searching it finds: in Messages, **the message to his lawyer** ("After the party, I'm going to the police about the money") → **E**; in the call log, **a missed call from Ryan at 11:56** → **E**; in Recently deleted, a photo of a Lion Gate Ventures invoice → **E**.
  - These clues are the chapter's goals.
- **P6 The Shredder** (torn letter/jigsaw): shredded strips from the study bin rebuild a bank statement. → **E: RM 4 million moved to "Lion Gate Ventures".**
- *Shock 1:* while you read, Danial's phone lights up: "Cloud backup: deleting… 37%". Someone is wiping it remotely.

**Ch 4 — The Building** (2:40 am, the security office and lift lobby)
- **P7 The Logs** (log reader): lift, door, smart-home and camera logs merged into one list. Flag the 3 entries that don't fit:
  - the smart-home "Blackout" scene at 11:58:02, run from **Priya's iPhone**;
  - the balcony lock at 11:58:20, also from Priya's iPhone, though the guest's photo puts that phone on the study charger;
  - the corridor camera off from 11:45 to 12:10.

  → **E: the lock and blackout came from Priya's phone, while it sat on the charger.**
- **P8 Edited Log** (spot the difference): the printed security log against the raw backup. 4 differences, including the lock time changed from 11:58:20 to 11:50. → **E: someone edited the log.**
- *Shock 2:* your phone buzzes. **Unknown number:** "Stop digging, Inspector." The same moment, on CCTV, a hooded figure leaves the car park. The threat stays in *Chats* under "Unknown".

**Ch 5 — The Money** (3:30 am, Kamal's car and Faiz's locker in the basement)
- **Chats this chapter:**
  - **Kamal:** asked properly (*"Show me where your money went"*, which needs the Lion Gate statement), he sends his transfer slip → **E: Kamal was a victim, not the thief.**
  - **Priya:** gives you her phone's PIN once you show her the charger photo. Her phone joins *Seized phones*. Its **Smart-home** app shows the Blackout and Lock commands sent from it at 11:58 → **E**.
- **P9 Faiz's Locker** (code lock, no feedback): the code is his staff number on his name badge. → **E: an envelope with RM 2,000 and a bank slip from "Lion Gate Ventures".**
- **P10 Prints on Priya's Phone** (fingerprint match): five suspects' prints against the print lifted from Priya's phone screen. The match is **Ryan** (a whorl with a scar across it). It has the same features as the unknown print on the balcony rail from P2. → **E: Ryan used Priya's phone, and Ryan's print is on the rail.**

**Ch 6 — The Board** (4:30 am, the police incident room)
- **P11 Who Owns Lion Gate?** (cipher): the company registration is in a coded email. The key is PayLah's launch date. → **E: Lion Gate Ventures belongs to Ryan Lee.**
- **P12 The Evidence Board** (evidence board): pin the string from each clue to the suspect it points to. 8 links must be right, for example:
  - the cufflink → Ryan;
  - the lipstick glass → Sofia;
  - the RM 2,000 → Lion Gate;
  - Lion Gate → Ryan.

  → **E: the case is built.**
- **Ryan's chat (the pressure peak):** asked *"Who owns Lion Gate Ventures?"* with the ownership evidence in hand, he slips: *"That company has nothing to do with London—"*. Nobody mentioned London → **L: Ryan knew he was running.** Push him without proof and he stops replying, like anyone else.
- *Shock 3* (`phoneBuzz`, played as a ScareStep after P12): Aisyah texts: "Ryan's car just left for the airport."

**Ch 7 — The Gate** (5:20 am, KLIA departure gate)
- Confront Ryan at the gate. Pick the killer and fill **Motive, Means, Opportunity and The Locked Door Explained**.
- A wrong accusation: the accused protests, the boarding call sounds, and you try again (it counts against the rating).
- The right accusation: Ryan breaks. Then the epilogue: PayLah's investors are repaid, Aisyah at the balcony at sunrise, and a final note that keeps it grounded (Faiz turns state's witness).

### The accusation (Case 2)

| Slot | Accepted evidence |
|---|---|
| Motive | the lawyer message, Lion Gate statement, Lion Gate ownership |
| Means | blackout and lock from Priya's phone, Ryan's print on Priya's phone |
| Opportunity | Ryan's "study call" lie, Ryan's print on the rail (P10), the cufflink + the missing cufflink on Ryan's sleeve |
| The Locked Door Explained | the lock command at 11:58:20, the edited log |

Ruling: the 4th slot is renamed for this case (it was "The Ghost Explained"), so slot titles become per-case data.

## The smartphone

### The detective's phone
A **📱 button** sits next to the 📓 notebook on the case screen, and a badge shows unread messages. It opens a phone screen over the story, drawn as a phone with a status bar showing the story time and the apps.

| App | What it does |
|---|---|
| **Chats** | Conversations with contacts. Each contact appears when the story introduces them. |
| **Photos** | Every piece of evidence as a snapshot. A view of the notebook's evidence, not separate data. |
| **Notes** | The chapter recaps (*Case so far*). |
| **Seized phones** | The phones you've unlocked, each opening its own apps. |

**Contacts in Case 2**

| Contact | Type | When they appear |
|---|---|---|
| Aisyah | friendly | from the start |
| Dr. Wong (forensics) | friendly | after P1 |
| Sofia, Priya, Faiz, Kamal, Ryan | suspect | after the Ch 2 interviews |
| Unknown | threat | Shock 2 |

**Incoming messages** are triggered by story events (a puzzle solved, a chapter starting, a scare). They show as a toast ("New message from Dr. Wong") and a badge.
- Dr. Wong sends the rail-print result after P2, and the screen-print result after P10.
- Aisyah sends tips and the final "Ryan's car just left".

### Chatting
- **Questions appear only when you have a reason to ask.** Each question has a **requirement**: evidence found, a puzzle solved, or a chapter reached. Each can be asked once. Asked questions and the replies stay in the chat history.
- **Good questions** may give evidence, add a contact, or make the other person send something (a photo or a PIN).
- **Bad questions** cost **1 patience**:
  - accusing without the evidence to back it;
  - pushing on a sore spot too early;
  - a deliberate trap option.

  The reply makes it clear why ("You're accusing me with *nothing*, Inspector").

### Pressure: suspect patience
- **Suspects** start with **3 patience**, shown as three dots in the chat header. Friendly contacts and the unknown number have no patience.
- **At 0 patience the suspect goes quiet:** *"Talk to my lawyer, Inspector."* The chat locks; you can read the history but not ask anything.
- **Reopening:** a locked chat reopens the next time you find evidence **about** that suspect (evidence now has an optional `about` list of suspect ids). They come back with **1 patience** (*"…Fine. What now?"*).
- **Every time a suspect goes quiet,** it counts against the detective rating, exactly like a wrong accusation.

  | Rating | How to earn it (Case 2) |
  |---|---|
  | Sharp-eyed Detective | 0 hints, 0 wrong accusations, 0 times silenced |
  | Steady Investigator | up to 8 hints, and at most 1 wrong accusation or silence in total |
  | Lucky Guess | anything more |

- **No dead ends (a hard rule):** any evidence the case *needs* (explore goals and accepted accusation evidence) that comes from a suspect's chat must come from a **good** question. It must also still be askable after the chat reopens. The case check enforces this, and every needed chat clue must have evidence about that suspect found later than it.

### Seized phones
- **Getting one:** a seized phone is added by a story event (Danial's after P5, Priya's after her PIN in Ch 5). It opens to a phone with its own apps:

  | App | Contents |
  |---|---|
  | **Messages** | Threads of read-only messages |
  | **Calls** | The call log |
  | **Gallery** | Photos with captions |
  | **Recently deleted** | Deleted photos and messages |
  | **Location** | Places with times |
  | **Smart-home** | Commands with times |

- **Finding clues:** any item can be a clue. Opening it gives its evidence, the same as inspecting a hotspot, with the toast "Added to notebook". Clue items look like normal items, so you have to read.
- **No patience in seized phones.** Searching is free.
- **Locks:** a phone that's locked shows its unlock puzzle (`PuzzleType.phoneUnlock`, or a PIN entry for Priya's phone, a code lock drawn as a phone keypad).

### Saving
`CaseProgress` gains:
- the questions asked;
- patience for each suspect;
- the suspects currently silenced;
- the times silenced;
- the contacts unlocked;
- the messages received and read;
- the seized phones unlocked.

Old saves without these fields load with empty defaults, so Case 1 saves keep working.

## Building it

### Engine changes (reusable)
- **Search tool for each room:** `Room.searchTool` is either `torch` (the default; Case 1 unchanged) or `lens`.
  - Lens mode draws the room lit.
  - The lens is a circle (radius about 70) that redraws the room under it at about 1.8× zoom.
  - Clues sparkle only under the lens.
  - Tap reach and the room-search puzzle work the same as with the torch.
- **Per-case wording:** `StoryCase` gains:
  - `contentWarning`: Case 1 keeps its exact text; Case 2 uses *"Contains murder and tense scenes."*
  - `shockLabel`: "Jump scares" or "Sudden shocks".
  - `accuseSlotTitles`: lets Case 2 rename the 4th slot.
  - `accuseQuestion`: "Who killed Tan Sri Harun?" or "Who killed Danial Hakim?". This replaces the hard-coded heading.
- **Chapter time card:** `Chapter.timeLabel` (optional) is shown under the chapter title.
- **New shock drawings:** new `ScareKind` values `phoneBuzz`, `deleting` and `cctvFigure`, each with a drawn overlay and a sting sound. The quiet version uses `quietText`, as now.
- **Four new puzzle types,** each a pure-Dart logic class with tests plus a Flame game:
  - **Evidence Board:** clue cards and suspect or company cards on a corkboard. Drag string from a clue pin to a target pin; Check removes the wrong strings.
    - Config: clues, targets, the required links (a clue can point to one target; a target can take many clues).
  - **Phone Unlock:** a 3×3 dot pattern on a cracked screen with a smudge showing part of the path. It unlocks on the exact sequence, then shows the messages and call log, read-only.
    - Config: the answer sequence, the smudge segments to show, and the messages to show once unlocked.
  - **Log Reader:** one scrolling list of time-stamped entries from several sources (lift, door, smart-home, camera). Tap to flag; it's solved when every suspicious entry is flagged. A wrong flag says "That one checks out", with no penalty.
    - Config: the entries, with which ones are suspicious.
  - **Fingerprint Match:** one partial "unknown" print and several candidate prints, drawn in code from a few clearly visible features: the pattern type (loop, whorl or arch), a scar line, and a ridge-count marker. Pick the match.
    - Config: the unknown print's features, the candidates (with labels and features), and the answer. Exactly one candidate must match every visible feature.
- **Phone system (reusable):**
  - **Data:**
    - `Contact`: id, name, type (friendly, suspect, threat), and when they appear.
    - `ChatQuestion`: id, contact, the question text, its requirement, good or bad, the reply lines, the evidence given, and the contact or seized phone it unlocks.
    - `IncomingMessage`: contact, text, trigger, an optional evidence attachment.
    - `SeizedPhone`: id, owner, the unlock puzzle, and its app items, each with an optional evidence id.
    - `Evidence.about`: suspect ids. This replaces the `l_<suspectId>` naming convention used for the notebook.
  - **Runner methods:** `ask(questionId)`, `availableQuestions(contactId)`, `patience(suspectId)`, `isSilenced(suspectId)`, `openSeizedItem(phoneId, itemId)`, and message triggers fired on puzzle, chapter and scare events.
  - **UI:** `PhoneScreen` (home and apps), `ChatScreen` (bubbles, the question chips and the patience dots), `SeizedPhoneScreen` (apps, a list view and the item view), the 📱 button with a badge, and the incoming-message toast. These are Flutter widgets drawn as a phone; Flame isn't used for them.
  - **Case check additions:** contacts, questions, phones and items all point to real ids, and the **no dead ends** rule above holds.
- **New sounds** in `make_sounds.py`:
  - a phone buzz and ringtone;
  - a "deleting" tick;
  - city night ambience (looping traffic hum);
  - a boarding-call chime;
  - a camera shutter;
  - a message-sent "whoosh";
  - a message-received ping.

### Case content
`lib/stories/cases/penthouse/`, with the same four-file layout as Case 1 (case, rooms, art, puzzles, script).

| Room | Notes |
|---|---|
| `living_room` | |
| `balcony` | |
| `balcony_scene` | search copy |
| `study` | |
| `lift_lobby` | |
| `security_office` | |
| `basement` | Kamal's car and Faiz's locker |
| `incident_room` | police |
| `klia_gate` | the accusation backdrop |

Registered after Case 1 in `story_registry.dart`.

### Testing
The same standard as Case 1:
- **Logic tests for each new puzzle type,** including that each puzzle has exactly one answer:
  - the logic grid has one solution;
  - only one fingerprint candidate matches;
  - the log reader's suspicious set is what the spec says.
- **A case check:** `validateCase` passes, and a scripted play-through with the intended answers reaches the good ending.
- **A drawing test** for every new room and puzzle, through flame_test's loader. This is the method that caught real bugs in Case 1.
- **Case 1 regression:** all existing story tests still pass, and Case 1's warning and slot text are unchanged.
- **Phone tests:**
  - questions appear only once their requirement is met, and can be asked once;
  - a bad question costs 1 patience, and 0 locks the chat;
  - new evidence about the suspect reopens it at 1;
  - a silence counts in the rating;
  - incoming messages fire on their triggers;
  - seized-phone items give evidence once;
  - an old Case 1 save still loads;
  - **a play-through where every suspect is silenced at least once still reaches the good ending.**

### Order of work (suggested)
1. Engine: per-case wording, chapter time cards, lens mode.
1b. Phone system: data, runner, saving, the phone, chat and seized-phone screens, and the case-check rules.
2. The four new puzzle types.
3. The new shock drawings and sounds.
4. Chapters 1–3.
5. Chapters 4–6.
6. Chapter 7: the accusation and ending.
7. Rendered-image check and polish.

## Left to the builder
- The full dialogue, written from this outline: tense, short lines, modern KL voice, no gore.
- The exact look of each room and the fingerprint drawings, as long as the features are clearly comparable.
- Exact puzzle numbers: the pattern path, the locker code, the cipher key encoding and the log timestamps, as long as each follows its description and is solvable from the game's own clues.
- The wording of the hints, and the length of the epilogue.
- **The chat scripts** for each contact: about 4–8 questions per suspect, each with its requirement, good or bad, and the reply. They must include at least one tempting **bad** question per suspect, and every clue named in this design. Plus the text of the seized phones' everyday messages and photos, which the clues hide among.

## Calls I made (please check)
1. **The killer is Ryan Lee**, the co-founder: stolen investor money, the smart-home lock and blackout from Priya's phone.
2. **The player is Inspector Tan Mei Ling**, called in by Danial's sister Aisyah.
3. **The clock is story pressure only** (chapter time cards and texts). There's no real timer that can make you lose.
4. **The shocks switch is renamed "Sudden shocks"** for this case, with the warning "Contains murder and tense scenes."
5. **The 4th accusation slot becomes "The Locked Door Explained".**
6. **The finale is at the KLIA departure gate** before Ryan's 6 a.m. flight.
7. **The evidence for P4 is found in the Chapter 2 living room** (Faiz's tablet and Sofia's party photo), and **Ryan's open cuff** is a clue there too. Without these, P4 and the cufflink link couldn't be proven from the game's own clues.
8. **P10 also ties the rail print from P2 to Ryan**, so the opportunity slot rests on physical evidence and not only on his lie.
9. **Patience is 3, and a reopened chat starts at 1.** A chat reopens on the next new evidence about that suspect, and each silence counts like a wrong accusation in the rating.
10. **Friendly contacts never run out of patience,** and searching seized phones is free.
11. **The phone screens are Flutter widgets** drawn like a phone, not Flame. Unlocking uses the Phone Unlock puzzle, or a code lock drawn as a keypad.
12. **The clues that move into the phone:** Sofia's charger photo (a chat), Danial's messages, calls and deleted invoice (his seized phone), Kamal's transfer slip and Priya's PIN (chats), Priya's smart-home commands (her seized phone), and Ryan's "London" slip (a chat lie). The puzzle count stays at 12.
