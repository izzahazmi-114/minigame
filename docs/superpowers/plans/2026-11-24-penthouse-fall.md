# Case 2: The Penthouse Fall — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Case 2, *The Penthouse Fall*: a grounded KL crime thriller. Along with it, the engine gains lens-mode rooms, a detective smartphone (chats with patience pressure, seized phones), four new puzzle types, and per-case wording.

**Architecture:**
- The phone is new data on `StoryCase` (`PhoneSetup`), plus new runner methods on `StoryRunner`.
- Phone screens are Flutter widgets drawn as a phone. The new puzzle types are pure-Dart logic plus a Flame game, the same pattern as the existing ones.
- Case 2 content lives in its own folder and is registered after Case 1.

**Tech Stack:** Flutter, Flame 1.38, flame_audio, shared_preferences, flutter_test, flame_test.

**Spec:** `docs/superpowers/specs/2026-11-24-penthouse-fall-design.md` (builds on `docs/superpowers/specs/2026-11-23-mystery-story-design.md`).

## Global Constraints

- **Case 1 must not change.** Keep its content, its warning text (exactly "Contains murder, horror themes and jump scares."), its "Jump scares" label, the slot title "The Ghost Explained", the heading "Who killed Tan Sri Harun?", and its saves.
- Case 2 warning text, exactly: "Contains murder and tense scenes." Case 2 switch label: "Sudden shocks". Case 2's fourth slot: "The Locked Door Explained". Case 2's heading: "Who killed Danial Hakim?"
- No supernatural elements and no gore in Case 2.
- World sizes: rooms are 420×760 and puzzles 420×600. No image files. Sounds come from `tool/make_sounds.py`.
- Patience: suspects start at **3**; a bad question costs **1**; at **0** they are silenced; new evidence about them reopens the chat at **1**. Friendly and threat contacts have no patience. Seized phones have no patience.
- Ratings, exactly:
  - **Sharp-eyed Detective:** 0 hints, 0 wrong accusations, 0 silences.
  - **Steady Investigator:** up to 8 hints, and wrong accusations + silences ≤ 1.
  - **Lucky Guess:** anything more.
- Every puzzle has exactly 3 hints. Each shock plays once per playthrough, with a quiet version.
- Case 2 content lives in `lib/stories/cases/penthouse/`. The engine never imports a case.
- Commit steps follow the user's rule: commit only once the user has said to.

## Review Focus

1. **A suspect silenced before giving a needed clue:** the case must still be finishable. → Task 10, `play-through with every suspect silenced reaches the good ending`.
2. **A message arriving while a puzzle or scare is open:** it must not be lost; the badge shows it afterwards. → Task 4, `message during a puzzle shows in the badge after`.
3. **An old Case 1 save without the phone fields:** it loads, and play continues. → Task 1, `case 1 save from before the phone loads`.
4. **Asking the same question twice (a double tap):** answered once, costing patience once. → Task 3, `asking twice counts once`.
5. **A silenced chat:** its history stays readable, but nothing can be asked. → Task 4, `silenced chat shows history and no questions`.

---

## File Structure

```
lib/stories/engine/
  case_data.dart       + SearchTool, Room.searchTool, Chapter.timeLabel, Evidence.about,
                         StoryCase.{contentWarning, shockLabel, accuseQuestion, accuseSlotTitles, phone},
                         ScareKind.{phoneBuzz, deleting, cctvFigure}
  phone_data.dart      NEW: Need, ContactKind, Contact, ChatQuestion, IncomingMessage,
                         PhoneApp, PhoneItem, SeizedPhone, PhoneSetup
  case_progress.dart   + phone fields (chatLog, patience, silenced, silencedCount, contacts,
                         readUpTo, phonesUnlocked, openedItems)
  story_runner.dart    + phone methods; evidence goes through one _addEvidence
  case_check.dart      + phone references and the no-dead-ends rule
  rating.dart          counts silences
lib/stories/scene/room_game.dart      lens mode in paintRoomScene
lib/stories/ui/
  phone/phone_screen.dart, chat_screen.dart, seized_phone_screen.dart, phone_frame.dart  NEW
  case_screen.dart     📱 button + badge + message toast + chapter time label
  case_intro.dart, accusation_screen.dart, notebook_sheet.dart   per-case wording / Evidence.about
  scare_overlay.dart   three new shock drawings
lib/stories/puzzles/
  phone_unlock/, fingerprint/, evidence_board/, log_reader/   NEW (logic + game each)
  story_puzzle.dart    buildPuzzle cases for the four new types
lib/stories/cases/penthouse/
  penthouse_case.dart, penthouse_rooms.dart, penthouse_art.dart,
  penthouse_puzzles.dart, penthouse_script.dart, penthouse_phone.dart   NEW
lib/stories/story_registry.dart   add buildPenthouseCase after Case 1
tool/make_sounds.py, lib/services/sound.dart   new Sfx values
docs/mystery-stories-walkthrough.md   add Case 2
```

