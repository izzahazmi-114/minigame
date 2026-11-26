import 'dart:ui';

import '../../engine/case_data.dart';
import 'frangipani_art.dart';
import 'frangipani_puzzles.dart';
import 'frangipani_rooms.dart';
import 'frangipani_script.dart';

/// Case 1: The Frangipani House. Bukit Damar, 1987.
StoryCase buildFrangipaniCase() {
  registerFrangipaniArt();
  return StoryCase(
    id: 'frangipani',
    coverRoom: 'garden',
    coverColor: const Color(0xFFE8B4A8),
    title: 'The Frangipani House',
    tagline: 'Bukit Damar, 1987. A storm. A death. A ghost who laughs in the garden.',
    suspects: const [
      Suspect(id: 'rohana', name: 'Puan Sri Rohana', role: "Harun's second wife, 45", profile: 'Elegant and guarded. She inherits the most if Harun dies.', color: Color(0xFFB0678E)),
      Suspect(id: 'adam', name: 'Adam Harun', role: "Harun's son, 28", profile: 'Charming, angry, and deep in gambling debts. He argued with his father at dinner.', color: Color(0xFF5C8DBF)),
      Suspect(id: 'som', name: 'Mak Som', role: 'Housekeeper for forty years, 70', profile: 'Burns kemenyan at night and tells pontianak stories. Terrified of the old banyan tree.', color: Color(0xFF9E9E7A)),
      Suspect(id: 'lim', name: 'Dr. Lim Wei Ming', role: "The family doctor and Harun's oldest friend, 60", profile: 'Calm, kind and helpful. Always has his black bag with him.', color: Color(0xFF7FA88A)),
      Suspect(id: 'farid', name: 'Farid', role: 'Estate manager, 35', profile: 'Has keys to everything on the estate. Quiet, careful, hard to read.', color: Color(0xFFC08A4A)),
    ],
    evidence: const [
      Evidence(id: 'e_fuse_pulled', name: 'The pulled fuse', description: 'The main fuse did not blow. Someone pulled it out at 11:40 and left it on the shelf.', kind: EvidenceKind.fact),
      Evidence(id: 'e_petals', name: 'Frangipani petals', description: 'Fresh petals by the window, yet no frangipani grows on that side of the house. Someone brought them.'),
      Evidence(id: 'e_wig_hair', name: 'Long black hairs', description: 'On the pillow. Too straight and all the same length: wig hair, not real hair.'),
      Evidence(id: 'e_scratches', name: 'Bloodless scratches', description: "The 'claw marks' on Harun's neck didn't bleed. They were made after he died.", kind: EvidenceKind.fact),
      Evidence(id: 'e_drink_cup', name: 'The half-drunk cup', description: "Harun's nightly herbal drink, with a bitter smell under the pandan."),
      Evidence(id: 'e_no_prints_inside', name: 'No mud inside', description: 'The window was open in the rain, but there is no mud on the floor. Nothing climbed in.', kind: EvidenceKind.fact),
      Evidence(id: 'e_clock_1152', name: 'Clock stopped at 11:52', description: 'Knocked over in a struggle, twelve minutes after the lights went out.', kind: EvidenceKind.fact),
      Evidence(id: 'e_sedative_drink', name: 'Sedative in the drink', description: 'Bitter white grains from a crushed tablet. No kitchen jar explains them.', kind: EvidenceKind.fact),
      Evidence(id: 'e_diary', name: "Harun's diary", description: 'Locked in his safe. The last pages are in code.'),
      Evidence(id: 'e_diary_land', name: 'The diary entry', description: '"Someone I trust is selling my land behind my back. I have the papers. At breakfast, everyone will know."'),
      Evidence(id: 'e_rohana_alibi', name: "Rohana's alibi", description: 'Mak Som brought her tea at 11:45 and saw her in her room.', kind: EvidenceKind.fact),
      Evidence(id: 'l_lim_alibi', name: "Dr. Lim's 'sound sleep'", description: 'He says he slept through everything, yet the guest wing is next to the fuse cupboard, and nobody saw him.', kind: EvidenceKind.lie, about: ['lim']),
      Evidence(id: 'e_key_log', name: 'Estate key log', description: 'Kept by Farid. In October the title office was opened twice for "Dr. L.".'),
      Evidence(id: 'l_farid_land', name: "Farid's denial", description: 'He claimed to know nothing about the land, but his key log shows the title office opened for "Dr. L." twice.', kind: EvidenceKind.lie, about: ['farid']),
      Evidence(id: 'e_killer_shoe', name: 'Leather-sole prints', description: "Prints from an expensive leather sole run from the banyan to Harun's window and back to the guest wing."),
      Evidence(id: 'e_adam_alibi', name: "Adam's prints", description: "Adam's boots went to the gate and back. He was meeting someone there, not climbing to a window.", kind: EvidenceKind.fact),
      Evidence(id: 'e_tape_recorder', name: 'Cassette recorder', description: 'Hidden in the banyan with a long cord to the house. The "laugh" was a tape.'),
      Evidence(id: 'e_wig_pulley', name: 'Wig and pulley', description: 'A white dress and a black wig on a string pulley in the branches. The pontianak was a puppet.'),
      Evidence(id: 'e_burned_letter', name: 'The burned letter', description: 'Harun to his lawyer: the land papers were signed "H. Malik", but he never signed them.'),
      Evidence(id: 'e_prescription_pad', name: 'Prescription pad', description: "Dr. Lim's pad, with his medical registration number printed at the top."),
      Evidence(id: 'e_forgery_lim', name: 'The forged signature', description: "The fake 'H. Malik' on the land papers has the same sharp strokes as Dr. Lim's handwriting."),
      Evidence(id: 'e_sedative_bottle', name: 'Sedative bottle', description: "From Dr. Lim's bag. One dose missing since his last record."),
      Evidence(id: 'e_cassette_box', name: 'Cassette case', description: "An empty cassette case in Dr. Lim's bag: the one that matches the tape in the tree."),
    ],
    accuseQuestion: 'Who killed Tan Sri Harun?',
    rooms: frangipaniRooms,
    puzzles: frangipaniPuzzles,
    scares: const {
      's1_window': ScareSpec(id: 's1_window', kind: ScareKind.face, quietText: 'As the lights come back, a pale face is pressed to the window. Then it is gone.'),
      's2_mirror': ScareSpec(id: 's2_mirror', kind: ScareKind.figure, quietText: 'In the mirror, a woman with long black hair stands right behind you. You turn. Nobody is there.'),
      's3_banyan': ScareSpec(id: 's3_banyan', kind: ScareKind.drop, quietText: 'Something white drops from the branches and hangs in front of your face, swinging.'),
      's4_whisper': ScareSpec(id: 's4_whisper', kind: ScareKind.whisper, quietText: 'The torch dies. In the dark, right beside your ear, a voice breathes: "…kau…"'),
    },
    chapters: const [
      Chapter(
        id: 'c1',
        title: 'The Storm',
        recap: 'At dinner Harun promised an announcement at breakfast. At 11:40 the power died. Someone had pulled the main fuse. Then a laugh came from the garden.',
        steps: [
          DialogueStep(ch1Arrival, backdropRoom: 'dining'),
          ExploreStep(rooms: ['foyer', 'dining', 'kitchen', 'fuse_room'], startRoom: 'foyer', goals: {'p1_fuse'}, objective: 'Get the power back on'),
          ScareStep('s1_window'),
          DialogueStep(ch1Laugh, backdropRoom: 'foyer'),
        ],
      ),
      Chapter(
        id: 'c2',
        title: 'The Body',
        recap: "Harun was found dead. The 'ghost' clues were staged: wig hair, brought-in petals, scratches made after death. His drink was drugged with a crushed tablet.",
        steps: [
          DialogueStep(ch2Morning, backdropRoom: 'bedroom'),
          ExploreStep(rooms: ['bedroom', 'foyer', 'kitchen'], startRoom: 'bedroom', goals: {'p2_scene', 'p3_drink'}, objective: 'Examine the room, then the kitchen'),
          DialogueStep(ch2After, backdropRoom: 'kitchen'),
        ],
      ),
      Chapter(
        id: 'c3',
        title: 'The Study',
        recap: "In Harun's safe was his diary. Decoded, it said someone he trusted was secretly selling his land.",
        steps: [
          DialogueStep(ch3Enter, backdropRoom: 'study'),
          ExploreStep(rooms: ['study', 'foyer'], startRoom: 'study', goals: {'p4_safe', 'p5_cipher'}, objective: "Search Harun's study"),
          ScareStep('s2_mirror'),
          DialogueStep(ch3After, backdropRoom: 'study'),
        ],
      ),
      Chapter(
        id: 'c4',
        title: 'The Questions',
        recap: 'At 11:45, only Dr. Lim had no witness, alone in the guest wing beside the fuse cupboard. Farid admitted opening the title office for him, and Mak Som admitted leaving the drink unattended.',
        steps: [
          DialogueStep(ch4Questions, backdropRoom: 'drawing_room'),
          ExploreStep(rooms: ['drawing_room', 'foyer'], startRoom: 'drawing_room', goals: {'p6_timeline', 'e_key_log'}, objective: 'Work out who was where at 11:45'),
          PuzzleStep('p7_lie'),
          DialogueStep(ch4After, backdropRoom: 'drawing_room'),
        ],
      ),
      Chapter(
        id: 'c5',
        title: 'The Banyan Tree',
        recap: "Leather-sole prints led from the guest wing to Harun's window. The laugh was a cassette recorder in the banyan, and the pontianak a dress and wig on a pulley.",
        steps: [
          DialogueStep(ch5Night, backdropRoom: 'garden'),
          ExploreStep(rooms: ['garden', 'foyer'], startRoom: 'garden', goals: {'p8_prints', 'p9_laugh'}, objective: 'Follow the trails, then the laugh'),
          ScareStep('s3_banyan'),
          DialogueStep(ch5Reveal, backdropRoom: 'garden'),
          ExploreStep(rooms: ['garden'], startRoom: 'garden', goals: {'e_wig_pulley'}, objective: 'Look up into the branches'),
        ],
      ),
      Chapter(
        id: 'c6',
        title: 'The Ashes',
        recap: "The burned letter, the forged signature in Dr. Lim's hand, and his bag: a sedative bottle with a dose missing, and the tape's empty case.",
        steps: [
          DialogueStep(ch6Ashes, backdropRoom: 'drawing_room'),
          ExploreStep(rooms: ['drawing_room', 'foyer', 'guest_wing'], startRoom: 'drawing_room', goals: {'p10_letter', 'p11_signature', 'p12_bag'}, objective: 'Search the ashes and the guest wing'),
          DialogueStep(ch6After, backdropRoom: 'guest_wing'),
        ],
      ),
      Chapter(
        id: 'c7',
        title: 'The Accusation',
        recap: 'Dr. Lim confessed: the forged land sales, the sleeping draught, the pulled fuse, and a ghost made from a tape and a dress.',
        steps: [DialogueStep(ch7Gather, backdropRoom: 'drawing_room'), AccuseStep()],
      ),
    ],
    accusation: const Accusation(
      killerId: 'lim',
      accepted: {
        AccuseSlot.motive: {'e_burned_letter', 'e_forgery_lim', 'e_diary_land'},
        AccuseSlot.means: {'e_sedative_drink', 'e_sedative_bottle'},
        AccuseSlot.opportunity: {'l_lim_alibi', 'e_killer_shoe'},
        AccuseSlot.ghost: {'e_tape_recorder', 'e_wig_pulley', 'e_cassette_box'},
      },
      wrongSuspect: ch7Wrong,
      weakEvidence: ch7Weak,
      confession: ch7Confession,
      epilogue: ch7Epilogue,
    ),
  );
}
