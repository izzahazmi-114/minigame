import '../../engine/case_data.dart';
import '../../puzzles/cipher/cipher_logic.dart';
import '../../puzzles/jigsaw/jigsaw_logic.dart';
import '../../puzzles/log_reader/log_reader_logic.dart';
import '../../puzzles/logic_grid/logic_grid_logic.dart';
import '../../puzzles/match/match_logic.dart';
import '../../puzzles/present/present_logic.dart';
import '../../puzzles/room_search/room_search_game.dart';
import '../../puzzles/spot_diff/spot_diff_logic.dart';
import '../../puzzles/timetable/timetable_logic.dart';

/// The puzzles of Unit 9-01, chapters 1–4.
const Map<String, PuzzleSpec> unit901PuzzlesEarly = {
  'p1_pitch': PuzzleSpec(
    id: 'p1_pitch',
    title: 'The Pitch',
    intro: 'Seri Damai Homes want three things said about their new township. You wrote a tagline for each. Match every brand value to its tagline.',
    type: PuzzleType.match,
    config: MatchConfig(
      prompt: 'Match each of the client\'s brand values to the tagline you wrote for it.',
      left: [
        MatchItem('family', 'Family', detail: 'Homes big enough to grow up in.'),
        MatchItem('safety', 'Safety', detail: 'Guarded, gated, lit at night.'),
        MatchItem('green', 'Green living', detail: 'A park at every corner.'),
      ],
      right: [
        MatchItem('t_story', '"Room for every chapter."', detail: 'For the kids, the grandparents, and whoever comes next.'),
        MatchItem('t_sleep', '"Sleep easy. We\'re awake."', detail: 'For the night shift at the gate.'),
        MatchItem('t_trees', '"Wake up to the trees."', detail: 'For the view from every window.'),
      ],
      answer: {'family': 't_story', 'safety': 't_sleep', 'green': 't_trees'},
    ),
    hints: [
      'Each tagline was written for one value. Read the small print under it.',
      'The guards at the gate are awake at night. The trees are outside the window.',
      'Family goes with "Room for every chapter", Safety with "Sleep easy", Green living with "Wake up to the trees".',
    ],
    rewards: ['e_pitch_won'],
  ),
  'p2_case_against': PuzzleSpec(
    id: 'p2_case_against',
    title: 'The Case Against You',
    intro: 'Inspector Tan lays out five reasons he thinks you killed Hairul Nizam. Most of them you can\'t answer yet. Break one: pick a point, then the evidence that explains it.',
    type: PuzzleType.present,
    config: PresentConfig(
      statements: [
        Statement('tan', 'Uncle Teoh saw you go into 9-02 at 12:12, in white.'),
        Statement('tan', 'Your cardigan has his blood on the cuff.'),
        Statement('tan', 'Your hair clip was on the floor beside him.'),
        Statement('tan', 'Your prints are on his door and his doorbell.', contradictedBy: 'e_parcel_note'),
        Statement('tan', 'His file has your car circled: "She did it."'),
      ],
      needed: 1,
    ),
    hints: [
      'You did touch his door that night. Why?',
      'Something of his was left at your door, and your phone told you when.',
      'Show the parcel notification against the prints on his door.',
    ],
    rewards: ['e_teoh_log', 'e_cardigan_blood', 'e_clip_by_body', 'e_page_one', 'e_prints_explained'],
  ),
  'p3_midnight': PuzzleSpec(
    id: 'p3_midnight',
    title: 'Midnight on Floor 9',
    intro: 'Friday, around midnight. Five residents of Floor 9 have each told the police where they were. Place every one of them. Only one arrangement fits.',
    type: PuzzleType.logicGrid,
    config: LogicGridConfig(
      people: ['anis', 'danish', 'mira', 'teoh', 'zafran'],
      places: ['Asleep at home', 'Streaming', 'At the hospital', 'At his door, 12:10', 'Condo gym till 12:15'],
      labels: {'anis': 'You', 'danish': 'Danish', 'mira': 'Kak Mira', 'teoh': 'Uncle Teoh', 'zafran': 'Zafran'},
      clues: [
        'Each of them gave a different account.',
        'Kak Mira says she was out all night, but nowhere near the gym.',
        'Zafran says he never left the building, and wasn\'t in his flat till 12:15.',
        'The laundry door woke Uncle Teoh. He has never streamed anything in his life.',
        'Danish told the police that Friday is always his stream night.',
        'You were asleep at home. Yet of all five, you are the only one anyone saw near 9-02.',
      ],
      answer: {'anis': 'Asleep at home', 'danish': 'Streaming', 'mira': 'At the hospital', 'teoh': 'At his door, 12:10', 'zafran': 'Condo gym till 12:15'},
    ),
    hints: [
      'Start with yourself. You know exactly where you were.',
      'Kak Mira was out, and not at the gym. Zafran was in the building but out of his flat.',
      'You: asleep. Mira: the hospital. Zafran: the gym. Teoh can\'t be streaming, so he was at his door. Danish was streaming.',
    ],
    rewards: ['e_midnight_accounts'],
  ),
  'p4_unit902': PuzzleSpec(
    id: 'p4_unit902',
    title: 'Unit 9-02',
    intro: 'The power is off in Hairul\'s flat. The police took what named you and left what looked like nothing. Six things here tell you who he was. Search by torchlight.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'unit_902', targets: {'shrine', 'file_cover', 'evidence_marker', 'toolbox', 'receipt', 'laptop'}),
    hints: [
      'Look at the shrine, the desk, the cupboard and his old laptop.',
      'On the desk: his file and the police marker. In the cupboard: a toolbox nobody opened, with a receipt in its lid.',
      'The six: the shrine, the file cover, the evidence marker, the toolbox, the brake-kit receipt and the laptop.',
    ],
    rewards: ['e_shrine', 'e_file_cover', 'e_evidence_marker', 'e_wrench_slot', 'e_brake_receipt', 'e_scheduled_msgs'],
  ),
  'p5_lot117': PuzzleSpec(
    id: 'p5_lot117',
    title: 'Lot 117',
    intro: 'A brake-bleed kit, bought by a man who hated you. Your car is down here in B2. Five things around it are wrong. Search by torchlight.',
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'basement_b2', targets: {'fluid_puddle', 'brake_line', 'glove', 'dashcam', 'tyre_marks'}),
    hints: [
      'Start under your car, then look across at the bay opposite.',
      'Under your car: a puddle, the brake line behind the wheel, and something he dropped. Opposite: a blinking light and marks on the floor.',
      'The five: the puddle, the cut brake line, the glove, the dashcam opposite, and the tyre marks.',
    ],
    rewards: ['e_brake_fluid', 'e_brakes_cut', 'e_glove', 'e_dashcam_led', 'e_tyre_marks'],
  ),
  'p6_three_lies': PuzzleSpec(
    id: 'p6_three_lies',
    title: 'Three Lies',
    intro: 'Three of your neighbours have told you something that isn\'t true, and you can prove each one. Pick a statement, then the evidence that breaks it.',
    type: PuzzleType.present,
    config: PresentConfig(
      statements: [
        Statement('danish', 'I ended early that night. I was asleep by eleven.', contradictedBy: 'e_stream_poster'),
        Statement('mira', 'I was on shift at the hospital all Friday night.', contradictedBy: 'e_school_form'),
        Statement('teoh', 'I saw your face clearly, Anis. I know what I saw.', contradictedBy: 'e_teoh_glasses'),
        Statement('teoh', 'The laundry door woke me at 12:10.'),
      ],
      needed: 3,
    ),
    hints: [
      'One lie is about a stream, one about a shift, one about eyes.',
      'Danish\'s door says when he streams. Aleya showed you a form. Uncle Teoh left his glasses in the guardhouse.',
      'Show the stream poster against Danish, the school form against Kak Mira, and the reading glasses against Uncle Teoh\'s face.',
    ],
    rewards: ['l_danish_asleep', 'l_mira_shift', 'l_teoh_saw'],
  ),
  'p7_teoh_book': PuzzleSpec(
    id: 'p7_teoh_book',
    title: 'Uncle Teoh\'s Book',
    intro: 'Last Friday in Uncle Teoh\'s book, beside the guardhouse printout of the Floor 9 lift-lobby camera. Three of his entries are wrong. Flag them.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('15:01', 'Camera', 'Lift lobby: a delivery rider in a grey hoodie, helmet in hand, out of the lift.', suspicious: false),
      LogEntry('15:02', 'Book', 'Danish (9-03) out to the lift. Grey hoodie.', suspicious: true),
      LogEntry('17:40', 'Book', 'Encik Gopal the cleaner, mopping by the lift.', suspicious: true),
      LogEntry('17:41', 'Camera', 'Lift lobby: Kak Ros the cleaner, with her mop and bucket.', suspicious: false),
      LogEntry('18:50', 'Book', 'Mira (9-05) out. Uniform. Night shift.', suspicious: false),
      LogEntry('18:50', 'Camera', 'Lift lobby: a woman in a nurse\'s uniform, into the lift.', suspicious: false),
      LogEntry('19:14', 'Camera', 'Lift lobby: a courier with one parcel, out of the lift.', suspicious: false),
      LogEntry('19:15', 'Book', 'Parcel left at 9-01. Courier.', suspicious: false),
      LogEntry('21:15', 'Book', 'Girl from 9-01 to the lift with her rubbish.', suspicious: true),
      LogEntry('21:15', 'Camera', 'Lift lobby: a teenage girl from Floor 10 with a rubbish bag, into the lift.', suspicious: false),
    ]),
    hints: [
      'Read each book entry next to the camera line beside it. Is it the same person?',
      'A rider in a hoodie, a cleaner with a mop, a girl with rubbish. Who did Uncle Teoh write down each time?',
      'Flag "Danish" at 15:02, "Encik Gopal" at 17:40, and "Girl from 9-01" at 21:15.',
    ],
    rewards: ['e_teoh_eyes'],
  ),
};