## Fixed IDs (used across tasks)

- **Rooms:** `living_room`, `balcony`, `balcony_scene` (search-only, lens), `study`, `lift_lobby`, `security_office`, `basement`, `incident_room`, `klia_gate`. Every room except the backdrop-only `klia_gate` uses `SearchTool.lens`.
- **Suspects:** `ryan` (killer), `sofia`, `kamal`, `priya`, `faiz`.
- **Other speakers:** `meiling` (the player), `aisyah`, `wong`.
- **Contacts:** `aisyah`, `wong` (friendly); `sofia`, `priya`, `faiz`, `kamal`, `ryan` (suspect); `unknown` (threat).
- **Seized phones:**
  - `danial_phone`: `unlockPuzzleId: 'p5_unlock'`.
  - `priya_phone`: `pin: '2207'`, unlocked by Priya's chat question.
- **Puzzles:**

  | ID | Type |
  |---|---|
  | `p1_balcony` | roomSearch on `balcony_scene` |
  | `p2_rail_print` | fingerprint |
  | `p3_timeline` | logicGrid |
  | `p4_lies` | present |
  | `p5_unlock` | phoneUnlock |
  | `p6_shredder` | jigsaw |
  | `p7_logs` | logReader |
  | `p8_edited` | spotDiff |
  | `p9_locker` | codeLock, no feedback |
  | `p10_phone_print` | fingerprint |
  | `p11_lion_gate` | cipher |
  | `p12_board` | evidenceBoard |

- **Evidence**, with its `about` list where one applies:

  | Chapter | Evidence (about) |
  |---|---|
  | Ch 1 | `e_lipstick_glass`(sofia), `e_broken_phone`, `e_rail_scuffs`, `e_rail_print`, `e_lock_panel`, `e_cufflink`(ryan), `e_not_danial` |
  | Ch 2 | `e_camera_off`(faiz), `e_charger_photo`(priya), `e_ryan_cuff`(ryan), `e_sofia_cleared`(sofia), `l_ryan_study`(ryan), `l_faiz_camera`(faiz), `e_priya_charger`(priya) |
  | Ch 3 | `e_lawyer_msg`, `e_ryan_call`(ryan), `e_invoice_deleted`, `e_lion_statement`(kamal) |
  | Ch 4 | `e_blackout_cmd`(priya), `e_lock_cmd`(priya), `e_edited_log`(faiz) |
  | Ch 5 | `e_bribe`(faiz), `e_kamal_slip`(kamal), `e_priya_smarthome`(priya), `e_ryan_print`(ryan) |
  | Ch 6 | `e_lion_owner`(ryan), `l_ryan_london`(ryan), `e_case_built` |

- **Shocks:** `s1_deleting` (deleting), `s2_threat` (phoneBuzz), `s3_hooded` (cctvFigure), `s4_airport` (phoneBuzz).
- **Accusation:** `killerId: 'ryan'`.

  | Slot | Accepted evidence |
  |---|---|
  | motive | `e_lawyer_msg`, `e_lion_statement`, `e_lion_owner` |
  | means | `e_blackout_cmd`, `e_priya_smarthome`, `e_ryan_print` |
  | opportunity | `l_ryan_study`, `e_ryan_print`, `e_ryan_cuff` |
  | ghost (titled "The Locked Door Explained") | `e_lock_cmd`, `e_edited_log` |

---

### Task 1: Per-case wording, time cards, `Evidence.about`, phone save fields, rating

**Files:**
- Modify: `lib/stories/engine/case_data.dart`, `case_progress.dart`, `rating.dart`, `lib/stories/ui/case_intro.dart`, `accusation_screen.dart`, `case_screen.dart`, `notebook_sheet.dart`, `lib/stories/cases/frangipani/frangipani_case.dart`
- Test: `test/stories/case2_engine_test.dart`

