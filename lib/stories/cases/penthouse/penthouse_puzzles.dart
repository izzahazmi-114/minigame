import '../../engine/case_data.dart';
import '../../puzzles/cipher/cipher_logic.dart';
import '../../puzzles/code_lock/code_lock_logic.dart';
import '../../puzzles/evidence_board/evidence_board_logic.dart';
import '../../puzzles/fingerprint/fingerprint_logic.dart';
import '../../puzzles/jigsaw/jigsaw_logic.dart';
import '../../puzzles/log_reader/log_reader_logic.dart';
import '../../puzzles/logic_grid/logic_grid_logic.dart';
import '../../puzzles/phone_unlock/phone_unlock_logic.dart';
import '../../puzzles/present/present_logic.dart';
import '../../puzzles/room_search/room_search_game.dart';
import '../../puzzles/spot_diff/spot_diff_logic.dart';

/// The print on the balcony rail, and (later) on Priya's phone screen.
const PrintFeatures killerPrint = PrintFeatures(PrintType.whorl, scar: true, ridges: 12);

/// The puzzles of The Penthouse Fall, chapters 1–3.
const Map<String, PuzzleSpec> penthousePuzzlesEarly = {
  'p1_balcony': PuzzleSpec(
    id: 'p1_balcony',
    title: 'The Balcony',
    intro: 'The police wrote "suicide". Six details on this balcony say otherwise. Move the magnifying glass and find them all.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'balcony_scene', targets: {'lipstick_glass', 'broken_phone', 'rail_scuffs', 'rail_print', 'lock_panel', 'cufflink'}),
    hints: [
      'Check the side table, the floor, the rail, the door and the planter.',
      'Look at the rail closely: its top bar and the glass. And the panel by the door.',
      'The six: the lipstick glass, the broken phone, the scuffs on the rail, the print on the glass, the lock panel, and the cufflink under the planter.',
    ],
    rewards: ['e_lipstick_glass', 'e_broken_phone', 'e_rail_scuffs', 'e_rail_print', 'e_lock_panel', 'e_cufflink'],
  ),
  'p2_rail_print': PuzzleSpec(
    id: 'p2_rail_print',
    title: 'The Print on the Rail',
    intro: "Is the print on the rail Danial's own? Compare it with his ten-print card: the pattern, the scar, the ridge count.",
    type: PuzzleType.fingerprint,
    config: FingerprintConfig(
      unknown: killerPrint,
      candidates: [
        PrintCandidate('d_rthumb', 'R. thumb', PrintFeatures(PrintType.loop, scar: false, ridges: 14)),
        PrintCandidate('d_rindex', 'R. index', PrintFeatures(PrintType.arch, scar: false, ridges: 10)),
        PrintCandidate('d_lthumb', 'L. thumb', PrintFeatures(PrintType.loop, scar: false, ridges: 13)),
        PrintCandidate('d_lindex', 'L. index', PrintFeatures(PrintType.whorl, scar: false, ridges: 12)),
      ],
      answer: FingerprintConfig.none,
      noneLabel: "Someone else's print",
    ),
    hints: [
      'Match all three features: pattern type, scar, and the number of ticks on the ruler.',
      "Danial's left index is a whorl with 12 ridges, but look for the scar.",
      "None of Danial's prints has a scar. The print belongs to someone else.",
    ],
    rewards: ['e_not_danial'],
  ),
  'p3_timeline': PuzzleSpec(
    id: 'p3_timeline',
    title: 'Who Was Where at 11:58?',
    intro: 'The lights went out at 11:58. Use what you know to place each guest at that moment. Only one arrangement fits.',
    type: PuzzleType.logicGrid,
    config: LogicGridConfig(
      people: ['sofia', 'kamal', 'priya', 'faiz', 'ryan'],
      places: ['Kitchen', 'Bar', 'Study', 'Lift lobby', 'Security office'],
      labels: {'sofia': 'Sofia', 'kamal': 'Kamal', 'priya': 'Priya', 'faiz': 'Faiz', 'ryan': 'Ryan'},
      clues: [
        'Each of them was in a different place at 11:58.',
        'The lift camera shows Sofia waiting for the lift, on her way out.',
        'Faiz says he never left his desk in the security office all shift.',
        'Kamal was not in the kitchen, and he kept well away from the study, where Ryan said he was.',
        'Priya was refilling the ice when the lights went out. The ice machine is in the kitchen.',
        'Ryan says he was in the study "on a call". Nobody saw him there.',
      ],
      answer: {'sofia': 'Lift lobby', 'kamal': 'Bar', 'priya': 'Kitchen', 'faiz': 'Security office', 'ryan': 'Study'},
    ),
    hints: [
      'Start with the people a clue places directly: Sofia, Faiz and Priya.',
      'Sofia: lift lobby. Faiz: security office. Priya: kitchen. That leaves Kamal two places, and he avoided one.',
      'Kamal: bar. Ryan: study, alone. The study is the only room with a door onto the balcony.',
    ],
    rewards: ['e_sofia_cleared', 'l_ryan_study'],
  ),
  'p4_lies': PuzzleSpec(
    id: 'p4_lies',
    title: 'Catch the Lies',
    intro: 'Two of these statements are false, and you can prove it. Pick a statement, then the evidence that breaks it.',
    type: PuzzleType.present,
    config: PresentConfig(
      statements: [
        Statement('faiz', 'All the cameras were on all night. I checked them myself.', contradictedBy: 'e_camera_off'),
        Statement('priya', 'My phone never left my hand all evening.', contradictedBy: 'e_charger_photo'),
        Statement('sofia', 'I left before the lights went out.'),
        Statement('kamal', 'I came to talk business. Nothing more.'),
      ],
      needed: 2,
    ),
    hints: [
      "Think about Faiz's own tablet, and the photo Sofia sent you.",
      "The tablet shows a camera off at 23:45. Sofia's photo shows Priya's phone on the study charger at 11:57.",
      "Show the camera list against Faiz, and Sofia's photo against Priya.",
    ],
    rewards: ['l_faiz_camera', 'e_priya_charger'],
  ),
  'p5_unlock': PuzzleSpec(
    id: 'p5_unlock',
    title: "Danial's Phone",
    intro: 'A pattern lock. The greasy smudge on the cracked glass shows most of the path. A note in the evidence bag gives the rest.',
    type: PuzzleType.phoneUnlock,
    config: PhoneUnlockConfig(pattern: [0, 1, 2, 4, 6], smudge: [1, 2, 4, 6], tip: 'Starts where our first office was: top left.'),
    hints: [
      'Follow the smudge, but where does it begin?',
      'The note says the pattern starts at the top-left dot.',
      'Top left, top middle, top right, centre, bottom left.',
    ],
  ),
  'p6_shredder': PuzzleSpec(
    id: 'p6_shredder',
    title: 'The Shredder',
    intro: 'Strips from the shredder bin. Put the page back together.',
    type: PuzzleType.jigsaw,
    config: JigsawConfig(
      rows: 3,
      cols: 3,
      lines: [
        'MAYBANK · PayLah Sdn Bhd · CLIENT FUNDS',
        '03/09  Transfer to LION GATE VENTURES  RM 1,500,000',
        '17/09  Transfer to LION GATE VENTURES  RM 2,500,000',
        'Total out: RM 4,000,000',
        "In Danial's handwriting: WHO IS LION GATE??",
      ],
      seed: 11,
    ),
    hints: [
      'Start with the corners: they have two straight edges.',
      'The bank name goes top left; the handwriting is at the bottom.',
      'Match the lines of print across each edge, row by row.',
    ],
    rewards: ['e_lion_statement'],
  ),
};

