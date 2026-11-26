# Case 5: Dead Air — design

Date: 2026-11-26
Status: draft, waiting for approval
Builds on:
- `docs/superpowers/specs/2026-11-23-mystery-story-design.md` (the Mystery Stories engine and Case 1)
- `docs/superpowers/specs/2026-11-24-penthouse-fall-design.md` (Case 2: lens mode, the phone, per-case wording)
- `docs/superpowers/specs/2026-11-24-night-train-design.md` (Case 3: closed chats, Timetable puzzle, new shocks)
- `docs/superpowers/specs/2026-11-25-unit-901-design.md` (Case 4: flags, `ChoiceStep`, the bad ending, a player who isn't the inspector)

## Intent

Case 5 is set at a small late-night radio station in Petaling Jaya. You play **Rina Halim**, 27, host of *Lepak Tengah Malam*, which runs from midnight to 3 am. At 2:10 am a regular caller whispers *"he's here"* on air and the line goes dead. By morning she's found dead in her flat. The police say the call fixes her time of death at 2:10. The station manager says it was a ratings stunt.

Rina heard it live, and she's sure it was real. The twist is that it **was** real. But it was a week old, and the person who played it back was sitting next to her.

What the user wants from this case is **the radio setting and the twist**. Two things follow from that:
- **The radio is something you do, not just a backdrop.** Every chapter ends back in the studio, live on air.
- **The twist is fair.** Everything that gives the call away can be heard or seen before the reveal.

The feeling it's after is **intimate and uneasy.** The studio is warm, small and lit like a fish tank in a dark building. The person closest to Rina, her producer Jai, is in every scene, kind and helpful, all the way to the end.

## Goals

- **Case 5, *Dead Air*:** about 35–45 minutes, with 6 chapters and 11 puzzles. It's listed after Case 4.
- **One straight story with an on-air layer.** Each chapter ends with a live show, a short scene in the studio where listeners call in and you choose how to answer. Those answers set flags. The flags change some lines and Jai's confession, but there's no second path.
- **The twist:** the 2:10 call is a real call Kak Liza made a week earlier, recorded on the studio logger and replayed by Jai.
- **One new puzzle type, the Call Tagger.** You scrub through a recording and tag the sounds in it. It's used twice.
- **The final accusation happens live on air**, with Jai in the producer's booth across the glass.
- **Two endings:** the good ending (with one of two confessions) and the bad ending, where the wrong person is charged.

## Non-goals

- A second branching path like Unit 9-01.
- A new studio screen or a new "on air" step type. On-air moments are `DialogueStep`s and `ChoiceStep`s over a studio backdrop.
- Real recorded audio, voices or music. Sounds stay short effects from `tool/make_sounds.py`.
- A listening test. You can always play with the sound off.
- Changing Case 1–4 content, wording or saves.
- New shock kinds.

## Anti-goals

- **A twist you can't work out.** Before Chapter 4 the player has heard the train, the rain and the chime on the call, and has seen that the night was dry and the trains had stopped.
- **Making Jai a creep from the start.** He's genuinely good at his job and genuinely fond of Rina. His tells are small: he's a little too quick to explain, too ready to take the next call, and always just bringing tea.
- **Hard listening.** No puzzle needs good ears. Each sound in a recording has a picture on the waveform and a text label, and tagging works without sound.
- **On-air choices that lock you out.** No on-air answer hides a required clue. Answers only add optional tips and change lines.
- **Gore.** Kak Liza's death is off-screen and told in one line.
- **Cliché.** No ghost on the line, no "the call came from inside the building" sting. The station's eeriness is just a quiet building at 3 am.
- **Getting stuck.** Every puzzle has 3 hints. A wrong accusation plays the bad ending, then lets you retry.

## Constraints

- **Same stack and rules as Cases 1–4:**
  - Flutter + Flame, with a 420×760 room world and 420×600 puzzles.
  - No image files.
  - Saving uses `shared_preferences`.
  - Every puzzle has exactly 3 hints, and every shock has quiet text.
- **The engine must not import the case.** Case data lives in `lib/stories/cases/dead_air/`.
- **Text** is in English with natural Malaysian flavour: *Kak*, *Pak*, *Puan*, *lah*, teh tarik, mamak, the Kelana Jaya LRT line. The station, the flats and the companies are fictional.
- **Old saves must keep loading.**

## Approaches considered

**What the user wants most** (decided in conversation): the twist and the radio setting. Listening is flavour, not a hearing test.

**The shape of the case** (decided in conversation):
- A. A straight line with one ending. Rejected: the radio would only be scenery.
- B. Two paths, like Unit 9-01. Rejected: it's the same size as Case 4 with twice the testing, and the twist doesn't need it.
- **C. A straight line with a live on-air layer.** *Chosen.* Each chapter ends with a show, and your answers set small flags.

**How to build the on-air layer and the sound puzzle** (decided in conversation):
- **1. Reuse the engine, plus one new puzzle.** *Chosen.* On-air segments are ordinary dialogue and choice steps over a studio backdrop. The only engine addition is the Call Tagger puzzle type.
- 2. A new "On Air" step with its own studio screen. Rejected for now: about a third more work, for a screen only this case uses. It can be added later without changing the story.
- 3. Run the shows through the phone. Rejected: in this case the phone is Rina's own, with messages from Jai and the police.

## The story

### Setup

- **Gelombang 89.1 FM**, a small Malay-English station on the third floor of an old office block in Section 13, Petaling Jaya. The Kelana Jaya LRT line runs past the window.
- **Lepak Tengah Malam** ("hanging out at midnight") is three hours of requests, chat and callers. It has a loyal, small audience of taxi drivers, nurses, students and insomniacs.
- **Kak Liza from SS2** has called in nearly every Friday for two years: song requests, gossip, a laugh everyone knows.

### The people

| Who | Role | What's true |
|---|---|---|
| **Rina Halim**, 27 | You. Host of *Lepak Tengah Malam* | Heard the call live. Has done the show for three years, always with Jai. |
| **Jai (Faizal Jamal)**, 38 | Your producer, in the booth across the glass | **The killer.** Kind, funny, brings teh tarik every night at 1 am. Has been skimming the prize money from the station's listener contests for a year. |
| **Kak Liza (Norliza Kamal)**, 41 | The victim. Regular caller | Also did the station's accounts part-time, from home. Found the fraud. |
| **Shahrul**, 44 | Liza's ex-husband | **Red herring.** Has been turning up at her door for months. Was really at her door the Friday before. |
| **Aina Kamal**, 24 | Liza's younger sister | **Red herring.** Argued with Liza on the day she died, over money for the flat. Calls in to the show in Ch 3. |
| **Puan Hasnah**, 52 | Station manager | **Red herring.** Thinks the call was a stunt. The ratings jump after it, which makes her look worse. Has her own small secret: she's in talks to sell the station. |
| **Pak Mat**, 60s | Night guard | Witness. Keeps the visitors' book carefully, and listens to the show on a little radio at the desk. |
| **Inspector Kavitha Raj** | Police, PJ district | Fair and busy. She treats Rina as a witness, not a detective, until Ch 5. |

### What really happened

**The Friday before (call 1):**
- **1:52 am:** it's raining, and the LRT is running late for a concert at Bukit Jalil. Kak Liza calls the request line, frightened: Shahrul is banging on her door. Jai screens the call, as he screens all calls. She asks for Rina, then whispers *"Rina… he's here."* There's a long silence, and Shahrul gives up and goes. Jai talks her down off-air for three more minutes (*"Kak Liza, breathe. I'm here."*). **The call never goes out**, so Rina never hears it.
- The studio's logger records every line, aired or not. Jai saves a copy of that call.
- **Liza's flat** is on the fourth floor of a block in SS2 that overlooks **Taman Paramount LRT station**. From her door you hear the platform chime and the trains.

**That week:**
- Liza, doing the accounts, finds that contest "winners" for a year all paid into three accounts belonging to the **Rosli** family: Jai's cousins on his mother's side, so they don't share his surname. On Wednesday she tells Jai he has until Monday to pay it back, or she goes to Puan Hasnah.

**The night of the murder (Friday):**
- **10:40 pm:** Jai drives to SS2. He and Liza argue and he pushes her; she hits her head on the edge of the kitchen counter. He takes her phone. He knows its code, because she used the same four digits for everything, the station's accounts laptop included, and he'd watched her type them a hundred times.
- **11:38 pm:** Jai signs in with Pak Mat. He later tells police he arrived at 10:30 and was in the edit suite.
- **Midnight:** the show starts as normal.
- **2:10 am:** from the booth, Jai calls the request line on Liza's phone and plays the saved recording into it, cut at **0:41**, just after the silence and before his own voice. Rina hears Kak Liza whisper *"Rina… he's here,"* then the line drops. He switches the phone off and later hides it in the transmitter hut on the roof.
- **2:15 am:** Rina calls 999. Jai holds her hand while they wait.

**After:**
- Police put the time of death at 2:10 because of the call, so Jai, on air beside Rina, has the best alibi in PJ.
- Shahrul has no alibi after midnight, and a record of turning up at her door, so he's arrested.
- Jai deletes the logger's copy of call 1. He doesn't know the logger mirrors its files to an old backup drive every Sunday.

### Chapters and puzzles

Each chapter ends with an **on-air segment** (marked 🎙): the studio backdrop, 1 to 3 callers, and one `ChoiceStep`. Rooms marked *torch* use the torch, and every other room uses the lens.

**Ch 1 — On Air** (Friday, 11:45 pm to Saturday morning)
- **The studio and the booth:** set up for the show. Jai's teh tarik is already on your desk. The contest board shows *"This week's prize: RM 500!"*
- **P1 The Board** (switches): bring the desk live in the right order (mic, line, the jingle). It's a tutorial.
- 🎙 **Show:** three ordinary callers. Small, warm choices (decoys). Kak Liza doesn't call at her usual 1:30, and Jai jokes she's asleep.
- **2:10 am:** the call. It's written as dialogue: static, *"Rina… he's here,"* a sound, the line drops.
- You call 999. The chapter ends with Inspector Kavitha at the studio door at dawn.

**Ch 2 — The Prank** (Saturday)
- Kavitha: Liza is dead, Shahrul is in custody, and *"the call tells us when."* Puan Hasnah wants to know if Rina staged it.
- **The logger room:** Rina listens to the aired call again.
- **P2 The Call** (Call Tagger, the first use): tag what you hear: the whisper, rain, a knock, a two-note chime, a rumble, the line dropping. The reward is *The call, tagged*, a picture of the call that your notebook keeps.
- **Kak Liza's flat in SS2,** with Aina: the kitchen, the balcony, the front door.
  - Laundry on the balcony line, **bone dry**.
  - Her requests notebook by the radio.
  - The station's accounts folder, with one page missing.
- **P3 The Flat** (room search): find the spare key Liza hid for Aina, which opens the desk drawer.
- 🎙 **Show:** listeners have theories. The choice: **defend Kak Liza** on air (*"she wasn't a prank"*), **back the police** (*"let them do their job"*), or **let Jai take the calls** tonight.

**Ch 3 — Kak Liza** (Monday)
- **The station office:** Liza's desk, the contest files.
- **P4 The Winners** (logic grid): six contest winners, six prizes, six bank accounts. Three winners share accounts with one family name.
- **P5 The Payouts** (log reader): flag the payouts that went to those accounts. The reward is *The contest fraud*. You don't know yet whose cousins they are.
- **Aina calls in** to the show that night. She admits the argument, and she has an alibi: she was on a night shift at a hospital in Ampang.
- **The shock** (`phoneBuzz`): straight after Aina's call (a `ScareStep`, with the message gated on a flag that Aina's call's `ChoiceStep` sets), a message comes in on Rina's phone from Kak Liza's number: *"stop."* Jai sends it from the booth; the phone is switched on for 30 seconds.
- Rina tells Kavitha. Kavitha: *"We've asked the telco for the records. They take two weeks."* The records arrive in Ch 6 and confirm what Rina already has.
- 🎙 **Show:** what you tell your listeners about the message. Defend her, back the police, or let Jai take it.

**Ch 4 — The Last Train** (Wednesday)
- **Liza's balcony again,** at night, with Aina: Taman Paramount station right below. A train comes in, and the chime is the one on the call.
- **P6 What the Call Says** (timetable): set what the call's sounds claim against the records:
  - **The chime and the rumble** → Taman Paramount's platform and a train. But on the murder night the last train left Taman Paramount at 11:58 pm. *(The station's timetable.)*
  - **The rain** → but the MetMalaysia record for PJ that night is dry, and so was the laundry. *(The weather record, the dry laundry.)*
  - **The knock** → Liza's door. But her neighbours heard nothing that night, and they heard Shahrul hammering the Friday before. *(The neighbour's statement.)*
  - The reward is *The call is from another night*.