**Interfaces:**
- Produces:
  - `Chapter.timeLabel` (`String?`).
  - `Evidence.about` (`List<String>`, default `const []`).
  - On `StoryCase`, each with a default:
    - `contentWarning` (default = Case 1's exact text);
    - `shockLabel` (default `'Jump scares'`);
    - `accuseQuestion` (default `'Who did it?'`);
    - `accuseSlotTitles` (`Map<AccuseSlot,String>`, defaults Motive / Means / Opportunity / The Ghost Explained);
    - (`StoryCase.phone` is added in Task 3, with its type.)
  - `ScareKind` gains `phoneBuzz, deleting, cctvFigure`.
  - `CaseProgress` gains:
    - `List<String> chatLog`: entries `'q:<questionId>'`, `'m:<messageId>'`, in order;
    - `Map<String,int> patience`;
    - `Set<String> silenced`;
    - `int silencedCount`;
    - `Set<String> contacts`;
    - `Map<String,int> readUpTo`: contact → number of log entries read;
    - `Set<String> phonesUnlocked`;
    - `Set<String> openedItems`.

    All are saved in JSON and default to empty or 0 when missing.
  - `detectiveRating` uses `wrongAccusations + silencedCount`.
  - The notebook lists lies under each suspect in `e.about` (replacing the id convention). Frangipani's `l_lim_alibi` gets `about: ['lim']` and `l_farid_land` gets `about: ['farid']`.

- [ ] **Step 1: Write failing tests** in `test/stories/case2_engine_test.dart`:
  - `case 1 wording is unchanged`: `buildFrangipaniCase()` has `.contentWarning == 'Contains murder, horror themes and jump scares.'`, `.shockLabel == 'Jump scares'`, `.accuseQuestion == 'Who killed Tan Sri Harun?'`, and `.accuseSlotTitles[AccuseSlot.ghost] == 'The Ghost Explained'`.
  - `intro shows the case's own warning and label`: pump `CaseIntro` with a copy of the fixture whose `contentWarning: 'W'` and `shockLabel: 'S'` → finds the text `W` and the text `S`.
  - `case 1 save from before the phone loads`: `CaseProgress.fromJson({'v':1,'chapter':2,'step':0,'evidence':['e_x'],'solved':[],'inspected':[],'scaresSeen':[],'hintsUsed':{}})` → not null, `chatLog` empty, `silencedCount == 0`.
  - `phone fields round-trip`: fill every new field, then encode and decode → equal.
  - `silences count in the rating`: `silencedCount = 1` → `Steady Investigator`; `silencedCount = 1, wrongAccusations = 1` → `Lucky Guess`.
  - `chapter card shows the time label`: pump `CaseScreen` with the fixture whose chapter 1 has `timeLabel: '12:20 am'` → finds `12:20 am`.
- [ ] **Step 2: Run** `flutter test test/stories/case2_engine_test.dart`. Expected: FAIL (the fields don't exist yet).
- [ ] **Step 3: Implement.**
  - `CaseIntro` uses `story.contentWarning` and `story.shockLabel`. Remove the `CaseIntro.warning` constant, and update `stories_home_test` to read `fr.contentWarning`.
  - The `AccusationScreen` heading uses `story.accuseQuestion`, and the slot titles use `story.accuseSlotTitles`.
  - The `CaseScreen` chapter card shows `chapter.timeLabel` under the title.
  - Set Frangipani's `accuseQuestion: 'Who killed Tan Sri Harun?'`.
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: all pass.
- [ ] **Step 5: Commit** `feat(stories): per-case wording, chapter times, evidence about, phone save fields`

### Task 2: Lens mode

**Files:**
- Modify: `lib/stories/engine/case_data.dart` (`enum SearchTool { torch, lens }`, `Room.searchTool` default `torch`), `lib/stories/scene/room_game.dart` (`paintRoomScene`, `RoomGame`)
- Test: `test/stories/lens_test.dart`

**Interfaces:**
- Produces: `paintRoomScene(...)` draws by `room.searchTool`:
  - **lens:** no darkness layer. A circle with `RoomGame.lensRadius = 70` redraws the room scaled **1.8×** around the lens centre (clip, then translate and scale, then the painter), with a brass ring. Glints only under the lens.
  - **torch:** unchanged.

  Tap reach for the lens is `RoomGame.lensRadius + 20`. `RoomSearchGame` gets the same behaviour for free through `paintRoomScene`.

- [ ] **Step 1: Write failing tests:**
  - `lens room taps inspect under the lens and move it elsewhere` (the same shape as the torch test, with `searchTool: SearchTool.lens` and a reach of 90).
  - `torch rooms are unchanged`: Case 1 rooms keep `SearchTool.torch`.
  - `lens room draws` (GameTester plus a PictureRecorder).
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): magnifying-glass lens mode for rooms`

### Task 3: Phone data, runner logic, saving, case check

**Files:**
- Create: `lib/stories/engine/phone_data.dart`
- Modify: `case_data.dart` (`StoryCase.phone`), `story_runner.dart`, `case_check.dart`
- Test: `test/stories/phone_logic_test.dart`, with the fixture extended in `test/stories/fixtures.dart` as `testPhoneCase()`

**Interfaces:**
- Produces, in `phone_data.dart`:
  - `class Need { const Need({this.done = const {}, this.chapter = 0}); bool met(CaseProgress p) }`: every id in `done` is in `p.evidence ∪ p.solved`, and `p.chapter >= chapter`.
  - `enum ContactKind { friendly, suspect, threat }`.
  - `class Contact { id, name; ContactKind kind; Need appears; }`.
  - `class ChatQuestion { id, contactId, text; Need need; bool bad; List<Line> reply; List<String> gives; String? unlocksContact; String? unlocksPhone; }`.
  - `class IncomingMessage { id, contactId, text; Need need; String? attach; }`.
  - `enum PhoneApp { messages, calls, gallery, deleted, location, smartHome }`.
  - `class PhoneItem { id; PhoneApp app; String title, body, time; String? evidenceId; }`.
  - `class SeizedPhone { id, owner, title; String? unlockPuzzleId; String? pin; List<PhoneItem> items; }`.
  - `class PhoneSetup { contacts, questions, messages, phones }`, all `List`s.
- Produces, on `StoryRunner`:
  - `List<Contact> get contacts`: appeared (`appears.met`) or in `progress.contacts`, in setup order.
  - `List<ChatQuestion> availableQuestions(String contactId)`: need met, not asked, contact not silenced.
  - `AskResult ask(String questionId)`, with `class AskResult { List<Line> reply; List<Evidence> found; int? patienceLeft; bool silenced; }`. A bad question on a suspect costs 1 patience; at 0, add to `silenced` and `silencedCount++`. A question already asked returns an empty reply and changes nothing.
  - `int patience(String suspectId)` (default 3) and `bool isSilenced(String id)`.
  - `List<String> chatEntries(String contactId)`: the log entries for that contact.
  - `int unread(String contactId)`, `int get unreadTotal`, `void markRead(String contactId)`.
  - `List<SeizedPhone> get seizedPhones`: `unlockPuzzleId` solved, or the id in `phonesUnlocked`.
  - `bool unlockPin(String phoneId, String pin)`.
  - `Evidence? openItem(String phoneId, String itemId)`: gives evidence once, and records `openedItems`.
  - `bool phoneOpen(String phoneId)`: true when it needs no PIN, or the PIN has been entered (`openedItems` contains `'pin:<id>'`).
  - Every evidence gain (hotspot, puzzle, chat, item, attachment) goes through one `_addEvidence(id)`, which also:
    - reopens any silenced suspect in `ev(id).about` at patience 1;
    - delivers messages whose `need` is now met, appending `'m:<id>'` to `chatLog` and adding their `attach` evidence.
- Produces, in `validateCase`: every phone id reference exists, and the **no-dead-ends** rule: needed evidence (any explore goal, or any accepted accusation evidence where *every* accepted id in that slot comes only from chats) that is obtainable *only* from suspect chat questions must be given by at least one question with `bad == false`.

- [ ] **Step 1: Write failing tests** (on `testPhoneCase()`, which has one friendly contact, one suspect with 1 good and 2 bad questions, one message triggered by evidence, and one phone with a PIN):
  - `questions appear only when their need is met`.
  - `asking twice counts once`.
  - `bad questions cost patience and silence at zero`: two bad questions, then `patience == 1`. A third bad question becomes available once its need is met; asking it gives `isSilenced`, `silencedCount == 1`, and `availableQuestions` is empty.
  - `new evidence about a silenced suspect reopens at 1`.
  - `friendly contacts never lose patience`.
  - `messages arrive when their need is met, once, with attachments`.
  - `unread counts and markRead`.
  - `seized phone needs its pin, items give evidence once`.
  - `check flags a needed clue only obtainable from a bad question`.
  - `phone state survives save and load`.
- [ ] **Step 2: Run** `flutter test test/stories/phone_logic_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): phone data, chats with patience, seized phones`

### Task 4: Phone screens

**Files:**
- Create: `lib/stories/ui/phone/phone_frame.dart` (`PhoneFrame({child, time})`: rounded body, notch, a status bar with the time from `chapter.timeLabel` or `'—'`, signal and battery), `phone_screen.dart`, `chat_screen.dart`, `seized_phone_screen.dart`
- Modify: `case_screen.dart`
- Test: `test/stories/phone_ui_test.dart`

**Interfaces:**
- Produces: `Future<void> openPhone(BuildContext, StoryRunner)`.
  - **Home:** app tiles with keys `app_chats`, `app_photos`, `app_notes`, `app_seized`.
  - **Chats list:** each contact as `contact_<id>`, with an unread badge.
  - **`ChatScreen`:**
    - bubbles drawn from `chatEntries`;
    - question chips with key `ask_<questionId>`;
    - a header with patience dots (key `patience`, 3 dots, filled = left), shown for suspects only;
    - when silenced, the banner "Talk to my lawyer, Inspector." and no chips;
    - opening it calls `markRead`.
  - **`SeizedPhoneScreen`:** a PIN keypad (keys `pin_0`…`pin_9`) until open; then app tabs and items with key `item_<id>`. Opening an item shows its body; a clue item also shows "📓 Added to notebook: …".
  - **`CaseScreen`:**
    - a 📱 `IconButton` with key `phone_button`, shown only when `story.phone != null`, with a badge of `unreadTotal`;
    - when `unreadTotal` goes up while no route is above the case screen, a toast "New message from <name>" shows for 2.5 s;
    - plays `Sfx.msgPing`.

- [ ] **Step 1: Write failing widget tests:**
  - `phone button only for cases with a phone`.
  - `chat asks a question and shows the reply`.
  - `silenced chat shows history and no questions`.
  - `message during a puzzle shows in the badge after`: open a puzzle route, trigger the message's need, pop → the badge shows `1`.
  - `seized phone pin then item gives evidence`.
  - `photos app lists found evidence`.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement** (story colours, dark phone UI, bubbles left for them and right for you).
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): detective phone, chats and seized phone screens`