/// The puzzles of chapters 4–6.
const Map<String, PuzzleSpec> penthousePuzzlesLate = {
  'p7_logs': PuzzleSpec(
    id: 'p7_logs',
    title: 'The Logs',
    intro: 'Lift, doors, cameras and the smart-home, all in one list. Three entries don\'t fit what you know. Flag them.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('23:31:05', 'Door', 'Front door unlocked by Danial\'s phone', suspicious: false),
      LogEntry('23:40:44', 'Lift', 'Car 1: floor 30 → G', suspicious: false),
      LogEntry('23:45:10', 'Camera', 'Camera 30-C Corridor: OFF (switched at security desk)', suspicious: true),
      LogEntry('23:52:30', 'Smart-home', 'Bar fridge: door left open', suspicious: false),
      LogEntry('23:56:40', 'Lift', 'Car 2 called to floor 30', suspicious: false),
      LogEntry('23:58:02', 'Smart-home', 'Scene "Blackout" run from: Priya\'s iPhone', suspicious: true),
      LogEntry('23:58:12', 'Smart-home', 'Scene "Party" restored automatically', suspicious: false),
      LogEntry('23:58:20', 'Door', 'Balcony door LOCKED from: Priya\'s iPhone', suspicious: true),
      LogEntry('23:59:05', 'Lift', 'Car 2: floor 30 → G (1 passenger)', suspicious: false),
      LogEntry('00:10:00', 'Camera', 'Camera 30-C Corridor: ON', suspicious: false),
    ]),
    hints: [
      'Compare the logs with what you already know: the camera, the blackout, and where Priya\'s phone was.',
      'Priya\'s phone was on the study charger at 11:57. So who used it a minute later?',
      'Flag the camera switched off at 23:45:10, the "Blackout" at 23:58:02, and the balcony lock at 23:58:20.',
    ],
    rewards: ['e_blackout_cmd', 'e_lock_cmd'],
  ),
  'p8_edited': PuzzleSpec(
    id: 'p8_edited',
    title: 'The Edited Log',
    intro: 'The printed log from the front desk, and the raw backup from the server. Someone changed the printout. Tap every line that\'s different.',
    type: PuzzleType.spotDiff,
    config: SpotDiffConfig.lines(
      topLabel: 'Printed log (front desk)',
      bottomLabel: 'Raw backup (server)',
      topLines: [
        '23:40:44  Lift car 1      30 → G',
        '23:45:10  Camera 30-C     ON',
        '23:50:00  Balcony door    LOCKED',
        '23:52:30  Bar fridge      alert',
        '23:58:02  Lights          power dip',
        '23:59:05  Lift car 2      30 → G',
        '00:10:00  Camera 30-C     ON',
        'Edited by: (none)',
      ],
      bottomLines: [
        '23:40:44  Lift car 1      30 → G',
        '23:45:10  Camera 30-C     OFF',
        '23:58:20  Balcony door    LOCKED',
        '23:52:30  Bar fridge      alert',
        '23:58:02  Scene Blackout  Priya iPhone',
        '23:59:05  Lift car 2      30 → G',
        '00:10:00  Camera 30-C     ON',
        'Edited by: admin R.LEE  02:11',
      ],
    ),
    hints: [
      'Read the two lists side by side, line by line.',
      'Look at the camera at 23:45, the balcony door, the "power dip", and the last line.',
      'Four lines differ: the camera (ON vs OFF), the door time (23:50 vs 23:58:20), the "power dip", and "Edited by".',
    ],
    rewards: ['e_edited_log'],
  ),
  'p9_locker': PuzzleSpec(
    id: 'p9_locker',
    title: "Faiz's Locker",
    intro: 'A four-digit lock. Night guards use the number they write on every timesheet.',
    type: PuzzleType.codeLock,
    config: CodeLockConfig(length: 4, symbols: 10, answer: [3, 0, 7, 1], feedback: false, clue: 'The number on every timesheet he signs.'),
    hints: [
      'What number does a guard write on every timesheet?',
      'His staff number is on his badge, in the security office.',
      'Staff No. 3071: 3 0 7 1.',
    ],
    rewards: ['e_bribe'],
  ),
  'p10_phone_print': PuzzleSpec(
    id: 'p10_phone_print',
    title: "The Print on Priya's Phone",
    intro: "Dr. Wong lifted a print from Priya's phone screen. Compare it with everyone's prints.",
    type: PuzzleType.fingerprint,
    config: FingerprintConfig(
      unknown: killerPrint,
      candidates: [
        PrintCandidate('sofia', 'Sofia', PrintFeatures(PrintType.loop, scar: false, ridges: 12)),
        PrintCandidate('kamal', 'Kamal', PrintFeatures(PrintType.whorl, scar: false, ridges: 12)),
        PrintCandidate('priya', 'Priya', PrintFeatures(PrintType.arch, scar: true, ridges: 12)),
        PrintCandidate('faiz', 'Faiz', PrintFeatures(PrintType.whorl, scar: true, ridges: 9)),
        PrintCandidate('ryan', 'Ryan', killerPrint),
      ],
      answer: 'ryan',
    ),
    hints: [
      'Match the pattern first, then the scar, then the ridge count.',
      'Only three are whorls, and only two whorls have a scar.',
      'Ryan: a whorl, a scar, 12 ridges. The same as the rail.',
    ],
    rewards: ['e_ryan_print'],
  ),
  'p11_lion_gate': PuzzleSpec(
    id: 'p11_lion_gate',
    title: 'Who Owns Lion Gate?',
    intro: 'An email from Lion Gate\'s registry agent, in a simple shift code. Turn the wheel until it reads.',
    type: PuzzleType.cipher,
    config: CipherConfig(
      plain: 'Lion Gate Ventures Sdn Bhd. Sole director: Ryan Lee. Registered 2 January.',
      shift: 7,
      keyClue: 'The agent\'s note: "Key = the day PayLah went live." The launch poster is on the wall.',
    ),
    hints: [
      'The key is a day of the month.',
      'The launch poster says PayLah went live on 7 March.',
      'Turn the wheel to 7.',
    ],
    rewards: ['e_lion_owner'],
  ),
  'p12_board': PuzzleSpec(
    id: 'p12_board',
    title: 'The Evidence Board',
    intro: 'Pin a string from every clue to the person or company it points to. Get all eight right.',
    type: PuzzleType.evidenceBoard,
    config: EvidenceBoardConfig(
      clues: [
        BoardCard('cuff', 'Broken cufflink'),
        BoardCard('ryan_cuff', 'Open shirt cuff'),
        BoardCard('glass', 'Lipstick glass'),
        BoardCard('camera', 'Camera 30-C off'),
        BoardCard('bribe', 'RM 2,000 envelope'),
        BoardCard('statement', 'RM 4m bank transfers'),
        BoardCard('owner', 'Company registration'),
        BoardCard('phoneprint', "Print on Priya's phone"),
      ],
      targets: [
        BoardCard('ryan', 'Ryan Lee'),
        BoardCard('sofia', 'Sofia Rahman'),
        BoardCard('faiz', 'Faiz Ismail'),
        BoardCard('kamal', 'Encik Kamal'),
        BoardCard('priya', 'Priya Nair'),
        BoardCard('liongate', 'Lion Gate Ventures'),
      ],
      links: {
        'cuff': 'ryan',
        'ryan_cuff': 'ryan',
        'glass': 'sofia',
        'camera': 'faiz',
        'bribe': 'liongate',
        'statement': 'liongate',
        'owner': 'ryan',
        'phoneprint': 'ryan',
      },
    ),
    hints: [
      'Some clues point to a person, some to the company the money went to.',
      'The envelope and the bank transfers both came from Lion Gate. And the registration says who owns it.',
      'Ryan: cufflink, open cuff, registration, phone print. Sofia: glass. Faiz: camera. Lion Gate: envelope, transfers.',
    ],
    rewards: ['e_case_built'],
  ),
};

/// Every puzzle in the case.
const Map<String, PuzzleSpec> penthousePuzzles = {...penthousePuzzlesEarly, ...penthousePuzzlesLate};
