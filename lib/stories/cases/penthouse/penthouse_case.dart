import 'dart:ui';

import '../../../services/sound.dart' show Sfx;
import '../../engine/case_data.dart';
import 'penthouse_art.dart';
import 'penthouse_phone.dart';
import 'penthouse_puzzles.dart';
import 'penthouse_rooms.dart';
import 'penthouse_script.dart';

/// Case 2: The Penthouse Fall. Kuala Lumpur, tonight.
StoryCase buildPenthouseCase() {
  registerPenthouseArt();
  return StoryCase(
    id: 'penthouse',
    coverRoom: 'living_room',
    coverColor: const Color(0xFFA8C0E8),
    accent: const Color(0xFF5C8DD6),
    title: 'The Penthouse Fall',
    tagline: 'Kuala Lumpur, tonight. Thirty floors up, the lights go out for ten seconds.',
    contentWarning: 'Contains murder and tense scenes.',
    shockLabel: 'Sudden shocks',
    accuseQuestion: 'Who killed Danial Hakim?',
    accuseSlotTitles: const {
      AccuseSlot.motive: 'Motive',
      AccuseSlot.means: 'Means',
      AccuseSlot.opportunity: 'Opportunity',
      AccuseSlot.ghost: 'The Locked Door Explained',
    },
    accuseSlotPrompts: const {
      AccuseSlot.motive: 'Why did they do it?',
      AccuseSlot.means: 'How did they make the lights go out?',
      AccuseSlot.opportunity: 'How could they be on the balcony?',
      AccuseSlot.ghost: 'How was the door locked "from inside"?',
    },
    ambience: Sfx.city,
    extraSpeakers: const {
      'meiling': ('Inspector Tan', Color(0xFF5C7A99)),
      'aisyah': ('Aisyah', Color(0xFFD9A05B)),
      'wong': ('Dr. Wong', Color(0xFF8FA3B8)),
    },
    suspects: const [
      Suspect(id: 'ryan', name: 'Ryan Lee', role: 'Co-founder and CTO, 31', profile: 'Built PayLah\'s systems and the penthouse\'s smart-home. Danial was about to push him out.', color: Color(0xFF5C8DBF)),
      Suspect(id: 'sofia', name: 'Sofia Rahman', role: "Danial's ex-girlfriend, 28", profile: 'Came to the party uninvited. Her lipstick is on a glass on the balcony.', color: Color(0xFFB0678E)),
      Suspect(id: 'kamal', name: 'Encik Kamal Yusof', role: 'Investor, 55', profile: 'Lost RM 4 million that went into PayLah. Sent Danial an angry voice note.', color: Color(0xFFC08A4A)),
      Suspect(id: 'priya', name: 'Priya Nair', role: "Danial's assistant, 26", profile: 'Runs his diary, his phone and his smart-home. The door-lock command came from her phone.', color: Color(0xFF7FA88A)),
      Suspect(id: 'faiz', name: 'Faiz Ismail', role: 'Night security guard, 40', profile: 'On the desk downstairs. Switched off a corridor camera at 11:45.', color: Color(0xFF9E9E7A)),
    ],
    evidence: const [
      // Chapter 1.
      Evidence(id: 'e_lipstick_glass', name: 'Lipstick glass', description: 'A wine glass with red lipstick on the balcony table. Sofia\'s shade.', about: ['sofia']),
      Evidence(id: 'e_broken_phone', name: "Danial's broken phone", description: 'Shattered on the balcony floor. Knocked out of his hand.'),
      Evidence(id: 'e_rail_scuffs', name: 'Scuffs on the rail', description: 'Heel marks on the rail\'s top bar. You don\'t kick the rail if you jump.', kind: EvidenceKind.fact),
      Evidence(id: 'e_rail_print', name: 'Print on the rail', description: 'A clear handprint on the inside of the glass rail, at waist height.'),
      Evidence(id: 'e_lock_panel', name: 'Smart-lock panel', description: 'The balcony door: "LOCKED by app 23:58:20". Not by hand.'),
      Evidence(id: 'e_cufflink', name: 'Broken cufflink', description: 'Silver, clasp freshly snapped. Found under the planter.', about: ['ryan']),
      Evidence(id: 'e_not_danial', name: "Not Danial's print", description: 'The rail print is a whorl with a scar, 12 ridges. Not Danial\'s. Someone else was at the rail.', kind: EvidenceKind.fact),
      // Chapter 2.
      Evidence(id: 'e_camera_off', name: 'Camera 30-C off', description: 'Faiz\'s tablet: the corridor camera outside the penthouse was off from 23:45 to 00:10.', about: ['faiz']),
      Evidence(id: 'e_charger_photo', name: "Sofia's 11:57 photo", description: "Priya's phone on the study charger at 11:57, a minute before the lights went out.", about: ['priya']),
      Evidence(id: 'e_ryan_cuff', name: "Ryan's open cuff", description: "Ryan's left cuff hangs open. His cufflink is missing, and it matches the one on the balcony.", about: ['ryan']),
      Evidence(id: 'e_sofia_cleared', name: "Sofia's alibi", description: 'At 11:58 Sofia was waiting for the lift, on camera.', kind: EvidenceKind.fact, about: ['sofia']),
      Evidence(id: 'l_ryan_study', name: "Ryan's 'study call'", description: 'Ryan says he was on a call in the study at 11:58. Nobody saw him, and the study opens onto the balcony.', kind: EvidenceKind.lie, about: ['ryan']),
      Evidence(id: 'l_faiz_camera', name: "Faiz's camera lie", description: 'He said every camera was on. He switched 30-C off himself, for "maintenance".', kind: EvidenceKind.lie, about: ['faiz']),
      Evidence(id: 'e_priya_charger', name: "Priya's phone was charging", description: 'She admits her phone was on the study charger while she was at the bar.', kind: EvidenceKind.fact, about: ['priya']),
      // Chapter 3.
      Evidence(id: 'e_lawyer_msg', name: 'Message to his lawyer', description: '"After the party I\'m going to the police about the money. I have proof." Sent 23:41.'),
      Evidence(id: 'e_ryan_call', name: 'Missed call from Ryan', description: 'Ryan called Danial at 23:56, two minutes before the blackout.', about: ['ryan']),
      Evidence(id: 'e_invoice_deleted', name: 'Deleted invoice', description: 'A photo of a Lion Gate Ventures invoice for RM 4,000,000, deleted at 23:45.'),
      Evidence(id: 'e_lion_statement', name: 'Shredded bank statement', description: 'RM 4 million of client money moved to LION GATE VENTURES. Danial wrote: "WHO IS LION GATE??"', about: ['kamal']),
      // Chapter 4.
      Evidence(id: 'e_blackout_cmd', name: 'Blackout command', description: 'Smart-home log: scene "Blackout" run at 23:58:02 from Priya\'s iPhone.', about: ['priya']),
      Evidence(id: 'e_lock_cmd', name: 'Lock command', description: 'Balcony door locked at 23:58:20 from Priya\'s iPhone, while it sat on the study charger.', about: ['priya']),
      Evidence(id: 'e_edited_log', name: 'Edited security log', description: 'The printed log says the door locked at 23:50. The raw backup says 23:58:20. Someone changed it.', about: ['faiz']),
      // Chapter 5.
      Evidence(id: 'e_bribe', name: 'RM 2,000 envelope', description: 'In Faiz\'s locker: RM 2,000 cash and a bank slip from Lion Gate Ventures.', about: ['faiz']),
      Evidence(id: 'e_kamal_slip', name: "Kamal's transfer slip", description: 'Kamal paid PayLah, not Lion Gate. He was robbed too.', kind: EvidenceKind.fact, about: ['kamal']),
      Evidence(id: 'e_priya_smarthome', name: "Priya's smart-home app", description: 'Her phone sent "Blackout" at 23:58:02 and "Lock balcony" at 23:58:20, logged in as admin: R.LEE.', about: ['priya']),
      Evidence(id: 'e_ryan_print', name: "Ryan's print", description: 'The print on Priya\'s phone screen is Ryan\'s: a whorl with a scar, 12 ridges. The same as the print on the rail.', about: ['ryan']),
      // Chapter 6.
      Evidence(id: 'e_lion_owner', name: 'Lion Gate belongs to Ryan', description: 'The company registration: Lion Gate Ventures, sole director Ryan Lee.', about: ['ryan']),
      Evidence(id: 'l_ryan_london', name: "Ryan's slip", description: 'In chat he said Lion Gate had "nothing to do with London". Nobody had mentioned London.', kind: EvidenceKind.lie, about: ['ryan']),
      Evidence(id: 'e_case_built', name: 'The evidence board', description: 'Every thread leads to the same person.', kind: EvidenceKind.fact),
    ],
    rooms: penthouseRooms,
    puzzles: penthousePuzzles,
    phone: penthousePhone,
    scares: const {
      's1_deleting': ScareSpec(id: 's1_deleting', kind: ScareKind.deleting, quietText: 'Danial\'s phone lights up by itself: "Cloud backup: deleting… 37%". Someone is wiping it from somewhere else.'),
      's2_threat': ScareSpec(id: 's2_threat', kind: ScareKind.phoneBuzz, quietText: 'Your phone buzzes. Unknown number: "Stop digging, Inspector."'),
      's3_hooded': ScareSpec(id: 's3_hooded', kind: ScareKind.cctvFigure, quietText: 'On the car-park camera, a hooded figure walks fast towards the exit, then is gone.'),
      's4_airport': ScareSpec(id: 's4_airport', kind: ScareKind.phoneBuzz, quietText: 'A text from Aisyah: "Ryan\'s car just left for the airport."'),
    },
    chapters: const [
      Chapter(
        id: 'pc1',
        title: 'The Balcony',
        timeLabel: '12:20 am · 5h40 until the 6:00 flight',
        recap: 'The balcony door was locked by an app, not a hand. Someone else\'s print was on the rail, and a broken cufflink lay under the planter.',
        steps: [
          DialogueStep(pfCh1Open, backdropRoom: 'living_room'),
          ExploreStep(rooms: ['living_room', 'balcony'], startRoom: 'balcony', goals: {'p1_balcony', 'p2_rail_print'}, objective: 'Search the balcony'),
        ],
      ),
      Chapter(
        id: 'pc2',
        title: 'The Party',
        timeLabel: '1:00 am',
        recap: 'At 11:58 Ryan was alone in the study, the one room that opens onto the balcony. Faiz had switched off the corridor camera, and Priya\'s phone sat on the study charger.',
        steps: [
          DialogueStep(pfCh2Open, backdropRoom: 'living_room'),
          ExploreStep(rooms: ['living_room'], startRoom: 'living_room', goals: {'e_camera_off', 'e_charger_photo', 'e_ryan_cuff', 'p3_timeline'}, objective: 'Question everyone (use your phone)'),
          PuzzleStep('p4_lies'),
          DialogueStep(pfCh2After, backdropRoom: 'living_room'),
        ],
      ),
      Chapter(
        id: 'pc3',
        title: 'The Phone',
        timeLabel: '1:50 am',
        recap: 'Danial was going to the police about RM 4 million moved to "Lion Gate Ventures". Ryan called him two minutes before he died.',
        steps: [
          DialogueStep(pfCh3Open, backdropRoom: 'study'),
          ExploreStep(rooms: ['study', 'living_room'], startRoom: 'study', goals: {'p5_unlock', 'e_lawyer_msg', 'e_ryan_call', 'p6_shredder'}, objective: "Unlock Danial's phone and search the study"),
          ScareStep('s1_deleting'),
          DialogueStep(pfCh3After, backdropRoom: 'study'),
        ],
      ),
      Chapter(
        id: 'pc4',
        title: 'The Building',
        timeLabel: '2:40 am',
        recap: 'The blackout and the lock came from Priya\'s phone while it sat on the study charger. Someone edited the security log, signed "admin R.LEE".',
        steps: [
          DialogueStep(pfCh4Open, backdropRoom: 'security_office'),
          ExploreStep(rooms: ['security_office', 'lift_lobby'], startRoom: 'security_office', goals: {'p7_logs', 'p8_edited'}, objective: 'Read the building\'s logs'),
          ScareStep('s2_threat'),
          ScareStep('s3_hooded'),
          DialogueStep(pfCh4After, backdropRoom: 'security_office'),
        ],
      ),
      Chapter(
        id: 'pc5',
        title: 'The Money',
        timeLabel: '3:30 am',
        recap: 'Faiz was paid RM 2,000 by Lion Gate. Kamal was robbed too. Priya\'s phone was signed in as R.LEE, and Ryan\'s print was on its screen.',
        steps: [
          DialogueStep(pfCh5Open, backdropRoom: 'basement'),
          ExploreStep(rooms: ['basement'], startRoom: 'basement', goals: {'p9_locker', 'p10_phone_print', 'e_kamal_slip', 'e_priya_smarthome'}, objective: 'Follow the money (and check your phone)'),
          DialogueStep(pfCh5After, backdropRoom: 'basement'),
        ],
      ),
      Chapter(
        id: 'pc6',
        title: 'The Board',
        timeLabel: '4:30 am',
        recap: 'Lion Gate Ventures belongs to Ryan Lee. Every clue on the board points to him.',
        steps: [
          DialogueStep(pfCh6Open, backdropRoom: 'incident_room'),
          ExploreStep(rooms: ['incident_room'], startRoom: 'incident_room', goals: {'p11_lion_gate', 'p12_board'}, objective: 'Build the case'),
          ScareStep('s4_airport'),
          DialogueStep(pfCh6After, backdropRoom: 'incident_room'),
        ],
      ),
      Chapter(
        id: 'pc7',
        title: 'The Gate',
        timeLabel: '5:20 am · KLIA',
        recap: 'At the gate, Ryan Lee confessed: the stolen millions, Priya\'s phone, the blackout and the locked door.',
        steps: [DialogueStep(pfCh7Gate, backdropRoom: 'klia_gate'), AccuseStep()],
      ),
    ],
    accusation: const Accusation(
      killerId: 'ryan',
      accepted: {
        AccuseSlot.motive: {'e_lawyer_msg', 'e_lion_statement', 'e_lion_owner'},
        AccuseSlot.means: {'e_blackout_cmd', 'e_priya_smarthome', 'e_ryan_print'},
        AccuseSlot.opportunity: {'l_ryan_study', 'e_ryan_print', 'e_ryan_cuff'},
        AccuseSlot.ghost: {'e_lock_cmd', 'e_edited_log'},
      },
      wrongSuspect: pfCh7Wrong,
      weakEvidence: pfCh7Weak,
      confession: pfCh7Confession,
      epilogue: pfCh7Epilogue,
    ),
  );
}
