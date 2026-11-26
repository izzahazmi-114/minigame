import '../../../services/sound.dart' show Sfx;
import '../../engine/case_data.dart';
import '../../puzzles/call_tagger/call_tagger_logic.dart';
import '../../puzzles/cipher/cipher_logic.dart';
import '../../puzzles/code_lock/code_lock_logic.dart';
import '../../puzzles/log_reader/log_reader_logic.dart';
import '../../puzzles/logic_grid/logic_grid_logic.dart';
import '../../puzzles/match/match_logic.dart';
import '../../puzzles/room_search/room_search_game.dart';
import '../../puzzles/switches/switches_logic.dart';
import '../../puzzles/timetable/timetable_logic.dart';

/// The 2:10 call as it went out on air: 41 seconds, cut by the line
/// dropping. The backup in Chapter 5 is the same call, uncut.
const List<CallTag> daCallTags = [
  CallTag('voice', 'A woman\'s voice'),
  CallTag('rain', 'Rain'),
  CallTag('knock', 'Knocking'),
  CallTag('chime', 'Two-note chime'),
  CallTag('train', 'A train'),
  CallTag('drop', 'Line drops'),
  CallTag('thunder', 'Thunder'),
  CallTag('horn', 'Car horn'),
];

const CallTaggerConfig daAiredCall = CallTaggerConfig(
  length: 41,
  tags: daCallTags,
  events: [
    CallEvent(at: 1, tag: 'rain', caption: 'Rain, steady, on a window', sfx: Sfx.rain),
    CallEvent(at: 6, tag: 'voice', caption: 'Kak Liza: "Rina… he\'s here."', sfx: Sfx.whisper),
    CallEvent(at: 12, tag: 'chime', caption: 'Two soft notes, far off', sfx: Sfx.stationChime),
    CallEvent(at: 14.5, tag: 'train', caption: 'A low rumble, coming and going', sfx: Sfx.trainRumble),
    CallEvent(at: 22, tag: 'knock', caption: 'Banging on a door', sfx: Sfx.thud),
    CallEvent(at: 41, tag: 'drop', caption: 'The line goes dead', sfx: Sfx.radioStatic),
  ],
);