### Task 5: Phone Unlock and Fingerprint Match puzzles

**Files:**
- Create: `lib/stories/puzzles/phone_unlock/{phone_unlock_logic,phone_unlock_game}.dart` and `lib/stories/puzzles/fingerprint/{fingerprint_logic,fingerprint_game}.dart`
- Modify: `story_puzzle.dart`, and `PuzzleType` gains `phoneUnlock, fingerprint, evidenceBoard, logReader`
- Test: `test/stories/puzzles_d_test.dart`

**Interfaces:**
- **Phone Unlock:**
  - `PhoneUnlockConfig { List<int> pattern /* dots 0–8, row by row */; List<int> smudge /* dots shown as smudged */; String tip; }`.
  - `class PatternLock { bool add(int dot) /* false if already used */; void clear(); bool submit() /* true only if exactly the pattern */; List<int> path; }`.
  - Game: a cracked phone with a 3×3 grid; drag through dots; release submits; a wrong pattern shakes and clears.
- **Fingerprint Match:**
  - `enum PrintType { loop, whorl, arch }`.
  - `class PrintFeatures { PrintType type; bool scar; int ridges /* 8–16 */; }`, with value equality.
  - `FingerprintConfig { PrintFeatures unknown; List<PrintCandidate> candidates; String answer; }`, where `PrintCandidate { id, label; PrintFeatures f; }`.
  - `class FingerprintMatch { bool pick(String id); bool solved; }`.
  - Game: the unknown print large on top, cropped to a partial; candidates in a row; drawn by `drawPrint(Canvas, Rect, PrintFeatures)`. The type is shown by the ridge pattern, the scar as a pale line, and the ridge count as tick marks along a ruler beside each print.

