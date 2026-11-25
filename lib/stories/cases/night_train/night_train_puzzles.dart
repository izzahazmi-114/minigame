import 'dart:ui';

import '../../../services/sound.dart' show Sfx;
import '../../engine/case_data.dart';
import '../../puzzles/code_lock/code_lock_logic.dart';
import '../../puzzles/fingerprint/fingerprint_logic.dart';
import '../../puzzles/hide/hide_logic.dart';
import '../../puzzles/jigsaw/jigsaw_logic.dart';
import '../../puzzles/log_reader/log_reader_logic.dart';
import '../../puzzles/logic_grid/logic_grid_logic.dart';
import '../../puzzles/phone_unlock/phone_unlock_logic.dart';
import '../../puzzles/present/present_logic.dart';
import '../../puzzles/room_search/room_search_game.dart';
import '../../puzzles/sound_search/sound_search_logic.dart';
import '../../puzzles/timetable/timetable_logic.dart';

/// The Bintang Timur's timetable tonight, for the Timetable puzzle (P10).
const List<TimetableRow> nightTrainTimetable = [
  TimetableRow(id: 'kl', label: 'KL Sentral, departs', time: '10:00 pm'),
  TimetableRow(id: 'rwg', label: 'Rawang, stopped', time: '10:40–10:45 pm'),
  TimetableRow(id: 'tunnel', label: 'Berkelah Tunnel', time: '11:15–11:21 pm'),
  TimetableRow(id: 'tjm', label: 'Tanjung Malim, stopped', time: '11:30–11:33 pm'),
  TimetableRow(id: 'body', label: 'Body found, Cabin 7', time: '11:40 pm'),
  TimetableRow(id: 'ipoh', label: 'Ipoh, stopped', time: '1:30–1:40 am'),
  TimetableRow(id: 'tpg', label: 'Taiping, stopped', time: '2:45–2:48 am'),
  TimetableRow(id: 'signal', label: 'Signal stop', time: '3:20–3:50 am'),
  TimetableRow(id: 'btw', label: 'Butterworth, stopped', time: '4:30–4:45 am'),
  TimetableRow(id: 'aor', label: 'Alor Setar, stopped', time: '5:15–5:18 am'),
  TimetableRow(id: 'pbr', label: 'Padang Besar, arrives', time: '6:00 am'),
];

/// The dark Carriage B for the Hide puzzle (P12), seen from above: the A
/// end on the left, the door into D on the right, the aisle across the
/// middle. Berths B01–B05 and the toilet are above the aisle, B02–B06 and
/// the luggage rack below; the vestibule by the D door is open floor.
///
/// Roslan comes in from the A end and creeps down the aisle towards D,
/// stopping to shine his torch ahead. At the D door he stands facing it for
/// fifteen seconds, then turns, walks back to the toilet door, listens for
/// three beats facing down the aisle, and walks back to the A end. Moving
/// behind him is safe; moving in front of him, inside his beam, is not. The
/// way out opens when he turns his back on the D door.
const HideConfig nightTrainHideConfig = HideConfig(
  spots: [
    HideSpot(id: 'start', pos: Offset(-180, -55)),
    HideSpot(id: 'b01', pos: Offset(-110, -55)),
    HideSpot(id: 'b03', pos: Offset(-40, -55)),
    HideSpot(id: 'b05', pos: Offset(30, -55)),
    HideSpot(id: 'toilet', pos: Offset(100, -55)),
    HideSpot(id: 'b02', pos: Offset(-110, 55)),
    HideSpot(id: 'b04', pos: Offset(-40, 55)),
    HideSpot(id: 'b06', pos: Offset(30, 55)),
    HideSpot(id: 'rack', pos: Offset(100, 55)),
    HideSpot(id: 'vestibule', pos: Offset(145, 0), exposed: true),
    HideSpot(id: 'exit', pos: Offset(180, 0)),
  ],
  edges: [
    ('start', 'b01'), ('b01', 'b03'), ('b03', 'b05'), ('b05', 'toilet'),
    ('b01', 'b02'), ('b02', 'b04'), ('b04', 'b06'), ('b06', 'rack'),
    ('toilet', 'vestibule'), ('rack', 'vestibule'), ('vestibule', 'exit'),
  ],
  patrol: [
    // In the A-end doorway, torch down the carriage.
    PatrolStep(to: Offset(-200, 0), walk: 0, pause: 3, lookDeg: 0),
    PatrolStep(to: Offset(-110, 0), walk: 8, pause: 3),
    PatrolStep(to: Offset(-40, 0), walk: 8, pause: 3),
    PatrolStep(to: Offset(30, 0), walk: 8, pause: 3),
    // At the D door, facing it.
    PatrolStep(to: Offset(135, 0), walk: 9, pause: 15, lookDeg: 0),
    // The toilet door: he listens for three beats, facing down the aisle.
    PatrolStep(to: Offset(100, 0), walk: 3, pause: 3, lookDeg: 180),
    PatrolStep(to: Offset(-200, 0), walk: 20),
  ],
  patrolStart: Offset(-200, 0),
  start: 'start',
  exit: 'exit',
);