/// The puzzles of chapters 1–3.
const Map<String, PuzzleSpec> deadAirPuzzlesEarly = {
  'p1_board': PuzzleSpec(
    id: 'p1_board',
    title: 'The Board',
    intro: 'Midnight in a minute. Bring the desk up so PJ hears you, your callers, and the station jingle, and nothing from the booth.',
    type: PuzzleType.switches,
    config: SwitchesConfig(
      switchLabels: ['Mic', 'Phone line', 'Jingle', 'Talkback'],
      rules: [
        SwitchRule('Your voice on air', {0: true, 3: false}),
        SwitchRule('Callers on air', {1: true, 3: false}),
        SwitchRule('The jingle over your voice', {0: true, 2: true}),
      ],
    ),
    hints: [
      'Each light says which faders it needs. The talkback is only for the studio, never for the listeners.',
      'Talkback must be down for your voice and the callers. The jingle needs your mic up too.',
      'Mic up, phone line up, jingle up, talkback down.',
    ],
    rewards: ['e_show_live'],
  ),
  'p2_call': PuzzleSpec(
    id: 'p2_call',
    title: 'The Call',
    intro: 'Friday, 2:10 am, line one, from the logger. Forty-one seconds. Scrub through it and tag every sound you hear, at the moment you hear it.',
    type: PuzzleType.callTagger,
    config: daAiredCall,
    hints: [
      'Play it from the start. Every sound shows as a line of words above the timeline, even with the sound off.',
      'There are six: rain from the very start, her voice, a chime and a train close together, a knock, and the end.',
      'Rain at 0:01, her voice at 0:06, the chime at 0:12, the train at 0:14, the knock at 0:22, the line drops at 0:41.',
    ],
    rewards: ['e_call_tagged'],
  ),
  'p3_flat': PuzzleSpec(
    id: 'p3_flat',
    title: 'Kak Liza\'s Flat',
    intro: 'The police have been and gone. Four things here say what Kak Liza was doing in her last week. Find them.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'liza_flat', targets: {'requests_book', 'accounts_folder', 'spare_key', 'door_chain'}),
    hints: [
      'Look by the radio, at her desk, at the front door and on the floor.',
      'Her notebook is by the radio. Her folder is on the desk. Look at the door chain, and under the shoe rack.',
      'The four: the requests notebook, the accounts folder, the unbroken door chain, and the spare key under the shoe rack.',
    ],
    rewards: ['e_requests_book', 'e_accounts_gap', 'e_door_chain', 'e_spare_key'],
  ),
  'p4_winners': PuzzleSpec(
    id: 'p4_winners',
    title: 'The Winners',
    intro: 'A year of Friday contests, five winners. Kak Liza\'s file has the names but the prize list has come loose. Put every winner with their prize.',
    type: PuzzleType.logicGrid,
    config: LogicGridConfig(
      people: ['ahmad_rosli', 'nor_rosli', 'siti_rosli', 'mei_ling', 'haziq'],
      places: ['RM 500 (Feb)', 'RM 500 (May)', 'RM 500 (Aug)', 'Concert tickets', 'Hamper'],
      labels: {'ahmad_rosli': 'Ahmad Rosli', 'nor_rosli': 'Nor Rosli', 'siti_rosli': 'Siti Rosli', 'mei_ling': 'Tan Mei Ling', 'haziq': 'Haziq Omar'},
      clues: [
        'Each winner won one prize.',
        'Every cash prize went to somebody called Rosli.',
        'Mei Ling went to the concert.',
        'Ahmad Rosli won in the middle of the year.',
        'Siti Rosli won after Nor Rosli did.',
      ],
      answer: {'ahmad_rosli': 'RM 500 (May)', 'nor_rosli': 'RM 500 (Feb)', 'siti_rosli': 'RM 500 (Aug)', 'mei_ling': 'Concert tickets', 'haziq': 'Hamper'},
    ),
    hints: [
      'Start with the cash. Only three people can have won it.',
      'Mei Ling had the tickets, so Haziq had the hamper. Ahmad won in May.',
      'Ahmad: May. Nor: February. Siti: August. Mei Ling: the tickets. Haziq: the hamper.',
    ],
    rewards: ['e_rosli_winners'],
  ),
  'p5_payouts': PuzzleSpec(
    id: 'p5_payouts',
    title: 'The Payouts',
    intro: 'Kak Liza\'s ledger of every contest payout this year. Some of this money went somewhere it shouldn\'t. Flag those lines.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('14 Feb', 'Payout', 'RM 500 to N. Rosli, Maybank ...4471', suspicious: true),
      LogEntry('02 Mar', 'Courier', 'Hamper sent to H. Omar, Kepong', suspicious: false),
      LogEntry('20 May', 'Payout', 'RM 500 to A. Rosli, Maybank ...4471', suspicious: true),
      LogEntry('11 Jun', 'Courier', 'Two concert tickets to T. M. Ling, Subang', suspicious: false),
      LogEntry('30 Jun', 'Station', 'Studio mic repair, RM 380', suspicious: false),
      LogEntry('15 Aug', 'Payout', 'RM 500 to S. Rosli, CIMB ...9026, same address as N. Rosli', suspicious: true),
      LogEntry('01 Sep', 'Station', 'Teh tarik for the night shift, RM 42 (Jai)', suspicious: false),
    ]),
    hints: [
      'Three people won the cash. Look at where each one was paid.',
      'Two different winners, one account ending 4471. And one more lives at the same address.',
      'Flag the three cash payouts: 14 Feb, 20 May and 15 Aug.',
    ],
    rewards: ['e_contest_fraud'],
  ),
};