- [ ] **Step 1: Write failing tests:**
  - `pattern lock rejects reused dots and wrong order`.
  - `pattern lock opens on exact pattern`.
  - `exactly one candidate matches the unknown print` (a helper used again by the case tests).
  - `fingerprint pick right and wrong`.
  - Both games draw (GameTester).
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): phone unlock and fingerprint match puzzles`

### Task 6: Evidence Board and Log Reader puzzles

**Files:**
- Create: `lib/stories/puzzles/evidence_board/{evidence_board_logic,evidence_board_game}.dart` and `lib/stories/puzzles/log_reader/{log_reader_logic,log_reader_game}.dart`
- Modify: `story_puzzle.dart`
- Test: `test/stories/puzzles_e_test.dart`

**Interfaces:**
- **Evidence Board:**
  - `BoardCard { id, label, detail }`.
  - `EvidenceBoardConfig { List<BoardCard> clues; List<BoardCard> targets; Map<String,String> links /* clue → target */; }`.
  - `class EvidenceBoard { void link(String clue, String target); void unlink(String clue); bool submit() /* removes wrong links */; bool get correct; Map<String,String> links; }`. A target may take many clues.
  - Game: a corkboard with clue cards down the left and target cards down the right. Drag from a clue's pin to a target's pin to draw red string; tap a string's clue to remove it; a Check button.
- **Log Reader:**
  - `LogEntry { time /* 'HH:MM:SS' */, source /* 'Lift' | 'Door' | 'Smart-home' | 'Camera' */, text; bool suspicious; }`.
  - `LogReaderConfig { List<LogEntry> entries; }`.
  - `enum FlagResult { flagged, checksOut, already }`.
  - `class LogReader { FlagResult flag(int i); int get flagged; bool get solved /* every suspicious flagged */; }`.
  - Game: a scrolling list (drag to scroll) of entries, coloured by source; tap to flag; "That one checks out" shows for a wrong flag; a counter "Flagged x of N".

- [ ] **Step 1: Write failing tests:**
  - `board keeps right links, drops wrong ones`.
  - `a target can take several clues`.
  - `log reader solved only when all suspicious are flagged, wrong flags are harmless`.
  - Both games draw.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): evidence board and log reader puzzles`