/// The puzzles of path A's Chapter 5.
const Map<String, PuzzleSpec> unit901PuzzlesPathA = {
  'p8a_clip': PuzzleSpec(
    id: 'p8a_clip',
    title: 'The Clip',
    intro: 'The tip clip that put Danish in a cell, next to the Friday stream he got back. Read them side by side, and tap every line where the clip is different.',
    type: PuzzleType.spotDiff,
    config: SpotDiffConfig.lines(
      topLabel: 'Tip clip (sent to the police)',
      bottomLabel: 'Restored stream (Friday)',
      topLines: [
        'Overlay: FRI · DANISH_PLAYS · LIVE',
        '23:39:10  Chair empty · fan light on',
        '23:39:50  Chair empty · fan light on',
        '23:40:05  Chat: "patch 4.2 out tmr!!"',
        '23:42:00  Chat: "where did he go"',
        '23:44:02  (quiet)',
        'Length: 0:40, then it starts again',
      ],
      bottomLines: [
        'Overlay: FRI · DANISH_PLAYS · LIVE',
        '23:39:10  Danish in chair, talking',
        '23:39:50  Danish leans back, laughing',
        '23:40:05  Chat: "4.2 is so broken lol"',
        '23:42:00  Chat: "where did he go"',
        '23:44:02  A thud through the wall',
        'Length: 4:00:12',
      ],
    ),
    hints: [
      'Go down both lists together. The overlay and the chat at 23:42 are the same in both.',
      'Look at the chair, the patch the chat is talking about, what happens at 23:44, and how long each one is.',
      'Five lines differ: the chair at 23:39:10 and 23:39:50, the patch at 23:40:05, the thud at 23:44:02, and the length.',
    ],
    rewards: ['e_clip_doctored'],
  ),
  'p9a_wifi': PuzzleSpec(
    id: 'p9a_wifi',
    title: 'Office Wi-Fi',
    intro: 'The router log at Meranti & Co. on Wednesday morning, beside the front-door cards. The tip went out over this Wi-Fi at 9:14. Flag the three entries that show whose laptop sent it.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('08:51', 'Door', 'Front door: card Z. IDRIS. First in.', suspicious: true),
      LogEntry('08:52', 'Router', 'MBP-ZI joined MERANTI-5G', suspicious: true),
      LogEntry('09:02', 'Router', 'OFFICE-PRINTER woke up', suspicious: false),
      LogEntry('09:14', 'Router', 'MBP-ZI sent mail via a free web account', suspicious: true),
      LogEntry('09:28', 'Door', 'Front door: card F. AZIZ', suspicious: false),
      LogEntry('09:29', 'Router', 'iPhone-Farah joined MERANTI-5G', suspicious: false),
      LogEntry('09:41', 'Door', 'Front door: card K. LIM', suspicious: false),
      LogEntry('09:42', 'Router', 'ThinkPad-KL joined MERANTI-5G', suspicious: false),
      LogEntry('09:55', 'Router', 'OFFICE-PRINTER printed 12 pages', suspicious: false),
    ]),
    hints: [
      'Who was in the office at 9:14? Read the door cards with the devices that joined just after them.',
      'Only one card came through the door before 9:14. A minute later, one laptop joined.',
      'Flag Z. Idris\'s card at 08:51, MBP-ZI joining at 08:52, and MBP-ZI sending mail at 09:14.',
    ],
    rewards: ['e_tip_office'],
  ),
};

