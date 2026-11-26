import 'dart:ui';

import '../../../services/sound.dart' show Sfx;
import '../../engine/case_data.dart';
import 'night_train_art.dart';
import 'night_train_phone.dart';
import 'night_train_puzzles.dart';
import 'night_train_rooms.dart';
import 'night_train_script.dart';

export 'night_train_puzzles.dart' show nightTrainHideConfig, nightTrainTimetable;

/// Case 3: The Night Train. The overnight sleeper from KL Sentral to the
/// Thai border, and a killer still on board.
StoryCase buildNightTrainCase() {
  registerNightTrainArt();
  return StoryCase(
    id: 'night_train',
    coverRoom: 'a_corridor',
    coverColor: const Color(0xFFE8D0A0),
    accent: const Color(0xFFD9A441),
    title: 'The Night Train',
    tagline: 'The overnight sleeper to the border. A judge dead behind a chained door, and nowhere to get off.',
    contentWarning: 'Contains murder, a killer who hunts you, and sudden shocks.',
    shockLabel: 'Sudden shocks',
    accuseQuestion: 'Who killed Datuk Rahim Othman?',
    accuseSlotTitles: const {
      AccuseSlot.motive: 'Motive',
      AccuseSlot.means: 'Means',
      AccuseSlot.opportunity: 'Opportunity',
      AccuseSlot.ghost: 'The Chain Explained',
    },
    accuseSlotPrompts: const {
      AccuseSlot.motive: 'Why did they do it?',
      AccuseSlot.means: 'How did they do it?',
      AccuseSlot.opportunity: 'How could they be there in the tunnel?',
      AccuseSlot.ghost: 'How did they get past the chain?',
    },
    ambience: Sfx.trainRumble,
    extraSpeakers: const {
      'meiling': ('Inspector Tan', Color(0xFF5C7A99)),
      'wong': ('Dr. Wong', Color(0xFF8FA3B8)),
      'conductor': ('The conductor', Color(0xFFA8957A)),
    },
    suspects: const [
      Suspect(id: 'roslan', name: 'Encik Roslan', role: 'Ticket inspector, 50', profile: 'Calm and helpful. He gave you his ticket-check log and a staff radio.', color: Color(0xFF6F86A6)),
      Suspect(id: 'weijie', name: 'Lim Wei Jie', role: "The judge's nephew, 30", profile: 'He inherits everything, and was heard arguing with the judge at 10:50 pm.', color: Color(0xFF7FA88A)),
      Suspect(id: 'salmah', name: 'Puan Salmah', role: 'Retired teacher, 58', profile: 'The judge sent her son to prison in 2015. She doesn\'t hide that she hated him.', color: Color(0xFFB0678E)),
      Suspect(id: 'victor', name: 'Victor Chan', role: 'Journalist, 45', profile: 'Cabin 5. He\'s writing an exposé on the judge\'s old cases.', color: Color(0xFFC08A4A)),
      Suspect(id: 'nurul', name: 'Nurul Izzati', role: 'Cabin attendant, 24', profile: 'She found the body. She carries a master key.', color: Color(0xFF9E9E7A)),
    ],
    evidence: const [
      // Chapter 1.
      Evidence(id: 'e_chain', name: 'The door chain', description: 'Still fixed to the frame, unbroken. Nobody left Cabin 7 by its main door.', kind: EvidenceKind.fact),
      Evidence(id: 'e_tea_cup', name: 'The tea cup', description: 'Cold tea by the bunk with a bitter smell. Something was crushed into it.'),
      Evidence(id: 'e_pill_bottle', name: 'Empty pill bottle', description: "The judge's own sleeping pills. The bottle is empty."),
      Evidence(id: 'e_connecting_door', name: 'The connecting door', description: 'Between Cabins 6 and 7. Locked, with a staff-key keyhole. Passengers can\'t open it. Staff can.'),
      Evidence(id: 'e_wool', name: 'Navy wool', description: 'A thread of navy wool caught on the latch plate of the connecting door, on the Cabin 7 side.'),
      Evidence(id: 'e_clipping', name: 'Newspaper clipping', description: '2009: "Judge Rahim jails Rosli Hassan, 31, for armed robbery." Kept in his wallet.'),
      Evidence(id: 'e_letters', name: 'Anonymous letters', description: 'Three letters in his briefcase, each saying "You will answer for Rosli." Someone on this line has been threatening him.'),
      // Chapter 2.
      Evidence(id: 'e_roslan_log', name: "Roslan's ticket log", description: 'Times and seat numbers, no names. By his log, he was doing ticket rounds in Carriage B all through the tunnel.', about: ['roslan']),
      Evidence(id: 'e_stamp_rule', name: 'Ticket stamps', description: 'Ticket stamps show the station where the ticket was punched.', kind: EvidenceKind.fact),
      Evidence(id: 'e_stub_b14', name: "Salmah's ticket stub", description: 'Seat B14, stamped RWG (Rawang).', about: ['salmah']),
      Evidence(id: 'e_stub_a5', name: "Victor's ticket stub", description: 'Cabin A5, stamped TJM (Tanjung Malim).', about: ['victor']),
      Evidence(id: 'e_ticket_b09', name: "Wei Jie's ticket", description: 'Seat B09, not punched at all.', about: ['weijie']),
      Evidence(id: 'e_order_pad', name: "Nurul's order pad", description: '"10:50 Cabin 7: nephew in there, voices raised. Left tea at door." And: "Cup changed. RH said Datuk asked for his own mug."', about: ['nurul', 'weijie']),
      Evidence(id: 'e_victor_notebook', name: "Victor's notebook", description: '"Rahim — Rosli Hassan case 2009 — was the witness paid?"', about: ['victor']),
      Evidence(id: 'e_tunnel_cleared', name: 'Cleared for the tunnel', description: 'Salmah was in the dining car, Victor in Cabin 5, Wei Jie asleep in his berth. Someone vouches for each of them.', kind: EvidenceKind.fact, about: ['salmah', 'victor', 'weijie']),
      Evidence(id: 'e_nurul_corridor', name: 'Nurul in the corridor', description: 'In the tunnel, Nurul was at the linen cupboard in the Carriage A corridor, right outside Cabins 6 and 7.', kind: EvidenceKind.fact, about: ['nurul']),
      Evidence(id: 'l_weijie_cabin', name: "Wei Jie's visit", description: 'He said he never went near his uncle\'s cabin. He was there at 10:50, arguing over money.', kind: EvidenceKind.lie, about: ['weijie']),
      Evidence(id: 'l_victor_judge', name: "Victor's 'stranger'", description: 'He said he\'d never met the judge. He\'s been investigating the Rosli Hassan case.', kind: EvidenceKind.lie, about: ['victor']),
      // Chapter 3.
      Evidence(id: 'e_bunk_made', name: 'The made bunk', description: 'Cabin 6\'s bunk was made and never slept in.', kind: EvidenceKind.fact),
      Evidence(id: 'e_booking_card', name: 'Booking card', description: '"R. HASSAN · Cabin 6", ticked "boarded" in the inspector\'s pen.'),
      Evidence(id: 'e_boot_print', name: 'Boot print', description: 'A heavy work boot, on the floor of Cabin 6 by the connecting door.'),
      Evidence(id: 'e_door_print', name: 'Print on the connecting door', description: 'A clear fingerprint on the Cabin 6 handle of the connecting door. You lifted it with your kit.'),
      Evidence(id: 'e_brass_dust', name: 'Brass dust', description: 'Fresh brass dust under the Cabin 6 keyhole. A key was turned there recently.'),
      Evidence(id: 'e_door_entry', name: 'The way in', description: 'Someone went from Cabin 6 into Cabin 7 through the connecting door.', kind: EvidenceKind.fact),
      Evidence(id: 'e_prints_taken', name: "Everyone's prints", description: 'You took all five sets of prints, to rule people out. Roslan went first.', kind: EvidenceKind.fact),
      Evidence(id: 'l_roslan_cabin6', name: "Roslan and Cabin 6", description: 'He says nobody has been in Cabin 6 tonight, and that he has never set foot in it.', kind: EvidenceKind.lie, about: ['roslan']),
      Evidence(id: 'e_staff02', name: 'STAFF-02 door log', description: 'Card STAFF-02 opened the empty Cabin 6 at 23:16 and 23:20, in the tunnel. Nobody ever checked in.', about: ['roslan']),
      Evidence(id: 'l_roslan_card', name: "Roslan's lost card", description: 'He says STAFF-02, his card, went missing tonight, and that Nurul may have borrowed it.', kind: EvidenceKind.lie, about: ['roslan']),
      // Chapter 4.
      Evidence(id: 'e_pantry_note', name: 'Gone for milk', description: 'On Nurul\'s order pad in the pantry: "Gone to the van for milk — N." She never came back.', about: ['nurul']),
      Evidence(id: 'e_nurul_found', name: 'Nurul', description: 'Found behind the parcels in the luggage van during the Ipoh stop. She had texted you to meet her.', kind: EvidenceKind.fact, about: ['nurul']),
      Evidence(id: 'e_unsent_draft', name: 'Unsent draft', description: 'A message to you on Nurul\'s phone, never sent: "It was the"', about: ['nurul']),
      Evidence(id: 'e_photo_1115', name: "Nurul's 11:15 photo", description: 'Taken from the linen cupboard in the tunnel: a navy staff-jacket sleeve going into Cabin 6, with a torn cuff. The attendants and the inspector all wear navy.'),
      Evidence(id: 'e_photo_deleted', name: 'Deleted at 1:36', description: 'The photo was deleted at 1:36 am, after Nurul went to the van. Her killer had her phone and tried to get rid of it.', kind: EvidenceKind.fact),
      // Chapter 5.
      Evidence(id: 'e_diary', name: "The judge's diary", description: 'His last entry, pieced together: "Same train, same date, every year. This year, the inspector. I know that face. Rosli\'s eyes." He recognised someone.'),
      Evidence(id: 'e_spare_jacket', name: "Roslan's spare jacket", description: 'Navy wool, on the hook in the staff compartment. The left cuff is torn, and matches the thread on the latch plate.', about: ['roslan']),
      Evidence(id: 'e_badge', name: "Roslan's badge", description: 'His staff badge, in his drawer: "ROSLAN BIN HASSAN". Hassan, like Rosli Hassan.', about: ['roslan']),
      Evidence(id: 'e_master_key', name: "Nurul's master key", description: 'In Roslan\'s drawer, under his badge. She said it never left her belt. It points to who killed her, not to the judge.', about: ['roslan']),
      Evidence(id: 'l_roslan_log', name: "Roslan's faked log", description: 'Three ticket checks in the tunnel that can\'t be true. His log is faked. He has no alibi for 11:15 to 11:21.', kind: EvidenceKind.lie, about: ['roslan']),
      Evidence(id: 'e_roslan_print', name: "Roslan's print on the door", description: 'The print on the Cabin 6 handle of the connecting door is Roslan\'s: an arch with a ridge break. He said he never set foot in Cabin 6.', about: ['roslan']),
      // Chapter 6.
      Evidence(id: 'e_slipped_past', name: 'Through the dark', description: 'With the lights out, Roslan hunted you through Carriage B with a torch. You got past him to the door into D.', kind: EvidenceKind.fact, about: ['roslan']),
      Evidence(id: 'e_police_called', name: 'Police at the border', description: 'From the guard\'s radio: "Padang Besar. Have officers on the platform."', kind: EvidenceKind.fact),
    ],
    rooms: nightTrainRooms,
    puzzles: nightTrainPuzzles,
    phone: nightTrainPhone,
    scares: const {
      's1_lights': ScareSpec(id: 's1_lights', kind: ScareKind.lightsOut, quietText: 'The corridor lights die for three seconds. When they come back, the door at the far end is swinging.'),
      's2_note': ScareSpec(
        id: 's2_note',
        kind: ScareKind.note,
        caption: 'Get off at Ipoh, Inspector. Before it\'s you.',
        quietText: 'A folded note slides under your cabin door: "Get off at Ipoh, Inspector. Before it\'s you."',
      ),
      's3_footsteps': ScareSpec(
        id: 's3_footsteps',
        kind: ScareKind.footsteps,
        quietText: 'In the tunnel, slow footsteps come down the corridor and stop outside your door. The handle turns, slowly, once. Then the footsteps walk away.',
      ),
    },
    chapters: const [
      Chapter(
        id: 'nt1',
        title: 'The Chain',
        timeLabel: '11:50 pm · Next stop: Ipoh, 1:30',
        recap: 'Cabin 7 was chained from inside. The judge was drugged with his own pills. Navy wool hung on the connecting door, and someone had been writing to him about Rosli Hassan.',
        steps: [
          DialogueStep(ntCh1Open, backdropRoom: 'a_corridor'),
          ExploreStep(rooms: ['cabin_7', 'a_corridor'], startRoom: 'cabin_7', goals: {'p1_cabin7', 'p2_briefcase'}, objective: 'Search Cabin 7'),
          ScareStep('s1_lights'),
          DialogueStep(ntCh1After, backdropRoom: 'a_corridor'),
        ],
      ),
      Chapter(
        id: 'nt2',
        title: 'The Passengers',
        timeLabel: '12:30 am · Next stop: Ipoh, 1:30',
        recap: 'Salmah, Victor and Wei Jie can account for the tunnel. Nurul was right outside Cabins 6 and 7. Roslan was on his rounds, by his own log.',
        steps: [
          DialogueStep(ntCh2Open, backdropRoom: 'dining_car'),
          ExploreStep(
            rooms: ['dining_car', 'a_corridor', 'carriage_b'],
            startRoom: 'dining_car',
            goals: {'e_roslan_log', 'e_stamp_rule', 'e_stub_b14', 'e_stub_a5', 'e_ticket_b09', 'e_order_pad', 'e_victor_notebook', 'p3_tunnel'},
            objective: 'Question everyone and check their tickets',
          ),
          PuzzleStep('p4_lies'),
          DialogueStep(ntCh2After, backdropRoom: 'dining_car'),
        ],
      ),
      Chapter(
        id: 'nt3',
        title: 'The Empty Cabin',
        timeLabel: '1:10 am · Ipoh in 20 minutes',
        recap: 'Someone came through the connecting door from the empty Cabin 6, and card STAFF-02 opened it in the tunnel. Roslan says the card is his, and that it went missing.',
        steps: [
          DialogueStep(ntCh3Open, backdropRoom: 'a_corridor'),
          ExploreStep(rooms: ['cabin_6', 'a_corridor'], startRoom: 'cabin_6', goals: {'p5_cabin6'}, objective: 'Search Cabin 6'),
          DialogueStep(ntCh3Prints, backdropRoom: 'a_corridor'),
          ExploreStep(rooms: ['a_corridor', 'cabin_6'], startRoom: 'a_corridor', goals: {'e_prints_taken', 'l_roslan_cabin6', 'p6_doorlog'}, objective: 'Take prints and read the door log'),
          DialogueStep(ntCh3Card, backdropRoom: 'a_corridor'),
          ExploreStep(rooms: ['cabin_3'], startRoom: 'cabin_3', goals: {'l_roslan_card'}, objective: 'Write it all down in your cabin'),
          ScareStep('s2_note'),
          DialogueStep(ntCh3After, backdropRoom: 'cabin_3'),
        ],
      ),
      Chapter(
        id: 'nt4',
        title: 'Ipoh',
        timeLabel: '1:35 am · Stopped at Ipoh',
        recap: 'Nurul texted to meet you, and was killed in the luggage van before she could. Her phone held an unsent "It was the" and a photo of a torn navy cuff going into Cabin 6, deleted after she died.',
        steps: [
          DialogueStep(ntCh4Open, backdropRoom: 'pantry'),
          ExploreStep(rooms: ['pantry'], startRoom: 'pantry', goals: {'e_pantry_note'}, objective: 'Meet Nurul at the pantry'),
          DialogueStep(ntCh4Walk, backdropRoom: 'luggage_van'),
          ExploreStep(rooms: ['luggage_van'], startRoom: 'luggage_van', goals: {'p7_van'}, objective: 'Find the buzzing phone'),
          DialogueStep(ntCh4Found, backdropRoom: 'luggage_van'),
          ExploreStep(rooms: ['luggage_van'], startRoom: 'luggage_van', goals: {'p8_nurul_phone', 'e_unsent_draft', 'e_photo_1115', 'e_photo_deleted'}, objective: "Unlock Nurul's phone and search it"),
          DialogueStep(ntCh4Back, backdropRoom: 'cabin_3'),
          ScareStep('s3_footsteps'),
          DialogueStep(ntCh4After, backdropRoom: 'cabin_3'),
        ],
      ),
      Chapter(
        id: 'nt5',
        title: 'The Torn Notebook',
        timeLabel: '2:55 am · Leaving Taiping',
        recap: 'The judge knew the inspector\'s face. Roslan\'s badge says bin Hassan, his cuff is torn, his log is faked, and his print is on the connecting door.',
        steps: [
          DialogueStep(ntCh5Open, backdropRoom: 'cabin_3'),
          ExploreStep(rooms: ['pantry'], startRoom: 'pantry', goals: {'p9_diary'}, objective: 'Search the pantry bin'),
          DialogueStep(ntCh5Diary, backdropRoom: 'pantry'),
          ExploreStep(
            rooms: ['staff_compartment'],
            startRoom: 'staff_compartment',
            goals: {'e_spare_jacket', 'e_badge', 'e_master_key', 'p10_timetable', 'p11_door_print'},
            objective: 'Search the staff compartment before he\'s back',
          ),
          DialogueStep(ntCh5After, backdropRoom: 'staff_compartment'),
        ],
      ),
      Chapter(
        id: 'nt6',
        title: 'Lights Out',
        timeLabel: '3:20 am · Signal stop, lights out',
        recap: 'In the dark, Roslan hunted you through Carriage B. You got past him to the guard\'s radio, and police will be waiting at the border.',
        steps: [
          DialogueStep(ntCh6Open, backdropRoom: 'carriage_b'),
          PuzzleStep('p12_hide'),
          ExploreStep(rooms: ['luggage_van'], startRoom: 'luggage_van', goals: {'e_police_called'}, objective: 'Reach the guard\'s radio'),
          DialogueStep(ntCh6After, backdropRoom: 'carriage_b'),
        ],
      ),
      Chapter(
        id: 'nt7',
        title: 'The Border',
        timeLabel: '6:00 am · Padang Besar, the border',
        recap: 'At Padang Besar, with police on the platform, you named the killer.',
        steps: [DialogueStep(ntCh7Platform, backdropRoom: 'platform_padang_besar'), AccuseStep()],
      ),
    ],
    accusation: const Accusation(
      killerId: 'roslan',
      accepted: {
        AccuseSlot.motive: {'e_clipping', 'e_badge', 'e_diary', 'e_letters'},
        AccuseSlot.means: {'e_staff02', 'e_door_entry', 'e_tea_cup', 'e_order_pad'},
        AccuseSlot.opportunity: {'l_roslan_log', 'e_roslan_print', 'e_photo_1115'},
        AccuseSlot.ghost: {'e_door_entry', 'e_wool', 'e_spare_jacket', 'e_staff02'},
      },
      wrongSuspect: ntCh7Wrong,
      weakEvidence: ntCh7Weak,
      confession: ntCh7Confession,
      epilogue: ntCh7Epilogue,
    ),
  );
}