- **The reveal:** the call was real, but recorded on a rainy night when the trains ran late. The only such night in a month is **the Friday before**.
- **P7 The Requests** (cipher): Liza's notebook. Her last request, for Friday, is a code she and Aina used as girls. It reads: *"Ask Rina about the contests."* She meant to tell Rina on air.
- 🎙 **Show:** a calm show. Jai suggests *"we play it safe tonight."* **Agree** (counts as letting Jai take the calls), or **take a call from a listener who works at the LRT depot** (counts as defending Kak Liza). Taking the call gives an **optional tip**: the depot confirms the late-running date.

**Ch 5 — Screened** (Thursday night, the station empty)
- **The logger room, after the show:**
- **P8 The Backup** (log reader): the logger's file list for the Friday before. Flag the 1:52 am call on the **screening line**, from Liza's number, *never aired*, and the matching file in the backup copy that was deleted from the logger on Saturday by user **JAI**. The reward is *The screened call*.
- **P9 Same Call** (Call Tagger, the second use, with the aired call drawn faintly underneath): tag the backup recording. Every tag up to **0:41** lands at exactly the same moment as on the aired call, and then the backup keeps going where the aired call dropped. Tag the last event, a man's voice: *"Kak Liza, breathe. I'm here."* It's Jai. The reward is *The recordings match*.
- **The booth:** on Jai's shelf, a Hari Raya card from *"Mak Long and all the Rosli family"*, with the names of the three contest "winners" signed inside. The reward is *The Rosli Raya card*, which ties the fraud to Jai.
- **The shock** (`footsteps`): footsteps on the stairwell at 4 am. It's Pak Mat on his rounds.
- **The guardhouse:** Pak Mat's visitors' book.
- **P10 Signed In** (match): match the night's sign-ins to the people. Jai signed in at **11:38 pm**, not 10:30 as he told police. The reward is *Jai's late arrival*.
- **The roof and the transmitter hut** (*torch*): behind the transmitter, a phone in a plastic bag. It's Kak Liza's.
- **P11 Her Phone** (phone unlock): the code is the four digits from her and Aina's childhood code in P7, which Aina says Liza used for everything. The call log shows a **41-second** call to the request line at 2:10, exactly the length of the aired call, and the *"stop"* text from Monday. It was found on the station's roof, not in SS2. The reward is *Liza's phone*.
- 🎙 **Show:** the last ordinary show. Jai is gentle, worried for you. The choice that sets the confession:
  - **"Jai, you take the mic tonight."** → flag `jai_mic`.
  - **"No. I'll do it."** → flag `rina_mic`.