/// The puzzles of path B's Chapter 5.
const Map<String, PuzzleSpec> unit901PuzzlesPathB = {
  'p8b_retainer': PuzzleSpec(
    id: 'p8b_retainer',
    title: 'The Retainer',
    intro: 'The label on Encik Rajan\'s file, in his clerk\'s shorthand: every letter moved along the alphabet. Turn the dial until it reads.',
    type: PuzzleType.cipher,
    config: CipherConfig(
      plain: 'Client: ZI Ventures (Z. Idris), re: A. Raihana',
      shift: 12,
      keyClue: 'The clerk\'s sticky note: "Shift = our floor." The firm\'s card says Level 12, Jalan Raja Chulan.',
    ),
    hints: [
      'The key is a number on the law firm\'s business card.',
      'Pillai & Co. is on Level 12.',
      'Turn the dial to 12.',
    ],
    rewards: ['e_retainer'],
  ),
  'p9b_courier': PuzzleSpec(
    id: 'p9b_courier',
    title: 'The Courier Book',
    intro: 'The guardhouse parcel and visitor book, Tuesday to Thursday. Encik Rajan first called you on Thursday morning. Flag the three entries that show who hired him, and when.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('Tue 18:40', 'Parcel', '9-03: two parcels from Shopee', suspicious: false),
      LogEntry('Wed 09:05', 'Parcel', '9-06: pharmacy delivery', suspicious: false),
      LogEntry('Wed 10:20', 'Courier', 'Pillai & Co., by hand, to 9-07. Signed: Z. Idris', suspicious: true),
      LogEntry('Wed 10:22', 'Visitor', 'Pillai & Co. clerk, up to 9-07', suspicious: true),
      LogEntry('Wed 15:10', 'Parcel', '9-05: Lazada, one box', suspicious: false),
      LogEntry('Thu 08:15', 'Parcel', '9-11: Grab breakfast', suspicious: false),
      LogEntry('Thu 14:30', 'Visitor', 'R. Pillai and clerk, up to 9-01', suspicious: true),
      LogEntry('Thu 16:00', 'Parcel', '9-02: (returned to sender)', suspicious: false),
    ]),
    hints: [
      'Look for Pillai & Co. in the book. Who did they visit first?',
      'The firm came to 9-07 on Wednesday, a day before they ever came to you.',
      'Flag the courier to 9-07 at Wed 10:20, the clerk up to 9-07 at Wed 10:22, and Encik Rajan up to 9-01 at Thu 14:30.',
    ],
    rewards: ['e_courier_907'],
  ),
};