### Task 7: Thriller shocks and sounds

**Files:**
- Modify: `tool/make_sounds.py`, `lib/services/sound.dart`, `lib/stories/ui/scare_overlay.dart`
- Test: extend `test/stories/scare_test.dart` and `test/stories/sound_test.dart`

**Interfaces:**
- **New `Sfx` values:** `phoneBuzz, ringtone, deleting, city, boarding, shutter, msgSent, msgPing`. `city` is a loopable ambience. The case screen plays `city` instead of `rain` when the case id is `'penthouse'`; add `StoryCase.ambience` (`Sfx`, default `Sfx.rain`).
- **New drawings in `_ScarePainter`:**
  - `phoneBuzz`: a phone shaking in the middle with a message bubble.
  - `deleting`: a progress bar "Deleting backup… 37%" with file icons vanishing.
  - `cctvFigure`: a grainy CCTV frame with a timestamp and a hooded figure.

  Loud versions play `Sfx.phoneBuzz` / `Sfx.deleting` / `Sfx.scare`.

- [ ] **Step 1: Write failing tests:** each new kind finishes on its own when loud; the new sounds have wav files; `StoryCase.ambience` defaults to rain.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Implement**, and run `python3 tool/make_sounds.py`. Existing wav files must stay byte-identical: add the new recipes after the old ones.
- [ ] **Step 4: Run** `flutter test test/stories`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): thriller shocks and city sounds`

### Task 8: The Penthouse Fall, chapters 1–3

**Files:**
- Create: the six files in `lib/stories/cases/penthouse/`
- Modify: `story_registry.dart`
- Test: `test/stories/penthouse_test.dart`

**Interfaces:**
- Consumes: everything above, and the Fixed IDs.
- Produces: `StoryCase buildPenthouseCase()` with:
  - `id: 'penthouse'`, title **The Penthouse Fall**;
  - tagline *"Kuala Lumpur, tonight. Thirty floors up, the lights go out for ten seconds."*;
  - the per-case wording from the Global Constraints, and `ambience: Sfx.city`;
  - the full `PhoneSetup`, the full evidence list and every room. Hotspots for later chapters can be added in Task 9.
- Time labels:

  | Chapter | `timeLabel` |
  |---|---|
  | 1 | `'12:20 am · 5h40 until the 6:00 flight'` |
  | 2 | `'1:00 am'` |
  | 3 | `'1:50 am'` |
  | 4 | `'2:40 am'` |
  | 5 | `'3:30 am'` |
  | 6 | `'4:30 am'` |
  | 7 | `'5:20 am · KLIA'` |

- [ ] **Step 1: Write failing tests:**
  - `case is valid` (until Task 10, a placeholder chapter 7 with an `AccuseStep`, and an accusation using only Ch 1–3 evidence).
  - `chapters 1-3 can be played with the intended answers`: a helper `playPenthouse(until, {silenceEveryone = false})`. It advances dialogue, inspects every hotspot, asks every good question, opens every seized-phone item (entering PINs from the data), and solves puzzle goals in order.
  - `p2 has exactly one matching print`.
  - `p5 pattern is completed by the smudge and the tip` (the smudge plus the tip's first dot make the full pattern).
  - `sofia's photo needs the lipstick glass first`.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Write the content** from the spec:
  - **Ch 1 The Balcony:** Dialogue (living room) → Explore (`living_room`, `balcony`; goals `p1_balcony`, `p2_rail_print`; the balcony hotspot "the rail" opens p2 and `requires: 'p1_balcony'`).
  - **Ch 2 The Party:** Dialogue → Explore (`living_room`; goals `e_camera_off`, `e_charger_photo`, `e_ryan_cuff`, `p3_timeline`) → `PuzzleStep('p4_lies')` → Dialogue.
  - **Ch 3 The Phone:** Dialogue → Explore (`study`, `living_room`; goals `p5_unlock`, `e_lawyer_msg`, `e_ryan_call`, `p6_shredder`; the shredder bin hotspot opens p6) → `ScareStep('s1_deleting')` → Dialogue.
  - **Chats for Ch 1–3:**
    - Aisyah: from the start.
    - Wong: after `p1_balcony`. His message after `p2_rail_print` attaches `e_not_danial` if it isn't already found.
    - The suspects: after Ch 2's opening dialogue (`Need(chapter: 1)`).
    - Sofia's good question "Did you take photos tonight?" has `need: {e_lipstick_glass}` and gives `e_charger_photo`.
    - Each suspect has at least one tempting bad question.
  - **`danial_phone` items:**
    - `e_lawyer_msg` (messages), `e_ryan_call` (calls), `e_invoice_deleted` (deleted);
    - plus at least 6 everyday items across its apps.
  - **Room drawings:** a modern glass penthouse with the city lights, a study, and the balcony railing with the skyline.