**Ch 6 — Dead Air** (Friday, a week after, 11:45 pm)
- **The studio:** the last show before Puan Hasnah decides the show's future. Inspector Kavitha is listening in her car outside, and Pak Mat on his little radio.
- 🎙 **Show:** Rina tells her listeners what happened to Kak Liza. Who opens the show follows the Ch 5 flag (`OnlyIf`): with `jai_mic`, Jai introduces it and hands back to her; with `rina_mic`, she opens alone. After that the chapter is the same either way.
- With `air_jai` set, Jai says through the talkback: *"You let me take the calls. All week."*
- **The accusation:** the existing accusation screen, as in every case. The on-air feeling comes from the dialogue just before it, over the `studio_on_air` backdrop, and from the confession.

### Fair-play clues (seen before the Ch 4 reveal)

| Clue | Where it's first seen |
|---|---|
| Rain on the call | P2 (tagged) |
| The laundry was dry | Ch 2, Liza's balcony |
| A chime and a train on the call | P2 (tagged) |
| The LRT ran late only the Friday before | Ch 1, a caller mentions the concert crowd "last week, trains running till two" |
| Shahrul hammered on her door the Friday before | Ch 2, Kavitha's summary of the record against him |
| Liza didn't call at her usual 1:30 | Ch 1, the show |
| Jai's tells | Ch 1 (*"She's asleep, lah"*), Ch 2 (he offers to "clean up the call audio" for police), Ch 3 (the *"stop"* message comes in while Jai is the only one in the booth) |