/// The puzzles of Chapter 6, on both paths.
const Map<String, PuzzleSpec> unit901PuzzlesLate = {
  'p10_drawing': PuzzleSpec(
    id: 'p10_drawing',
    title: 'Aleya\'s Drawing',
    intro: 'Aleya tore her drawing up so nobody would see it, then gave you the pieces. Put it back together.',
    type: PuzzleType.jigsaw,
    config: JigsawConfig(
      rows: 3,
      cols: 3,
      lines: [
        'MAMA AT NITE',
        'in Kak Anis white jaket',
        'going in Uncle Hairul door',
        'then FIRE in the tin',
        'MAMA SAID NEVER TELL',
      ],
      seed: 17,
    ),
    hints: [
      'Start with the corners: they have two straight edges.',
      '"MAMA AT NITE" goes along the top. The secret is at the bottom.',
      'Match the crayon lines across each edge, row by row.',
    ],
    rewards: ['e_aleya_drawing'],
  ),
  'p11_three_cars': PuzzleSpec(
    id: 'p11_three_cars',
    title: 'Three Cars',
    intro: 'The index of Hairul\'s file lists three pages, by plate. Danish found an old Mudah listing. Match each page to its car.',
    type: PuzzleType.match,
    config: MatchConfig(
      prompt: 'Match each page of Hairul\'s file to the white Myvi it was about.',
      left: [
        MatchItem('pg1', 'Page 1 · "AKB 48··"', detail: 'Circled. "She did it."'),
        MatchItem('pg2', 'Page 2 · torn out', detail: 'The ash on the balcony: "…WVR 42…"'),
        MatchItem('pg3', 'Page 3 · "BMK ·14·"', detail: '"Abroad. NOT HIM."'),
      ],
      right: [
        MatchItem('car_anis', 'Your Myvi, AKB 4873', detail: 'In lot 117. Driven in Cheras during your internship.'),
        MatchItem('car_mira', 'Mudah, March 2023: WVR 4271', detail: '"Myvi putih, bumper baru tukar." Seller: Residensi Kenanga.'),
        MatchItem('car_abroad', 'A Myvi, BMK 7140', detail: 'Its owner worked in Dubai all of 2023.'),
      ],
      answer: {'pg1': 'car_anis', 'pg2': 'car_mira', 'pg3': 'car_abroad'},
    ),
    hints: [
      'Each page names part of a plate. Read the plates on the cars.',
      'The ash on the balcony says WVR 42. Which car has a plate starting WVR 42?',
      'Page 1 is your car, page 2 is the Mudah Myvi WVR 4271, and page 3 is BMK 7140.',
    ],
    rewards: ['e_mira_old_car', 'e_page2_torn'],
  ),
  'p12_stair_cards': PuzzleSpec(
    id: 'p12_stair_cards',
    title: 'Stairwell Cards',
    intro: 'The stairwell card reader, Friday night, from the old PC in the guardhouse. The police never asked for it. Flag the four swipes that matter.',
    type: PuzzleType.logReader,
    config: LogReaderConfig(entries: [
      LogEntry('20:31', 'Stairs', 'Card 9-01 · Floor 9 (you, to the laundry)', suspicious: false),
      LogEntry('21:40', 'Stairs', 'Card 10-03 · Floor 10', suspicious: false),
      LogEntry('22:44', 'Stairs', 'Card 9-02 · B2 (Hairul, down)', suspicious: false),
      LogEntry('23:30', 'Stairs', 'Card 9-02 · Floor 9 (Hairul, up)', suspicious: false),
      LogEntry('23:31', 'Stairs', 'Card 9-07 · B2', suspicious: true),
      LogEntry('23:33', 'Stairs', 'Card 9-07 · Floor 9', suspicious: true),
      LogEntry('23:41', 'Stairs', 'Card 12-01 · Floor 12', suspicious: false),
      LogEntry('23:52', 'Stairs', 'Card 9-07 · Floor 9', suspicious: true),
      LogEntry('23:54', 'Stairs', 'Card 9-07 · B2', suspicious: true),
      LogEntry('00:20', 'Stairs', 'Card 11-06 · Floor 11', suspicious: false),
    ]),
    hints: [
      'Who said they never left the gym till 12:15? Look for their card.',
      'Zafran lives in 9-07. His card went down to B2 and back up again that night.',
      'Flag card 9-07 at 23:31 (B2), 23:33 (Floor 9), 23:52 (Floor 9) and 23:54 (B2).',
    ],
    rewards: ['e_stair_log', 'e_gate_log'],
  ),
  'p13_zafran_night': PuzzleSpec(
    id: 'p13_zafran_night',
    title: 'Zafran\'s Night',
    intro: 'What Zafran told the police about Friday night, against everything you can now prove. Three of his claims are false. Tap a claim, then the proof that breaks it.',
    type: PuzzleType.timetable,
    config: TimetableConfig(
      rows: [
        TimetableRow(id: 'r_gym', label: 'Condo gym closes', time: '11:00 pm'),
        TimetableRow(id: 'r_follow', label: 'Dashcam: he follows Hairul', time: '11:29 pm'),
        TimetableRow(id: 'r_up', label: 'Card 9-07 onto Floor 9', time: '11:33 pm'),
        TimetableRow(id: 'r_thud', label: 'Thud on Danish\'s stream', time: '11:44 pm'),
        TimetableRow(id: 'r_down', label: 'Card 9-07 back to B2', time: '11:54 pm'),
        TimetableRow(id: 'r_out', label: 'B2 gate: his car out', time: '11:58 pm'),
        TimetableRow(id: 'r_in', label: 'B2 gate: his car in', time: '1:20 am'),
      ],
      entries: [
        TimetableEntry(id: 'cl_groceries', text: '"Groceries at seven, then dinner at home."'),
        TimetableEntry(id: 'cl_gym', text: '"At the condo gym till 12:15."', isFalse: true),
        TimetableEntry(id: 'cl_home', text: '"Home all night after that."', isFalse: true),
        TimetableEntry(id: 'cl_902', text: '"I never went near 9-02 that night."', isFalse: true),
      ],
      proofs: [
        TimetableProof(id: 'pr_sign', label: 'The gym sign: "Closes 11 pm"'),
        TimetableProof(id: 'pr_stairs', label: 'The stairwell log: card 9-07'),
        TimetableProof(id: 'pr_gate', label: 'The B2 gate log: out 11:58, in 1:20'),
        TimetableProof(id: 'pr_dashcam', label: 'The dashcam: he follows Hairul up'),
        TimetableProof(id: 'pr_stream', label: 'Danish\'s stream: the thud at 11:44'),
      ],
      accepted: {
        'cl_gym': {'pr_sign', 'pr_stairs', 'r_gym', 'r_up'},
        'cl_home': {'pr_gate', 'r_out', 'r_in'},
        'cl_902': {'pr_dashcam', 'pr_stream', 'r_follow', 'r_thud'},
      },
    ),
    hints: [
      'The groceries are true; you saw him with the bags. Test the other three against the times.',
      'The gym shuts at eleven. His car went out through the gate. And the dashcam saw where he went at 11:29.',
      'Pair the gym with the gym sign (or the stairwell log), "home all night" with the B2 gate log, and 9-02 with the dashcam (or the thud on Danish\'s stream).',
    ],
    rewards: ['l_zafran_alibi'],
  ),
};

/// Every puzzle in the case.
const Map<String, PuzzleSpec> unit901Puzzles = {...unit901PuzzlesEarly, ...unit901PuzzlesPathA, ...unit901PuzzlesPathB, ...unit901PuzzlesLate};