/// The backup of last Friday's screened call, from the Sunday mirror: the
/// same call, uncut. It keeps going where the aired one dropped.
const CallTaggerConfig daBackupCall = CallTaggerConfig(
  length: 60,
  tags: [...daCallTags, CallTag('man', 'A man\'s voice')],
  compareTo: daAiredCall,
  events: [
    CallEvent(at: 1, tag: 'rain', caption: 'Rain, steady, on a window', sfx: Sfx.rain),
    CallEvent(at: 6, tag: 'voice', caption: 'Kak Liza: "Rina… he\'s here."', sfx: Sfx.whisper),
    CallEvent(at: 12, tag: 'chime', caption: 'Two soft notes, far off', sfx: Sfx.stationChime),
    CallEvent(at: 14.5, tag: 'train', caption: 'A low rumble, coming and going', sfx: Sfx.trainRumble),
    CallEvent(at: 22, tag: 'knock', caption: 'Banging on a door', sfx: Sfx.thud),
    CallEvent(at: 47, tag: 'man', caption: 'A man, gently: "Kak Liza, breathe. I\'m here."', sfx: Sfx.whisper),
  ],
);

/// The puzzles of chapters 4–6.
const Map<String, PuzzleSpec> deadAirPuzzlesLate = {
  'p6_what_call_says': PuzzleSpec(
    id: 'p6_what_call_says',
    title: 'What the Call Says',
    intro: 'Everything you heard on the call says something about the night it was made. Three of those things can\'t be true of Friday night at 2:10. Pick each one, then what disproves it.',
    type: PuzzleType.timetable,
    config: TimetableConfig(
      rows: [
        TimetableRow(id: 'r_last', label: 'Last train, Taman Paramount (this Friday)', time: '11:58 pm'),
        TimetableRow(id: 'r_first', label: 'First train, Saturday', time: '6:00 am'),
        TimetableRow(id: 'r_concert', label: 'Concert service (last Friday only)', time: 'till 2:00 am'),
      ],
      entries: [
        TimetableEntry(id: 'c_voice', text: 'Kak Liza\'s own voice, frightened'),
        TimetableEntry(id: 'c_train', text: 'A train stops at Taman Paramount, chime and all', isFalse: true),
        TimetableEntry(id: 'c_rain', text: 'Heavy rain on her window', isFalse: true),
        TimetableEntry(id: 'c_knock', text: 'Somebody banging on her door', isFalse: true),
        TimetableEntry(id: 'c_drop', text: 'The line drops after 41 seconds'),
      ],
      proofs: [
        TimetableProof(id: 'pr_weather', label: 'MetMalaysia: PJ dry all Friday night'),
        TimetableProof(id: 'pr_laundry', label: 'Her laundry, dry on Saturday'),
        TimetableProof(id: 'pr_neighbour', label: 'Neighbour: "Quiet, not like the Friday before"'),
      ],
      accepted: {
        'c_train': {'r_last'},
        'c_rain': {'pr_weather', 'pr_laundry'},
        'c_knock': {'pr_neighbour'},
      },
    ),
    hints: [
      'Her voice and the line dropping could happen on any night. Look at the sounds around her.',
      'Trains, rain and the door. Check each against the timetable, the weather and what her neighbour heard.',
      'The train against the 11:58 last train; the rain against the weather record or the dry laundry; the knock against the neighbour.',
    ],
    rewards: ['e_another_night'],
  ),
  'p7_requests': PuzzleSpec(
    id: 'p7_requests',
    title: 'The Last Request',
    intro: 'Kak Liza\'s last request, for this Friday, in the code she made up to teach Aina spelling. Turn the wheel until it reads.',
    type: PuzzleType.cipher,
    config: CipherConfig(plain: 'Ask Rina about the contests', shift: 4, keyClue: 'Aina: "Shift every letter along. Four, for the four of us at home."'),
    hints: [
      'Every letter has been moved along the alphabet by the same amount.',
      'Aina says how far: one step for each of them at home.',
      'Shift back by four. It starts "Ask Rina".',
    ],
    rewards: ['e_code_message'],
  ),
  'p8_backup': PuzzleSpec(
    id: 'p8_backup',
    title: 'The Sunday Mirror',
    intro: 'The backup drive\'s copy of the logger, from last Friday to this Sunday. Something here was never heard on air, and something was deleted. Flag them.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('Last Fri 01:12', 'Line 1', 'Aired: Uncle Rahman (taxi), 3 min', suspicious: false),
      LogEntry('Last Fri 01:30', 'Line 1', 'Aired: Kak Liza (SS2), song request, 2 min', suspicious: false),
      LogEntry('Last Fri 01:52', 'Screen', 'Kak Liza (SS2), 3 min 41 s. Not aired', suspicious: true),
      LogEntry('Last Fri 02:20', 'Line 2', 'Aired: Priya (Assunta), 1 min', suspicious: false),
      LogEntry('This Fri 02:10', 'Line 1', 'Aired: Kak Liza (SS2), 41 s', suspicious: false),
      LogEntry('This Sat 07:05', 'Logger', 'fri_0152_screen.wav deleted by JAI', suspicious: true),
      LogEntry('This Sun 03:00', 'Mirror', 'Weekly copy done. 1 file kept that the logger no longer has', suspicious: false),
    ]),
    hints: [
      'Every call comes through the screen first. Which of Kak Liza\'s calls never went out?',
      'One call from her number was screened and never aired. And someone deleted its file the morning after she died.',
      'Flag last Friday 01:52 (screened, not aired) and this Saturday 07:05 (deleted by JAI).',
    ],
    rewards: ['e_screened_call'],
  ),
  'p9_same_call': PuzzleSpec(
    id: 'p9_same_call',
    title: 'Same Call',
    intro: 'The screened call from the mirror, with the call you heard on air drawn faintly behind it. Tag every sound in it.',
    type: PuzzleType.callTagger,
    config: daBackupCall,
    hints: [
      'The start lines up with the aired call exactly. Tag those first.',
      'At 0:41, where the aired call dropped, this one keeps going. Listen past it.',
      'Rain 0:01, her voice 0:06, chime 0:12, train 0:14, knock 0:22, and a man\'s voice at 0:47.',
    ],
    rewards: ['e_recordings_match'],
  ),
  'p10_signed_in': PuzzleSpec(
    id: 'p10_signed_in',
    title: 'Signed In',
    intro: 'Pak Mat\'s visitors\' book for Friday night. Four sign-ins, no names, just keys and times. Match each one to the person.',
    type: PuzzleType.match,
    config: MatchConfig(
      prompt: 'Who signed in at each time?',
      left: [
        MatchItem('hasnah', 'Puan Hasnah', detail: 'Came back for papers before a meeting.'),
        MatchItem('yam', 'Kak Yam', detail: 'Cleans the third floor on Fridays.'),
        MatchItem('rina', 'You', detail: 'In just before the show, always the studio key.'),
        MatchItem('jai', 'Jai', detail: 'Has the only key to the booth.'),
      ],
      right: [
        MatchItem('t_1810', '6:10 pm, office key', detail: '"Back in 10 min. H."'),
        MatchItem('t_2100', '9:00 pm, store-room key', detail: 'Mop, bucket.'),
        MatchItem('t_2341', '11:41 pm, studio key', detail: 'Says hello to Pak Mat.'),
        MatchItem('t_2338', '11:38 pm, booth key', detail: 'In a hurry. "Parking full."'),
      ],
      answer: {'hasnah': 't_1810', 'yam': 't_2100', 'rina': 't_2341', 'jai': 't_2338'},
    ),
    hints: [
      'Each person uses their own key.',
      'Only one person has the booth key. You always use the studio key.',
      'Hasnah 6:10, Kak Yam 9:00, Jai 11:38, you 11:41. Not half past ten.',
    ],
    rewards: ['l_jai_arrival'],
  ),
  'p11_phone': PuzzleSpec(
    id: 'p11_phone',
    title: 'Her Phone',
    intro: 'Kak Liza\'s phone, in a plastic bag behind the transmitter. Four digits.',
    type: PuzzleType.codeLock,
    config: CodeLockConfig(length: 4, symbols: 10, answer: [2, 0, 1, 0], feedback: true, clue: 'Aina: "The same four digits for everything. The year she made the code up for me."'),
    hints: [
      'Aina told you she used one code for everything.',
      'It\'s a year: the year Kak Liza made up the code for Aina.',
      '2010.',
    ],
    rewards: ['e_liza_phone'],
  ),
};

const Map<String, PuzzleSpec> deadAirPuzzles = {...deadAirPuzzlesEarly, ...deadAirPuzzlesLate};