### The accusation (Case 5)

**Question:** `'Who killed Kak Liza?'`

| Slot | Title | Accepted |
|---|---|---|
| Motive | `'Why did he do it?'` | The Rosli Raya card · The contest fraud |
| Means | `'How was the call made?'` | The screened call · The recordings match · Liza's phone |
| Opportunity | `'When did she really die?'` | Jai's late arrival · The call is from another night |

- **A wrong suspect** plays the **bad ending**: Shahrul is charged; the show is cancelled; months later, Jai, now producing the breakfast show, puts a teh tarik on Rina's desk. It ends with **"Go back to the studio"**, which returns to the accusation and counts one wrong accusation.
- **Weak evidence** gets Kavitha's *"That won't hold up, Rina."*, as in earlier cases, with no bad ending.

**The confessions** (by the Ch 5 flag):
- **`jai_mic`:** Rina hands Jai the mic and he confesses on air himself, quietly, to the listeners. *"I've done three thousand nights in that booth. She was going to take all of them."*
- **`rina_mic`:** Rina keeps the mic, and Jai says it to her through the talkback, off-air, then switches the booth light off. *"You were never supposed to be the one who worked it out."*

**Flags from the earlier shows.** Every show choice in Ch 2–4 sets one of the same three flags: `air_liza` (defend her), `air_police` (back the police) or `air_jai` (let Jai take it). A flag is set if you picked that answer at least once. The flags are used in three places, all with existing engine features:
- **Later chapters** add a line or two with `OnlyIf` (for example Jai's *"All week"* in Ch 6, and Puan Hasnah grumbling about the ratings after an `air_liza` show).
- **The epilogue** uses `epilogueIf`, which picks the first flag that's set, in this order:
  - `air_liza`: listeners call in with memories of her;
  - `air_police`: Kavitha thanks Rina, a little stiffly, for keeping it calm;
  - neither: the plain epilogue.
- **The confession** depends only on `jai_mic` / `rina_mic`.

**The epilogue:**
- Aina comes to the station with Kak Liza's last request. Rina plays it.
- Puan Hasnah keeps the show.
- The last line: Rina, alone on air at 3 am: *"This is Lepak Tengah Malam. I'm still here."*

### Rating

The same rules as Case 2. A bad ending counts as one wrong accusation.

## The phone in this case

| Contact | Kind | Appears | Content |
|---|---|---|---|
| **Jai** | friendly | from Ch 1 | Warm. Checks on you every day. Goes quiet after the accusation. |
| **Inspector Kavitha** | friendly | from Ch 2 | Formal. Her replies never give a clue away. |
| **Aina** | suspect | from Ch 2 | Patience applies. Grieving and prickly, then an ally after Ch 3. |
| **Puan Hasnah** | suspect | from Ch 2 | Patience applies. All about ratings, until the sale comes out in Ch 4. |
| **Shahrul** | suspect | from Ch 3 (out on bail) | Patience applies. Admits he was at her door the Friday before. |
| **Listeners** | threat (send-only) | from Ch 2 | The show's WhatsApp line: theories, kindness, and cruelty. |

- Each suspect has 3 bad questions, so you can be silenced, as in Case 3.
- Phone replies can carry optional clues, but none is the *only* route to a required goal.
- Kak Liza's number sends the *"stop"* message in Ch 3 as an incoming message on her own contact, which appears then and shows no history.

## Building it

### Engine changes (reusable)

1. **The Call Tagger puzzle type**, in `lib/stories/puzzles/call_tagger/` (logic + game), wired up like every other puzzle type.
   - **What you see:** a recording drawn as a waveform across the puzzle, with a playhead you drag or tap to move, a play/pause button, and a row of tag buttons (for example *Voice*, *Rain*, *Knock*, *Chime*, *Train*, *Line drops*, plus one or two decoys such as *Thunder* or *Car horn*).
   - **What happens:** as the playhead crosses each sound, its sound effect plays (if sound is on), and a small icon and caption appear above that part of the waveform (always, sound or not). To tag, you move the playhead to a moment and press a tag button.
   - **Solved** when every required event has the right tag within its tolerance. A wrong tag shakes and is removed, with no penalty except the usual hint pressure.
   - **Config:** `CallTaggerConfig(length, events, tags)`. Each event has a time, a tag id, a caption, an optional `Sfx` and a tolerance. Decoy tags appear among the buttons but match no event.
   - **The second use, matching recordings:** the config can include a `compareTo` recording. That recording is drawn faintly under the new one, so you can see where the two line up and where the new one keeps going. The puzzle checks the new recording's own events, which may include events past the end of the old one.
   - It needs a `RoomPainter`-style background for the waveform panel. It must not build textures each frame and must not use `saveLayer`, like every other puzzle.
2. **Per-case wording:** the accusation's back button is `'Go back to the studio'` (Case 4's `badEndingBack` already supports this). The weak-evidence line comes from the case. Check that nothing still assumes the player is an inspector.