- [ ] **Step 4: Run** the tests plus `flutter analyze`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): The Penthouse Fall chapters 1-3`

### Task 9: The Penthouse Fall, chapters 4–6

**Files:**
- Modify: the files in `lib/stories/cases/penthouse/`
- Test: extend `test/stories/penthouse_test.dart`

- [ ] **Step 1: Write failing tests:**
  - `p3 timeline has exactly one solution from its clues`. Places: **Kitchen, Bar, Study, Lift lobby, Security office**. The answer at 11:58:

    | Person | Place |
    |---|---|
    | sofia | Lift lobby (leaving) |
    | kamal | Bar |
    | priya | Kitchen |
    | faiz | Security office |
    | ryan | Study (no witness) |

    The builder writes clue sentences that force exactly this, and the test turns them into rules and proves `LogicGrid.solutionsFor` returns one map, equal to the answer.
  - `p7 flags exactly the three suspicious entries from the spec`: the blackout at 11:58:02, the lock at 11:58:20, the camera off 11:45–12:10.
  - `p8 has four differences including the lock time`.
  - `p9 locker code is Faiz's staff number on his badge hotspot`.
  - `p10 matches ryan, and ryan's print equals the rail print from p2`.
  - `p11 key comes from the launch date`.
  - `p12 board needs the eight links`.
  - `chapters 1-6 can be played with the intended answers`.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Write the content:**
  - **Ch 4 The Building:** Dialogue → Explore (`security_office`, `lift_lobby`; goals `p7_logs`, `p8_edited`) → `ScareStep('s2_threat')` → `ScareStep('s3_hooded')` → Dialogue. The unknown contact appears with `Need(done: {'p8_edited'})` and the message "Stop digging, Inspector."
  - **Ch 5 The Money:** Dialogue → Explore (`basement`; goals `p9_locker`, `p10_phone_print`, `e_kamal_slip`, `e_priya_smarthome`).
    - Kamal's good question needs `e_lion_statement` and gives `e_kamal_slip`.
    - Priya's good question needs `e_charger_photo` and unlocks `priya_phone`, saying the PIN "2207" in the reply.
    - The `priya_phone` smart-home item gives `e_priya_smarthome`.
  - **Ch 6 The Board:** Dialogue → Explore (`incident_room`; goals `p11_lion_gate`, `p12_board`) → `ScareStep('s4_airport')` → Dialogue. Ryan's good question "Who owns Lion Gate Ventures?" needs `e_lion_owner` and gives `l_ryan_london`.
  - **The 8 board links:**

    | Clue | Target |
    |---|---|
    | cufflink | Ryan |
    | Ryan's open cuff | Ryan |
    | lipstick glass | Sofia |
    | camera off | Faiz |
    | RM 2,000 bribe | Lion Gate |
    | Lion Gate statement | Lion Gate |
    | Lion Gate owner | Ryan |
    | print on Priya's phone | Ryan |

    Targets: Ryan, Sofia, Faiz, Kamal, Priya, Lion Gate.
