import 'dart:ui';

import '../../engine/case_data.dart';
import '../../puzzles/cipher/cipher_logic.dart';
import '../../puzzles/code_lock/code_lock_logic.dart';
import '../../puzzles/jigsaw/jigsaw_logic.dart';
import '../../puzzles/logic_grid/logic_grid_logic.dart';
import '../../puzzles/match/match_logic.dart';
import '../../puzzles/present/present_logic.dart';
import '../../puzzles/room_search/room_search_game.dart';
import '../../puzzles/sound_search/sound_search_logic.dart';
import '../../puzzles/spot_diff/spot_diff_logic.dart';
import '../../puzzles/switches/switches_logic.dart';

/// Every puzzle in The Frangipani House, with its hints.
const Map<String, PuzzleSpec> frangipaniPuzzles = {
  'p1_fuse': PuzzleSpec(
    id: 'p1_fuse',
    title: 'The Fuse Board',
    intro: "The main fuse was lying on the shelf, pulled out, not blown. You've pushed it back. Now set the switches so every circuit lights.",
    type: PuzzleType.switches,
    config: SwitchesConfig(
      switchLabels: ['1', '2', '3', '4', '5'],
      rules: [
        SwitchRule('Dapur (kitchen)', {0: true, 1: false}),
        SwitchRule('Dewan (hall)', {1: false, 2: true}),
        SwitchRule('Bilik bacaan (study)', {2: true, 3: true}),
        SwitchRule('Tingkat atas (upstairs)', {3: true, 4: false}),
      ],
    ),
    hints: [
      'Each label says which switches its circuit needs. A switch shared by two labels must suit both.',
      'Switch 2 must be down for the kitchen and the hall. Switches 3 and 4 must both be up.',
      'Set them: 1 up, 2 down, 3 up, 4 up, 5 down.',
    ],
    rewards: ['e_fuse_pulled'],
  ),
  'p2_scene': PuzzleSpec(
    id: 'p2_scene',
    title: 'The Crime Scene',
    intro: "Six things in this room don't fit a ghost story. Search with your torch and find them all.",
    type: PuzzleType.roomSearch,
    config: RoomSearchConfig(roomId: 'bedroom_scene', targets: {'petals', 'pillow', 'neck', 'cup', 'window_sill', 'bed_clock'}),
    hints: [
      'Look at the bed, the bedside table, the window and the floor.',
      'Check the pillow, his neck, the cup and the clock. Then the window sill and the floor beneath it.',
      'The six: petals on the floor, hair on the pillow, scratches on the neck, the cup, the wet window sill, the stopped clock.',
    ],
    rewards: ['e_petals', 'e_wig_hair', 'e_scratches', 'e_drink_cup', 'e_no_prints_inside', 'e_clock_1152'],
  ),
  'p3_drink': PuzzleSpec(
    id: 'p3_drink',
    title: 'The Herbal Drink',
    intro: "Mak Som's recipe: pandan, ginger and honey. Something else was in Tan Sri's cup. Which of these explains it?",
    type: PuzzleType.match,
    config: MatchConfig(
      prompt: "The residue in the cup: green flecks, a sharp smell, sticky sweetness… and fine, chalky white grains that taste bitter and didn't dissolve.",
      left: [MatchItem('residue', 'The bitter white grains', detail: 'Chalky. Bitter. Did not dissolve in the hot drink.')],
      right: [
        MatchItem('pandan', 'Pandan', detail: 'Green, sweet, grassy.'),
        MatchItem('ginger', 'Ginger', detail: 'Yellow fibres, a hot sharp smell.'),
        MatchItem('honey', 'Honey', detail: 'Golden, sticky, very sweet.'),
        MatchItem('sugar', 'Sugar', detail: 'White grains, sweet, dissolves completely.'),
        MatchItem('tablet', 'A crushed tablet', detail: 'Not from any kitchen jar.'),
      ],
      answer: {'residue': 'tablet'},
    ),
    hints: [
      'Each kitchen jar explains part of the residue. Which part is left over?',
      'Sugar is white, but it is sweet and it dissolves. The grains are bitter and did not dissolve.',
      'Nothing in the kitchen explains it: it was a crushed tablet.',
    ],
    rewards: ['e_sedative_drink'],
  ),
  'p4_safe': PuzzleSpec(
    id: 'p4_safe',
    title: "Harun's Safe",
    intro: 'Four brass wheels. The note says: the last two numbers of the year Ayah died, then of the year Harun married.',
    type: PuzzleType.codeLock,
    config: CodeLockConfig(
      length: 4,
      symbols: 10,
      answer: [6, 1, 8, 4],
      feedback: true,
      clue: '"Ayah\'s last year, then the year I married. The last two numbers of each." The answers are on the study walls.',
    ),
    hints: [
      'Look at the portrait of Haji Malik and the wedding photo in the study.',
      'Ayah lived 1902 – 1961. Harun married Rohana in 1984.',
      'The code is 6 1 8 4.',
    ],
    rewards: ['e_diary'],
  ),
  'p5_cipher': PuzzleSpec(
    id: 'p5_cipher',
    title: 'The Diary Code',
    intro: 'Harun hid his last entry by shifting every letter. Turn the wheel until it reads as real words.',
    type: PuzzleType.cipher,
    config: CipherConfig(
      plain: 'Someone I trust is selling my land behind my back. I have the papers. At breakfast, everyone will know.',
      shift: 3,
      keyClue: '"Shift by the number in our motto." The motto is carved above the study door.',
    ),
    hints: [
      'The motto over the door begins with a number word in Malay.',
      'TIGA means three.',
      'Turn the wheel to 3.',
    ],
    rewards: ['e_diary_land'],
  ),
  'p6_timeline': PuzzleSpec(
    id: 'p6_timeline',
    title: 'Who Was Where at 11:45?',
    intro: 'The clock stopped at 11:52. Use what everyone told you to place each of them at 11:45. Only one arrangement fits.',
    type: PuzzleType.logicGrid,
    config: LogicGridConfig(
      people: ['rohana', 'adam', 'som', 'farid', 'lim'],
      places: ['East bedroom', 'Garden gate', 'Kitchen', 'Estate office', 'Guest wing'],
      labels: {'rohana': 'Rohana', 'adam': 'Adam', 'som': 'Mak Som', 'farid': 'Farid', 'lim': 'Dr. Lim'},
      clues: [
        'Each of them was in a different place.',
        'Mak Som never leaves her kitchen after dark: "Not while she walks."',
        "Adam's boots were soaked through. He was the only one outside.",
        'Rohana was not outside, and she never sets foot in the estate office or the guest wing.',
        'The guest wing was locked. Nobody but its guest had a key to it, not even Farid.',
        'Dr. Lim says he was asleep. Nobody saw him.',
      ],
      answer: {'rohana': 'East bedroom', 'adam': 'Garden gate', 'som': 'Kitchen', 'farid': 'Estate office', 'lim': 'Guest wing'},
    ),
    hints: [
      'Start with the people the clues place directly: Mak Som and Adam.',
      'Mak Som: kitchen. Adam: garden gate. That leaves Rohana only one place she would go.',
      'Rohana: east bedroom. Farid could not get into the guest wing, so: estate office. Dr. Lim: guest wing, alone.',
    ],
    rewards: ['e_rohana_alibi', 'l_lim_alibi'],
  ),
  'p7_lie': PuzzleSpec(
    id: 'p7_lie',
    title: 'Catch the Lies',
    intro: "Two of these statements are false, and you have the evidence to prove it. Pick a statement, then the evidence that breaks it.",
    type: PuzzleType.present,
    config: PresentConfig(
      statements: [
        Statement('farid', 'I know nothing about any land sale. I just run the estate.', contradictedBy: 'e_key_log'),
        Statement('som', 'Nobody touched Tan Sri\'s drink but me. I made it the same as always.', contradictedBy: 'e_sedative_drink'),
        Statement('adam', 'I hated him sometimes. But I would never hurt him.'),
        Statement('rohana', 'I was in my room from ten until the lights went out.'),
      ],
      needed: 2,
    ),
    hints: [
      "Think about what you found on the mantelpiece, and what you found in Tan Sri's cup.",
      "Farid's own key log shows the title office opened for 'Dr. L.'. And the drink had something in it Mak Som never added.",
      "Show the key log against Farid's statement, and the sedative in the drink against Mak Som's.",
    ],
    rewards: ['l_farid_land'],
  ),
  'p8_prints': PuzzleSpec(
    id: 'p8_prints',
    title: 'Footprints in the Mud',
    intro: 'Three trails cross the garden. Match each trail to the shoes that made it.',
    type: PuzzleType.match,
    config: MatchConfig(
      left: [
        MatchItem('trail_gate', 'Trail A', detail: 'Side door → garden gate → back. Chunky zig-zag treads.'),
        MatchItem('trail_window', 'Trail B', detail: "Guest wing → banyan → under Harun's window → back. Smooth sole, narrow heel, a tiny round dent."),
        MatchItem('trail_kitchen', 'Trail C', detail: 'Kitchen door → herb bed. Small and completely flat, no heel.'),
      ],
      right: [
        MatchItem('adam_boots', "Adam's rubber boots", detail: 'Zig-zag treads. Still wet.'),
        MatchItem('farid_boots', "Farid's work boots", detail: 'Deep square cleats, very wide.'),
        MatchItem('lim_shoes', "Dr. Lim's leather shoes", detail: 'Smooth sole, narrow heel with a repair nail.'),
        MatchItem('som_selipar', "Mak Som's selipar", detail: 'Flat rubber slippers.'),
        MatchItem('rohana_heels', "Rohana's evening heels", detail: 'Just a sharp point for a heel.'),
      ],
      answer: {'trail_gate': 'adam_boots', 'trail_window': 'lim_shoes', 'trail_kitchen': 'som_selipar'},
    ),
    hints: [
      'Compare the treads first: zig-zag, square cleats, smooth, flat or pointed.',
      'The zig-zag treads are rubber boots. The flat prints with no heel are slippers.',
      "Trail A: Adam's boots. Trail B: Dr. Lim's leather shoes (the nail makes the dent). Trail C: Mak Som's selipar.",
    ],
    rewards: ['e_killer_shoe', 'e_adam_alibi'],
  ),
  'p9_laugh': PuzzleSpec(
    id: 'p9_laugh',
    title: 'The Laugh',
    intro: 'There it is again: the laugh. Move your torch. The closer you get, the louder it is (watch the ring and the bar). Tap where it comes from.',
    type: PuzzleType.soundSearch,
    config: SoundSearchConfig(target: Offset(95, -255), roomArt: 'garden'),
    hints: [
      'It is not on the ground. Try higher.',
      'It comes from the banyan, up among the branches.',
      'Search just above the top of the trunk, slightly to the right.',
    ],
    rewards: ['e_tape_recorder'],
  ),
  'p10_letter': PuzzleSpec(
    id: 'p10_letter',
    title: 'The Burned Letter',
    intro: 'Scorched scraps from the fireplace. Put the letter back together.',
    type: PuzzleType.jigsaw,
    config: JigsawConfig(
      rows: 3,
      cols: 3,
      lines: [
        'Dear Encik Rashid,',
        "Three parcels of my land have been sold using papers signed 'H. Malik'. I never signed them.",
        "The buyer's lawyer says the papers came through a man I have trusted all my life.",
        'I will expose him at breakfast. Please come at once.',
        '— Harun',
      ],
    ),
    hints: [
      'Start with the corners: they have two straight edges.',
      'The greeting goes top left; the signature bottom right.',
      'Work row by row, matching the lines of writing across each edge.',
    ],
    rewards: ['e_burned_letter'],
  ),
  'p11_signature': PuzzleSpec(
    id: 'p11_signature',
    title: 'The Signature',
    intro: "Harun's real signature, above, against the one on the land papers. Dr. Lim writes sharp angles where others curve. Tap every place the copy differs.",
    type: PuzzleType.spotDiff,
    config: SpotDiffConfig(
      differences: [Offset(-134, -28), Offset(-82, -30), Offset(4, -2), Offset(118, 4)],
      topLabel: "Harun's real signature (from his will)",
      bottomLabel: 'Signature on the land papers',
    ),
    hints: [
      'Look for curves in the real signature that became points in the copy.',
      'There are four: two in the capital letters, one in the middle, one in the tail.',
      'Check the top of the first loop, the second loop, the middle of the name and the end of the tail.',
    ],
    rewards: ['e_forgery_lim'],
  ),
  'p12_bag': PuzzleSpec(
    id: 'p12_bag',
    title: "The Doctor's Bag",
    intro: 'A three-wheel lock. Doctors set them to numbers they never forget.',
    type: PuzzleType.codeLock,
    config: CodeLockConfig(
      length: 3,
      symbols: 10,
      answer: [7, 2, 6],
      feedback: false,
      clue: 'A number he never forgets… and writes every single day.',
    ),
    hints: [
      'What number does a doctor write on every prescription?',
      'His registration number is printed on the prescription pad: 40726.',
      'The last three digits: 7 2 6.',
    ],
    rewards: ['e_sedative_bottle', 'e_cassette_box'],
  ),
};