No other engine changes are planned. Flags, `ChoiceStep`, `OnlyIf`, `confessionIf` and the bad ending all exist from Case 4.

### Case content

- `lib/stories/cases/dead_air/`:
  - `dead_air_case.dart`
  - `dead_air_rooms.dart`
  - `dead_air_puzzles.dart`
  - `dead_air_script.dart`
  - `dead_air_phone.dart`
  - `dead_air_art.dart` and `art/`
- **Rooms:**
  - `studio`, `booth`, `logger_room`, `station_office`, `station_corridor`, `guard_desk`;
  - `liza_flat`, `liza_balcony`;
  - `roof` (*torch*), `transmitter_hut` (*torch*);
  - the backdrop `studio_on_air` (the studio at night with the ON AIR light lit and Jai in the booth across the glass), used for every 🎙 segment and the accusation.
- **Case wording:**
  - `contentWarning`: `'Contains a murder, stalking, and sudden shocks.'`
  - `shockLabel`: `'Sudden shocks'`
  - `accuseQuestion`: `'Who killed Kak Liza?'`
- **Shocks:** `phoneBuzz` (Ch 3, the *"stop"* message), `footsteps` (Ch 5, the stairwell), and `lightsOut` in the transmitter hut (Ch 5, when the phone's torch catches the bag). All of them already exist.
- **Sounds:** the Call Tagger reuses existing effects: `whisper`, `rain`, `thud` (the knock), `stationChime`, `trainRumble`, `radioStatic`. New ones (for example a dial tone) may be added to `tool/make_sounds.py` if wanted.
- **Art:**
  - the studio, with egg-box foam, a mixing desk lit by its own LEDs, a mic on an arm, the red ON AIR light and the glass to the booth;
  - an old office block at night, with green carpet tiles, fluorescent tubes, a water cooler and the contest board;
  - Liza's small SS2 flat: plants, a radio on the kitchen shelf, laundry on the balcony;
  - the roof, with the LRT and the PJ skyline;
  - the same art standard and paint kit as Cases 1–4, with cache keys prefixed `da_`.

### Testing

- **Call Tagger:**
  - tagging every event solves it, and a decoy tag never does;
  - the tolerances work;
  - it can be solved with sound off;
  - the `compareTo` mode draws and checks correctly;
  - it fits the 420×600 puzzle area at the layout-test phone sizes.
- **Case:**
  - `validateCase` is clean;
  - a full play-through with 0 hints reaches `'Sharp-eyed Detective'`;
  - both confessions play, by the Ch 5 flag;
  - `air_liza`, `air_police` and `air_jai` pick the right epilogue and the right `OnlyIf` lines;
  - a wrong suspect plays the bad ending, then a retry succeeds;
  - no on-air answer hides a required goal (for every combination of on-air flags, the case can be finished);
  - the existing layout, text-fit, drawing and visibility sweeps cover Case 5;
  - Cases 1–4 are unchanged.

### Order of work (suggested)

1. The Call Tagger puzzle type, with its tests.
2. The case: Chapters 1–3.
3. The case: Chapters 4–6 and the ending.
4. The phone.
5. The art.

## Left to the builder

- The Call Tagger's exact look and controls, as long as it works with sound off and fits the phone sizes.
- All dialogue lines beyond the verbatim ones here. Keep the shows warm and chatty, and the scenes off-air tense.
- The exact hint text, following the usual nudge → stronger → nearly-the-answer pattern.
- Room hotspot positions and the art details.
- The exact lines that each earlier show flag changes.

## Calls I made (please check)

- **Names:** Rina Halim, Jai (Faizal Jamal), Kak Liza (Norliza Kamal), Shahrul, Aina, Puan Hasnah, Pak Mat, Inspector Kavitha Raj. They're chosen not to clash with Cases 1–4 (Case 4 already used Suraya, Danish and Tan, and Case 1 used Harun).
- **The station** is Gelombang 89.1 FM in Section 13, PJ, and the show is *Lepak Tengah Malam*.
- **Jai's motive is money:** a year of skimmed contest prizes, and a deadline of Monday. You accepted this in conversation.
- **The recording was never aired the first time,** because Jai screened it. That's why no listener recognises it.
- **How the replay worked:** Jai called the request line on Liza's own phone and played the recording into it, so the caller ID was real. The phone's cell tower is what gives him away.
- **The Ch 5 on-air choice decides the confession,** and earlier show answers only change lines. This keeps the "no second path" decision while still letting the shows matter.
- **The final accusation is live on air,** using the existing accusation screen over the studio backdrop.
- **Eleven puzzles,** one more than the pitch's 8–10, because the Call Tagger is used twice and the twist needs the phone unlock.
- **Plot fixes from the builder check:**
  - Liza's flat overlooks Taman Paramount LRT station, so the chime and train on the call were heard from her door. P6 uses that station's timetable.
  - Liza asked for Rina by name on the screened call, which is why the aired call says *"Rina… he's here."*
  - Jai cut the recording at 0:41, before his own voice. The backup keeps going and has his voice on it (P9).
  - Jai knew her phone code because she used the same four digits everywhere. The phone's 41-second call and its hiding place on the station roof give him away, not a locked screen.
  - The telco records take two weeks, which is why Kavitha can't trace the *"stop"* text in time.
  - The Rosli Raya card in Jai's booth (Ch 5) ties the contest fraud to him. Liza's code message stays as optional evidence.
  - The show flags are three simple flags set by any answer, used through `OnlyIf` and `epilogueIf`, so no engine change is needed beyond the Call Tagger.
  - The accusation uses the normal accusation screen.