/// The puzzles of The Night Train, chapters 1–3.
const Map<String, PuzzleSpec> nightTrainPuzzlesEarly = {
  'p1_cabin7': PuzzleSpec(
    id: 'p1_cabin7',
    title: 'Cabin 7',
    intro: 'The door was chained from the inside, and the judge is dead. Six details in this cabin tell you how. Search by torchlight and find them all.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'cabin_7_scene', targets: {'door_chain', 'tea_cup', 'pill_bottle', 'connecting_door', 'latch_wool', 'clipping'}),
    hints: [
      'Check the door, the bunk, the floor, and the door you didn\'t come in by.',
      'Look at the chain on the main door, the cup and bottle by the bunk, and the connecting door to Cabin 6, latch and all.',
      'The six: the door chain, the tea cup, the pill bottle, the connecting door, the wool on its latch, and the clipping in his wallet.',
    ],
    rewards: ['e_chain', 'e_tea_cup', 'e_pill_bottle', 'e_connecting_door', 'e_wool', 'e_clipping'],
  ),
  'p2_briefcase': PuzzleSpec(
    id: 'p2_briefcase',
    title: 'The Judge\'s Briefcase',
    intro: 'A four-digit lock. A man who keeps his late wife\'s photo by his bed might use a date that mattered to them.',
    type: PuzzleType.codeLock,
    config: CodeLockConfig(length: 4, symbols: 10, answer: [1, 4, 0, 8], feedback: false, clue: 'The date on Aminah\'s photo: day, then month.'),
    hints: [
      'Look at the photo on the shelf in Cabin 7.',
      'He wrote a date on the corner of it, next to her name.',
      '"Aminah, 14·08": 1 4 0 8.',
    ],
    rewards: ['e_letters'],
  ),
  'p3_tunnel': PuzzleSpec(
    id: 'p3_tunnel',
    title: 'Who Was Where in the Tunnel?',
    intro: 'The Berkelah Tunnel, 11:15 to 11:21. Loud enough to cover anything. Use their statements to place each of them. Only one arrangement fits.',
    type: PuzzleType.logicGrid,
    config: LogicGridConfig(
      people: ['roslan', 'weijie', 'salmah', 'victor', 'nurul'],
      places: ['Dining car', 'Cabin 5', 'Carriage A corridor', 'Carriage B berth', 'Ticket rounds in B'],
      labels: {'roslan': 'Roslan', 'weijie': 'Wei Jie', 'salmah': 'Salmah', 'victor': 'Victor', 'nurul': 'Nurul'},
      clues: [
        'Each of them was in a different place in the tunnel.',
        'The counter boy served Salmah teh tarik all through the tunnel.',
        'Victor was typing in his own cabin, headphones on. Cabin 4 heard his keys through the wall.',
        'Nurul never left Carriage A, and attendants have no cabin of their own.',
        'Wei Jie\'s neighbour in B10 says he snored right through the tunnel.',
        'Roslan says he was on ticket rounds in Carriage B. B was asleep, so only his log says so.',
      ],
      answer: {'salmah': 'Dining car', 'victor': 'Cabin 5', 'nurul': 'Carriage A corridor', 'weijie': 'Carriage B berth', 'roslan': 'Ticket rounds in B'},
    ),
    hints: [
      'Start with the people someone else can vouch for: Salmah, Victor and Wei Jie.',
      'Salmah: the dining car. Victor: Cabin 5. Wei Jie: his berth. Nurul stayed in Carriage A, and Cabin 5 is taken.',
      'Nurul: the Carriage A corridor. Roslan: ticket rounds in B, on his own word.',
    ],
    rewards: ['e_tunnel_cleared', 'e_nurul_corridor'],
  ),
  'p4_lies': PuzzleSpec(
    id: 'p4_lies',
    title: 'Catch the Lies',
    intro: 'Two of these statements are false, and you can prove it. Pick a statement, then the evidence that breaks it.',
    type: PuzzleType.present,
    config: PresentConfig(
      statements: [
        Statement('weijie', 'I never went near Uncle\'s cabin tonight.', contradictedBy: 'e_order_pad'),
        Statement('victor', 'I\'ve never met the judge. I\'m just going north.', contradictedBy: 'e_victor_notebook'),
        Statement('salmah', 'I hated him. I won\'t pretend I didn\'t.'),
        Statement('nurul', 'I left his tea at the door at 10:50 and knocked.'),
      ],
      needed: 2,
    ),
    hints: [
      'Think about what Nurul wrote on her order pad, and what Victor left lying open.',
      'The order pad puts the nephew in Cabin 7 at 10:50. Victor\'s notebook is all about the judge\'s old case.',
      'Show the order pad against Wei Jie, and Victor\'s notebook against Victor.',
    ],
    rewards: ['l_weijie_cabin', 'l_victor_judge'],
  ),
  'p5_cabin6': PuzzleSpec(
    id: 'p5_cabin6',
    title: 'Cabin 6',
    intro: 'Nobody slept in this cabin tonight. Five details say somebody was in it anyway. Search by torchlight and find them all.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'cabin_6_scene', targets: {'bunk_made', 'booking_card', 'boot_print', 'door_handle', 'brass_dust'}),
    hints: [
      'Check the bunk, the door holder, the floor, and the connecting door.',
      'The connecting door has a handle and a keyhole on this side. Look at both, and at the floor in front of it.',
      'The five: the made bunk, the booking card, the boot print, the print on the door handle, and the brass dust under the keyhole.',
    ],
    rewards: ['e_bunk_made', 'e_booking_card', 'e_boot_print', 'e_door_print', 'e_brass_dust', 'e_door_entry'],
  ),
  'p6_doorlog': PuzzleSpec(
    id: 'p6_doorlog',
    title: 'Carriage A Door Log',
    intro: 'Every keycard lock in Carriage A writes down who opened it. Three entries don\'t fit what you know. Flag them.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('21:52:10', 'Check-in', 'Cabin 7 check-in: Datuk Rahim Othman', suspicious: false),
      LogEntry('21:55:42', 'Check-in', 'Cabin 3 check-in: Tan Mei Ling', suspicious: false),
      LogEntry('21:58:00', 'Check-in', 'Cabin 5 check-in: Victor Chan', suspicious: false),
      LogEntry('22:00:00', 'Check-in', 'Departure. Cabin 6 check-in: none (booked: R. Hassan)', suspicious: true),
      LogEntry('22:31:15', 'Door', 'Cabin 5 opened: guest card', suspicious: false),
      LogEntry('22:47:05', 'Door', 'Cabin 3 opened: guest card', suspicious: false),
      LogEntry('23:16:04', 'Door', 'Cabin 6 opened: STAFF-02', suspicious: true),
      LogEntry('23:20:51', 'Door', 'Cabin 6 opened: STAFF-02', suspicious: true),
      LogEntry('23:40:12', 'Door', 'Cabin 7 opened: STAFF-01 (chain on)', suspicious: false),
      LogEntry('01:04:20', 'Door', 'Cabin 6 opened: STAFF-01', suspicious: false),
    ]),
    hints: [
      'Which cabin had no passenger at all tonight? Look at every line about it.',
      'Cabin 6 was empty. So who opened it, and when? And did anyone ever check in?',
      'Flag the missing Cabin 6 check-in, and STAFF-02 opening Cabin 6 at 23:16 and 23:20, in the tunnel.',
    ],
    rewards: ['e_staff02'],
  ),
};