- [ ] **Step 4: Run** the tests. Expected: PASS.
- [ ] **Step 5: Commit** `feat(stories): The Penthouse Fall chapters 4-6`

### Task 10: The Gate (Ch 7), accusation, the no-dead-ends play-through

**Files:**
- Modify: the files in `lib/stories/cases/penthouse/`
- Test: extend `test/stories/penthouse_test.dart`

- [ ] **Step 1: Write failing tests:**
  - `the full case is valid` (the accusation from Fixed IDs, wrong lines for each innocent, a confession and an epilogue).
  - `play-through with the right accusation earns Sharp-eyed Detective`.
  - `play-through with every suspect silenced reaches the good ending`: `playPenthouse(99, silenceEveryone: true)` first asks every bad question for each suspect until silenced, then continues → reaches the `AccuseStep` with every needed evidence id; the right accusation → `finished`; the rating is `Lucky Guess`.
  - `wrong suspect and weak evidence fail`.
  - `accusation screen uses the locked-door title`.
- [ ] **Step 2: Run** them. Expected: FAIL.
- [ ] **Step 3: Write Ch 7:**
  - Dialogue at `klia_gate` (the boarding call), then the `AccuseStep`.
  - `wrongSuspect` lines for sofia, kamal, priya and faiz.
  - `weakEvidence`: Ryan's "You've got nothing, Inspector. My flight's boarding."
  - The confession: Ryan explains the money, Priya's phone, the blackout and the lock.
  - The epilogue: investors repaid, Faiz a witness, and Aisyah on the balcony at sunrise.
  - Remove the placeholder.
- [ ] **Step 4: Run** `flutter test` (the full suite) and `flutter analyze`. Expected: all pass, no issues.
- [ ] **Step 5: Commit** `feat(stories): The Penthouse Fall finale and accusation`

### Task 11: Rendered check, polish, walkthrough doc

**Files:**
- Modify: `test/stories/drawing_test.dart` (loop over both cases), anything the images show, and `docs/mystery-stories-walkthrough.md`

- [ ] **Step 1:** Extend `drawing_test.dart` to draw every room and puzzle of **every case in `allCases`**. Run it with `STORY_DUMP` set to the scratchpad folder.
- [ ] **Step 2:** Look at the Case 2 images (lens rooms, every new puzzle) and the phone screens (pump `PhoneScreen` and `ChatScreen` at 390×844 and capture them through a `RepaintBoundary`). Fix overlaps and clipping, adding a regression test for each layout bug found, like `dialogue_layout_test`.
- [ ] **Step 3:** Add a **Case 2** section to `docs/mystery-stories-walkthrough.md`, with the same structure as Case 1: flow, chapter table, room map, puzzle answers, chat tips (which questions are good and which are traps), seized-phone clues, accusation, and the truth.
- [ ] **Step 4: Run** `flutter test` and `flutter analyze`. Expected: all pass, no issues.
- [ ] **Step 5: Commit** `polish(stories): Penthouse Fall rendering fixes and walkthrough`