/// The puzzles of chapters 4–6.
const Map<String, PuzzleSpec> nightTrainPuzzlesLate = {
  'p7_van': PuzzleSpec(
    id: 'p7_van',
    title: 'In the Luggage Van',
    intro: 'Somewhere among the parcels, a phone is buzzing. Move your torch. The closer you get, the louder it is (watch the ring and the bar). Tap where it comes from.',
    type: PuzzleType.soundSearch,
    config: SoundSearchConfig(target: Offset(120, 190), roomArt: 'nt_luggage_van', sound: Sfx.phoneBuzz),
    hints: [
      'It\'s low down, on the floor. Not up on the parcels.',
      'It\'s behind the post-bag cages on the right-hand wall.',
      'Search the floor at the bottom of the right-hand cages, near the corner.',
    ],
    rewards: ['e_nurul_found'],
  ),
  'p8_nurul_phone': PuzzleSpec(
    id: 'p8_nurul_phone',
    title: 'Nurul\'s Phone',
    intro: 'A pattern lock. The smudge on the glass shows most of the path. Her lock-screen photo is of her bracelet, its charms laid out on the counter.',
    type: PuzzleType.phoneUnlock,
    config: PhoneUnlockConfig(pattern: [6, 3, 0, 4, 8, 5, 2], smudge: [3, 0, 4, 8, 5], tip: 'Lock screen: her charms make an N, from the bottom left.'),
    hints: [
      'The charms on her bracelet make a letter. Her letter.',
      'N for Nurul. Start at the bottom left, and go up first.',
      'Bottom left, middle left, top left, centre, bottom right, middle right, top right.',
    ],
  ),
  'p9_diary': PuzzleSpec(
    id: 'p9_diary',
    title: 'The Judge\'s Diary',
    intro: 'Torn pages from the pantry bin, in the judge\'s hand. Put his last entry back together.',
    type: PuzzleType.jigsaw,
    config: JigsawConfig(
      rows: 3,
      cols: 3,
      lines: [
        'Bintang Timur, northbound. For Aminah.',
        'Same train, same date, every year.',
        'This year, the inspector.',
        'I know that face.',
        "Rosli's eyes.",
      ],
      seed: 23,
    ),
    hints: [
      'Start with the corners: they have two straight edges.',
      'The train\'s name goes top left. The shortest line is at the bottom.',
      'Match the lines of ink across each edge, row by row.',
    ],
    rewards: ['e_diary'],
  ),
  'p10_timetable': PuzzleSpec(
    id: 'p10_timetable',
    title: 'The Timetable',
    intro: 'Roslan\'s ticket log against the train\'s timetable. Three of his entries can\'t be true. Tap an entry, then the stop or ticket that disproves it.',
    type: PuzzleType.timetable,
    config: TimetableConfig(
      rows: nightTrainTimetable,
      entries: [
        TimetableEntry(id: 'log_a3', text: '10:05 pm · cabin A3 · punched'),
        TimetableEntry(id: 'log_b20', text: '10:42 pm · seat B20 · punched'),
        TimetableEntry(id: 'log_b14', text: '11:12 pm · seat B14 · punched', isFalse: true),
        TimetableEntry(id: 'log_a5', text: '11:18 pm · cabin A5 · punched', isFalse: true),
        TimetableEntry(id: 'log_b09', text: '11:25 pm · seat B09 · punched', isFalse: true),
        TimetableEntry(id: 'log_b02', text: '11:36 pm · seat B02 · punched'),
      ],
      proofs: [
        TimetableProof(id: 'pr_b14', label: "Salmah's stub: B14, stamped RWG"),
        TimetableProof(id: 'pr_a5', label: "Victor's stub: A5, stamped TJM"),
        TimetableProof(id: 'pr_b09', label: "Wei Jie's ticket: B09, never punched"),
      ],
      accepted: {
        'log_b14': {'pr_b14', 'rwg'},
        'log_a5': {'pr_a5', 'tjm'},
        'log_b09': {'pr_b09'},
      },
    ),
    hints: [
      'A stamp shows the station where the ticket was punched. Which seats in his log have stubs you\'ve seen?',
      'B14 is Salmah\'s, stamped at Rawang. A5 is Victor\'s, stamped at Tanjung Malim. B09 is Wei Jie\'s, never punched. When was the train at each station?',
      'Pair 11:12 B14 with Salmah\'s stub (or Rawang), 11:18 A5 with Victor\'s stub (or Tanjung Malim), and 11:25 B09 with Wei Jie\'s ticket.',
    ],
    rewards: ['l_roslan_log'],
  ),
  'p11_door_print': PuzzleSpec(
    id: 'p11_door_print',
    title: 'The Door Print',
    intro: 'The print you lifted from the Cabin 6 handle of the connecting door, and the five you took to rule people out. Compare the pattern, the ridge break and the ridge count. Which one matches?',
    type: PuzzleType.fingerprint,
    config: FingerprintConfig(
      unknown: PrintFeatures(PrintType.arch, scar: true, ridges: 11),
      candidates: [
        PrintCandidate('weijie', 'Wei Jie', PrintFeatures(PrintType.arch, scar: false, ridges: 11)),
        PrintCandidate('salmah', 'Salmah', PrintFeatures(PrintType.loop, scar: true, ridges: 11)),
        PrintCandidate('roslan', 'Roslan', PrintFeatures(PrintType.arch, scar: true, ridges: 11)),
        PrintCandidate('victor', 'Victor', PrintFeatures(PrintType.whorl, scar: false, ridges: 9)),
        PrintCandidate('nurul', 'Nurul', PrintFeatures(PrintType.arch, scar: true, ridges: 14)),
      ],
      answer: 'roslan',
    ),
    hints: [
      'Dr. Wong: start with the pattern. The door print is an arch, not a loop or a whorl.',
      'Three of them are arches. Now look for the break in a ridge, then count the ridges.',
      'An arch, a ridge break, eleven ridges. Only Roslan\'s card matches.',
    ],
    rewards: ['e_roslan_print'],
  ),
  'p12_hide': PuzzleSpec(
    id: 'p12_hide',
    title: 'Lights Out',
    intro: 'Carriage B, pitch dark. Roslan is coming down the aisle with a torch. Get from the A end to the door into D, where the guard\'s radio is. Tap a berth next to you to creep to it. Stay out of his beam.',
    type: PuzzleType.hide,
    config: nightTrainHideConfig,
    hints: [
      'Watch his torch, not him. Move only when the beam points away.',
      "He stops at the toilet door and listens for three beats. Don't move then.",
      'Let him pass you. Then follow behind him along the top row, one berth at a time, to the toilet at the far end. Stay there while he faces the D door. The moment he turns back down the aisle, go: the open floor by the door, then through.',
    ],
    rewards: ['e_slipped_past'],
  ),
};

/// Every puzzle in the case.
const Map<String, PuzzleSpec> nightTrainPuzzles = {...nightTrainPuzzlesEarly, ...nightTrainPuzzlesLate};
